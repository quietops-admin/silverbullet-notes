#!/usr/bin/env bash
# =============================================================================
# forgejo-install.sh  —  Full Forgejo install on a fresh Ubuntu/Debian VPS
# -----------------------------------------------------------------------------
# What it does, in order:
#   Phase 0  Read + validate forgejo-install.conf, confirm settings
#   Phase 1  Base prep (idempotent): apt update/upgrade, UFW, fail2ban,
#            unattended-upgrades. Complements vps-setup.sh / vps-harden.sh —
#            never touches your SSH configuration.
#   Phase 2  Create the dedicated 'git' system user and directory layout
#   Phase 3  Download the latest Forgejo release from Codeberg, verify SHA256
#   Phase 4  Generate /etc/forgejo/app.ini (locked-down, HTTPS-only git)
#   Phase 5  Install the systemd service, migrate the database
#   Phase 6  Create the admin account (random password, printed once)
#   Phase 7  Nginx reverse proxy + Cloudflare real-IP + Let's Encrypt TLS
#            (DNS-01 via your Cloudflare API token)
#   Phase 8  Verify everything + install the daily backup cron
#
# Architecture:
#   Cloudflare (proxy ON) -> :443 nginx -> 127.0.0.1:3000 forgejo (git user)
#   Git clone/push over HTTPS only. No SSH exposed for git.
#   SQLite database (perfect for single-user; upgrade path documented).
#
# Run as root on the VPS:   sudo ./forgejo-install.sh
# Safe to re-run: existing steps are detected and skipped.
# =============================================================================

set -euo pipefail

# ---------- helpers ----------
c_red()    { printf "\033[31m%s\033[0m" "$1"; }
c_green()  { printf "\033[32m%s\033[0m" "$1"; }
c_yellow() { printf "\033[33m%s\033[0m" "$1"; }
c_blue()   { printf "\033[34m%s\033[0m" "$1"; }
c_bold()   { printf "\033[1m%s\033[0m" "$1"; }
log()      { printf "\n%s %s\n" "$(c_blue '==>')" "$(c_bold "$1")"; }
ok()       { printf "  %s %s\n" "$(c_green 'OK')" "$1"; }
warn()     { printf "  %s %s\n" "$(c_yellow '!!')" "$1"; }
die()      { printf "\n%s %s\n" "$(c_red 'XX')" "$1" >&2; exit 1; }

# ---------- phase 0: config ----------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF_FILE="${SCRIPT_DIR}/forgejo-install.conf"

[ -f "$CONF_FILE" ] || die "Config file not found: $CONF_FILE"
# shellcheck disable=SC1090
source "$CONF_FILE"

[ -n "${DOMAIN:-}" ]        || die "DOMAIN is required in $CONF_FILE"
[ -n "${ADMIN_USERNAME:-}" ] || die "ADMIN_USERNAME is required in $CONF_FILE"
[ -n "${ADMIN_EMAIL:-}" ]   || die "ADMIN_EMAIL is required in $CONF_FILE"
[ -n "${CF_API_TOKEN:-}" ]  || warn "CF_API_TOKEN is empty — TLS certificate issuance will be skipped
     (only continue if a valid certificate already exists)."

APP_NAME="${APP_NAME:-My Forge}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-}"
FORGEJO_HTTP_PORT="${FORGEJO_HTTP_PORT:-3000}"
BACKUP_KEEP="${BACKUP_KEEP:-14}"
RESTRICT_TO_CLOUDFLARE="${RESTRICT_TO_CLOUDFLARE:-yes}"
AUTO_CONFIRM="${AUTO_CONFIRM:-no}"

# ---------- phase 0: preflight ----------
[ "$(id -u)" -eq 0 ] || die "Run as root or with sudo:  sudo ./forgejo-install.sh"
command -v apt-get >/dev/null || die "This script targets Debian/Ubuntu (apt-based)."
curl -fsSL --max-time 30 https://codeberg.org/api/v1/version >/dev/null 2>&1 \
  || warn "Could not reach codeberg.org — check outbound internet access."

# Detect the SSH port sshd is listening on (for UFW) unless configured
if [ -z "${SSH_PORT:-}" ]; then
  SSH_PORT="$(ss -tlnp 2>/dev/null | awk '/sshd/{print $4}' | grep -oE '[0-9]+$' | head -1 || true)"
  [ -n "$SSH_PORT" ] || SSH_PORT="22"
fi

# Already installed?
if [ -x /usr/local/bin/forgejo ] || systemctl is-active --quiet forgejo 2>/dev/null; then
  die "Forgejo appears to be already installed.
     Use ./forgejo-update.sh to upgrade, or manually remove first if you want a clean reinstall."
fi

# DNS sanity check (informational)
if getent hosts "$DOMAIN" >/dev/null 2>&1; then
  DNS_IP="$(getent hosts "$DOMAIN" | awk '{print $1; exit}')"
  warn "DNS: $DOMAIN currently resolves to $DNS_IP
     Make sure this record is PROXIED (orange cloud) in Cloudflare."
else
  warn "DNS: $DOMAIN does not resolve yet. Create the A record in Cloudflare
     (proxied / orange cloud) before the TLS step, or issuance will fail."
fi

# ---------- phase 0: confirm ----------
echo
echo "============================================================"
echo "  forgejo-install.sh — Forgejo on a fresh Ubuntu/Debian VPS"
echo "============================================================"
echo "  Domain            : $DOMAIN"
echo "  App name          : $APP_NAME"
echo "  Admin username    : $ADMIN_USERNAME"
echo "  Admin email       : $ADMIN_EMAIL"
echo "  Admin password    : $( [ -n "$ADMIN_PASSWORD" ] && echo '(set in config)' || echo '(random, printed at the end)' )"
echo "  TLS               : Let's Encrypt DNS-01 via Cloudflare $([ -n "${CF_API_TOKEN:-}" ] && echo '(token provided)' || echo '(NO token!)')"
echo "  SSH port (UFW)    : $SSH_PORT"
echo "  Forgejo HTTP      : 127.0.0.1:$FORGEJO_HTTP_PORT (localhost only)"
echo "  Database          : SQLite"
echo "  Git protocol      : HTTPS only (clones use access tokens)"
echo "  Restrict 80/443   : $RESTRICT_TO_CLOUDFLARE (to Cloudflare IP ranges)"
echo "  Backup retention  : $BACKUP_KEEP days"
echo "============================================================"

if [ "$AUTO_CONFIRM" != "yes" ]; then
  read -r -p "Continue with these settings? [y/N] " ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ] || die "Aborted by user."
fi

# ---------- phase 1: base prep ----------
log "Phase 1/8 — Base preparation (idempotent)"
export DEBIAN_FRONTEND=noninteractive

log "apt update + full-upgrade"
apt-get update -y
apt-get full-upgrade -y

log "Installing packages: git git-lfs nginx certbot dns-cloudflare plugin sqlite3"
apt-get install -y git git-lfs nginx certbot python3-certbot-dns-cloudflare \
                   curl sqlite3 ca-certificates

log "Firewall (UFW)"
if ! command -v ufw >/dev/null; then apt-get install -y ufw; fi
# Allow SSH BEFORE anything else, then enable if not already active
ufw allow "$SSH_PORT"/tcp
if ! ufw status | grep -q "Status: active"; then
  yes | ufw enable
fi

if [ "$RESTRICT_TO_CLOUDFLARE" = "yes" ]; then
  # 80/443 only from Cloudflare — the origin cannot be reached directly
  CF_V4="$(mktemp)"; CF_V6="$(mktemp)"
  curl -fsSL --max-time 30 https://www.cloudflare.com/ips-v4 > "$CF_V4" || die "Could not fetch Cloudflare IPv4 ranges."
  curl -fsSL --max-time 30 https://www.cloudflare.com/ips-v6 > "$CF_V6" || die "Could not fetch Cloudflare IPv6 ranges."
  # Remove any blanket 80/443 rules first so we don't duplicate access
  while ufw status numbered | grep -qE "80/tcp.*ALLOW.*Anywhere"; do
    ufw delete allow 80/tcp || break
  done
  while ufw status numbered | grep -qE "443/tcp.*ALLOW.*Anywhere"; do
    ufw delete allow 443/tcp || break
  done
  while ufw status numbered | grep -qE "80,443/tcp.*ALLOW.*Anywhere"; do
    ufw delete allow 80,443/tcp || break
  done
  while read -r cidr; do
    [ -n "$cidr" ] || continue
    ufw allow from "$cidr" to any port 80 proto tcp
    ufw allow from "$cidr" to any port 443 proto tcp
  done < "$CF_V4"
  while read -r cidr; do
    [ -n "$cidr" ] || continue
    ufw allow from "$cidr" to any port 80 proto tcp
    ufw allow from "$cidr" to any port 443 proto tcp
  done < "$CF_V6"
  rm -f "$CF_V4" "$CF_V6"
  ok "80/443 restricted to Cloudflare IP ranges"
else
  ufw allow 80/tcp
  ufw allow 443/tcp
  ok "80/443 open to all (RESTRICT_TO_CLOUDFLARE=no)"
fi

log "Fail2ban (protects admin SSH)"
if ! systemctl is-active --quiet fail2ban 2>/dev/null; then
  apt-get install -y fail2ban
  systemctl enable --now fail2ban
  ok "Fail2ban installed and active"
else
  ok "Fail2ban already running — leaving it alone"
fi

log "Unattended-upgrades (automatic security patches)"
if ! systemctl is-active --quiet unattended-upgrades 2>/dev/null; then
  apt-get install -y unattended-upgrades apt-listchanges
  echo "unattended-upgrades unattended-upgrades/enable_auto_updates boolean true" | debconf-set-selections
  dpkg-reconfigure -f noninteractive -plow unattended-upgrades >/dev/null 2>&1 || true
  systemctl enable --now unattended-upgrades 2>/dev/null || true
  ok "unattended-upgrades enabled"
else
  ok "unattended-upgrades already active"
fi

# ---------- phase 2: git user + directories ----------
log "Phase 2/8 — Dedicated 'git' user and directory layout"
if id -u git >/dev/null 2>&1; then
  ok "User 'git' already exists"
else
  adduser --system --shell /bin/bash --gecos 'Git Version Control' \
          --group --disabled-password --home /home/git git
  ok "Created system user 'git'"
fi

install -d -o git -g git -m 750 /var/lib/forgejo
install -d -o git -g git -m 750 /var/lib/forgejo/custom
install -d -o git -g git -m 750 /var/lib/forgejo/data
install -d -o git -g git -m 750 /var/lib/forgejo/log
install -d -o root -g git -m 750 /etc/forgejo
ok "Directory layout ready (/var/lib/forgejo, /etc/forgejo)"

# ---------- phase 3: download Forgejo ----------
log "Phase 3/8 — Download latest Forgejo release from Codeberg"
ARCH="$(uname -m)"
case "$ARCH" in
  x86_64)  ARCH="amd64" ;;
  aarch64) ARCH="arm64" ;;
  *) die "Unsupported architecture: $ARCH (this script handles x86_64 and aarch64)."
esac

RELEASE_JSON="$(curl -fsSL --max-time 30 https://codeberg.org/api/v1/repos/forgejo/forgejo/releases/latest)" \
  || die "Could not query the Codeberg release API."
TAG="$(printf '%s' "$RELEASE_JSON" | grep -oP '"tag_name"\s*:\s*"\K[^"]+')"
VERSION="${TAG#v}"
[ -n "$TAG" ] || die "Could not parse the latest release tag from the API."
log "Latest release: $TAG (linux-$ARCH)"

DL_DIR="$(mktemp -d)"
BIN_NAME="forgejo-${VERSION}-linux-${ARCH}"
BIN_URL="https://codeberg.org/forgejo/forgejo/releases/download/${TAG}/${BIN_NAME}"
SHA_URL="${BIN_URL}.sha256"

curl -fsSL --max-time 300 -o "${DL_DIR}/${BIN_NAME}" "$BIN_URL" \
  || die "Failed to download ${BIN_URL}"
curl -fsSL --max-time 60 -o "${DL_DIR}/${BIN_NAME}.sha256" "$SHA_URL" \
  || die "Failed to download the SHA256 checksum file."

log "Verifying SHA256 checksum"
(cd "$DL_DIR" && sha256sum -c "${BIN_NAME}.sha256") \
  || die "Checksum verification FAILED — the download is corrupt or incomplete. Aborting."

install -m 755 "${DL_DIR}/${BIN_NAME}" /usr/local/bin/forgejo
rm -rf "$DL_DIR"
ok "Installed /usr/local/bin/forgejo ($VERSION)"

# ---------- phase 4: configuration ----------
log "Phase 4/8 — Generating /etc/forgejo/app.ini (locked-down)"
SECRET_KEY="$(forgejo generate secret SECRET_KEY)"
INTERNAL_TOKEN="$(forgejo generate secret INTERNAL_TOKEN)"
LFS_JWT_SECRET="$(forgejo generate secret LFS_JWT_SECRET)"
[ -n "$SECRET_KEY" ] && [ -n "$INTERNAL_TOKEN" ] && [ -n "$LFS_JWT_SECRET" ] \
  || die "Could not generate secrets with 'forgejo generate secret'."

cat > /etc/forgejo/app.ini <<EOF
; Forgejo configuration — generated by forgejo-install.sh
; Docs: https://forgejo.org/docs/latest/admin/config-cheat-sheet/

APP_NAME = ${APP_NAME}
RUN_USER = git
RUN_MODE = prod
WORK_PATH = /var/lib/forgejo

[database]
DB_TYPE = sqlite3
PATH = /var/lib/forgejo/data/forgejo.db

[server]
DOMAIN = ${DOMAIN}
ROOT_URL = https://${DOMAIN}/
HTTP_ADDR = 127.0.0.1
HTTP_PORT = ${FORGEJO_HTTP_PORT}
; Git over HTTPS only — no SSH listener for git traffic
DISABLE_SSH = true
LFS_START_SERVER = true
LFS_JWT_SECRET = ${LFS_JWT_SECRET}

[security]
INSTALL_LOCK = true
SECRET_KEY = ${SECRET_KEY}
INTERNAL_TOKEN = ${INTERNAL_TOKEN}
LOGIN_REMEMBER_DAYS = 14
MIN_PASSWORD_LENGTH = 12
PASSWORD_COMPLEXITY = lower,upper,digit
DEFAULT_KEEP_EMAIL_PRIVATE = true

[service]
; Single-user instance: registration closed, everything requires login
DISABLE_REGISTRATION = true
REQUIRE_SIGNIN_VIEW = true
SHOW_REGISTRATION_BUTTON = false
ENABLE_NOTIFY_MAIL = false
DEFAULT_ALLOW_CREATE_ORGANIZATION = true
DEFAULT_KEEP_EMAIL_PRIVATE = true

[mailer]
ENABLED = false

[repository]
DEFAULT_BRANCH = main

[log]
MODE = file
LEVEL = Info
ROOT_PATH = /var/lib/forgejo/log

[other]
SHOW_FOOTER_VERSION = false
SHOW_FOOTER_TEMPLATE = false
EOF

chown root:git /etc/forgejo/app.ini
chmod 640 /etc/forgejo/app.ini
ok "app.ini written (640 root:git, secrets generated)"

# ---------- phase 5: systemd service ----------
log "Phase 5/8 — systemd service"
cat > /etc/systemd/system/forgejo.service <<'EOF'
[Unit]
Description=Forgejo (Beyond coding. We forge.)
After=syslog.target
After=network.target

[Service]
LimitNOFILE=524288:524288
RestartSec=2s
Type=notify
User=git
Group=git
WorkingDirectory=/var/lib/forgejo/
RuntimeDirectory=forgejo
ExecStart=/usr/local/bin/forgejo web --config /etc/forgejo/app.ini
Restart=always
Environment=USER=git HOME=/home/git FORGEJO_WORK_DIR=/var/lib/forgejo

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now forgejo

log "Running database migration"
sudo -u git /usr/local/bin/forgejo migrate --config /etc/forgejo/app.ini
sleep 2
systemctl is-active --quiet forgejo || die "Forgejo service is not running. Check: journalctl -u forgejo -n 50"
ok "Forgejo is running on 127.0.0.1:${FORGEJO_HTTP_PORT}"

# ---------- phase 6: admin account ----------
log "Phase 6/8 — Creating the admin account"
if [ -z "$ADMIN_PASSWORD" ]; then
  ADMIN_PASSWORD="$(openssl rand -base64 18 2>/dev/null || head -c 18 /dev/urandom | base64)"
  GENERATED_PW="yes"
else
  GENERATED_PW="no"
fi

sudo -u git /usr/local/bin/forgejo admin user create \
  --admin \
  --config /etc/forgejo/app.ini \
  --username "$ADMIN_USERNAME" \
  --email "$ADMIN_EMAIL" \
  --password "$ADMIN_PASSWORD" \
  || die "Could not create the admin user. Check: journalctl -u forgejo -n 50"
ok "Admin user '${ADMIN_USERNAME}' created"

# ---------- phase 7: nginx + TLS ----------
log "Phase 7/8 — Nginx reverse proxy + Let's Encrypt (DNS-01)"

# 7a. Cloudflare real-IP snippet (restores visitor IPs behind the proxy)
CFIP_V4="$(mktemp)"; CFIP_V6="$(mktemp)"
curl -fsSL --max-time 30 https://www.cloudflare.com/ips-v4 > "$CFIP_V4" || warn "Could not fetch CF IPv4 ranges."
curl -fsSL --max-time 30 https://www.cloudflare.com/ips-v6 > "$CFIP_V6" || warn "Could not fetch CF IPv6 ranges."
{
  echo "# Cloudflare real-IP restoration — managed by forgejo-install.sh"
  echo "# Regenerate if Cloudflare changes ranges: run this script again"
  echo "# or curl https://www.cloudflare.com/ips-v4 / ips-v6"
  while read -r cidr; do
    [ -n "$cidr" ] && echo "set_real_ip_from ${cidr};"
  done < "$CFIP_V4"
  while read -r cidr; do
    [ -n "$cidr" ] && echo "set_real_ip_from ${cidr};"
  done < "$CFIP_V6"
  echo "real_ip_header CF-Connecting-IP;"
} > /etc/nginx/snippets/cloudflare-realip.conf
rm -f "$CFIP_V4" "$CFIP_V6"
ok "Cloudflare real-IP snippet written"

# 7b. TLS certificate (DNS-01 — works with the Cloudflare proxy ON)
CERT_LIVE="/etc/letsencrypt/live/${DOMAIN}/fullchain.pem"
if [ -f "$CERT_LIVE" ]; then
  ok "Certificate already exists at $CERT_LIVE — skipping issuance"
else
  if [ -z "$CF_API_TOKEN" ]; then
    die "No certificate and no CF_API_TOKEN. Put a Cloudflare API token
     (Zone : DNS : Edit) in forgejo-install.conf and re-run this script."
  fi
  log "Requesting certificate via DNS-01 (takes ~60s with propagation wait)"
  install -m 600 /dev/null /etc/letsencrypt/cloudflare.ini 2>/dev/null || {
    mkdir -p /etc/letsencrypt
    install -m 600 /dev/null /etc/letsencrypt/cloudflare.ini
  }
  cat > /etc/letsencrypt/cloudflare.ini <<EOF
dns_cloudflare_api_token = ${CF_API_TOKEN}
EOF
  chmod 600 /etc/letsencrypt/cloudflare.ini

  certbot certonly \
    --dns-cloudflare \
    --dns-cloudflare-credentials /etc/letsencrypt/cloudflare.ini \
    --dns-cloudflare-propagation-seconds 30 \
    -d "$DOMAIN" \
    -m "$ADMIN_EMAIL" \
    --agree-tos --non-interactive \
    --deploy-hook "systemctl reload nginx" \
    || die "certbot failed. Common causes:
     - Wrong CF_API_TOKEN (needs Zone : DNS : Edit on your domain)
     - The domain is not in the Cloudflare account of that token
     - DNS: $DOMAIN must be an A record pointing at this VPS"
  ok "Certificate issued for $DOMAIN (auto-renews via certbot.timer)"
fi

# 7c. Nginx site
HAS_IPV6="no"
if [ -f /proc/net/if_inet6 ] && ip -6 addr show scope global 2>/dev/null | grep -q inet6; then
  HAS_IPV6="yes"
fi

NGINX_CONF=/etc/nginx/sites-available/forgejo.conf
{
  echo "# Forgejo reverse proxy — managed by forgejo-install.sh"
  echo "include /etc/nginx/snippets/cloudflare-realip.conf;"
  echo ""
  echo "server {"
  echo "    listen 80;"
  [ "$HAS_IPV6" = "yes" ] && echo "    listen [::]:80;"
  echo "    server_name ${DOMAIN};"
  echo "    return 301 https://\$host\$request_uri;"
  echo "}"
  echo ""
  echo "server {"
  echo "    listen 443 ssl http2;"
  [ "$HAS_IPV6" = "yes" ] && echo "    listen [::]:443 ssl http2;"
  echo "    server_name ${DOMAIN};"
  echo ""
  echo "    ssl_certificate     /etc/letsencrypt/live/${DOMAIN}/fullchain.pem;"
  echo "    ssl_certificate_key /etc/letsencrypt/live/${DOMAIN}/privkey.pem;"
  echo "    ssl_protocols TLSv1.2 TLSv1.3;"
  echo "    ssl_session_cache shared:SSL:10m;"
  echo "    ssl_session_timeout 1d;"
  echo "    ssl_session_tickets off;"
  echo ""
  echo "    # Git pushes can be large"
  echo "    client_max_body_size 512m;"
  echo ""
  echo "    add_header Strict-Transport-Security \"max-age=31536000\" always;"
  echo ""
  echo "    location / {"
  echo "        proxy_pass http://127.0.0.1:${FORGEJO_HTTP_PORT};"
  echo "        proxy_set_header Host \$host;"
  echo "        proxy_set_header X-Real-IP \$remote_addr;"
  echo "        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;"
  echo "        proxy_set_header X-Forwarded-Proto \$scheme;"
  echo "        proxy_read_timeout 300s;"
  echo "        proxy_send_timeout 300s;"
  echo "        proxy_buffering off;"
  echo "        proxy_http_version 1.1;"
  echo "    }"
  echo "}"
} > "$NGINX_CONF"

ln -sf "$NGINX_CONF" /etc/nginx/sites-enabled/forgejo.conf
rm -f /etc/nginx/sites-enabled/default
nginx -t || die "nginx config test failed — check $NGINX_CONF"
systemctl reload nginx || systemctl restart nginx
ok "Nginx proxying https://${DOMAIN} -> 127.0.0.1:${FORGEJO_HTTP_PORT}"

# ---------- phase 8: verify ----------
log "Phase 8/8 — Verification"
printf "  forgejo service    : %s\n" "$(systemctl is-active forgejo)"
printf "  nginx              : %s\n" "$(systemctl is-active nginx)"
printf "  certbot timer      : %s\n" "$(systemctl list-timers certbot.timer --no-legend 2>/dev/null | awk '{print $1" "$2" "$3; exit}' || echo 'check manually')"
printf "  local health check : "
if curl -fsS --max-time 10 "http://127.0.0.1:${FORGEJO_HTTP_PORT}/api/health" >/dev/null 2>&1; then
  c_green "pass\n"
else
  c_yellow "no answer on 127.0.0.1:${FORGEJO_HTTP_PORT}/api/health (check journalctl -u forgejo)\n"
fi
printf "  TLS via nginx      : "
if curl -fsS --max-time 10 --resolve "${DOMAIN}:443:127.0.0.1" "https://${DOMAIN}/api/health" >/dev/null 2>&1; then
  c_green "pass\n"
else
  c_yellow "failed locally — check: nginx -t, journalctl -u nginx\n"
fi
printf "  Public via CF      : "
if curl -fsS --max-time 20 "https://${DOMAIN}/api/health" >/dev/null 2>&1; then
  c_green "pass\n"
else
  c_yellow "not reachable yet (DNS propagation, or the CF record is not proxied) —
     re-check in a few minutes from your laptop: https://${DOMAIN}\n"
fi

# Backup cron (if the backup script sits next to this one)
if [ -f "${SCRIPT_DIR}/forgejo-backup.sh" ]; then
  log "Installing the daily backup cron"
  "${SCRIPT_DIR}/forgejo-backup.sh" --install-cron || warn "Could not install the backup cron — see the README for manual setup."
fi

# ---------- summary ----------
echo
echo "============================================================"
echo "  Forgejo is installed"
echo "============================================================"
echo "  URL        : https://${DOMAIN}"
echo "  Username   : ${ADMIN_USERNAME}"
if [ "$GENERATED_PW" = "yes" ]; then
  echo "  Password   : $(c_bold "$ADMIN_PASSWORD")"
  echo "               $(c_yellow '>>> LOG IN AND CHANGE THIS NOW — it is shown only once. <<<')"
  echo "               If you lose it, reset with:"
  echo "                 sudo -u git forgejo admin user change-password \\"
  echo "                   --config /etc/forgejo/app.ini -u ${ADMIN_USERNAME} -p NEWPASSWORD"
fi
echo
echo "  Recommended next steps:"
echo "   1. Browse to https://${DOMAIN} and log in."
echo "   2. Change the password, then enable 2FA:"
echo "      Your avatar -> Settings -> Security -> Two-Factor Authentication."
echo "   3. Create a git access token:"
echo "      Settings -> Applications -> Generate new token (scope: repository)."
echo "   4. Clone a repo (token is the password, username is your name):"
echo "      git clone https://${DOMAIN}/${ADMIN_USERNAME}/my-repo.git"
echo "   5. Store the token so git stops asking:"
echo "      git config --global credential.helper store"
echo
echo "  Logs        : journalctl -u forgejo -f"
echo "  Config      : /etc/forgejo/app.ini  (restart with: systemctl restart forgejo)"
echo "  Data        : /var/lib/forgejo/     (repos, database, LFS)"
echo "  Backups     : forgejo-backup.sh    (daily cron installed, ${BACKUP_KEEP}-day retention)"
echo "  Updates     : forgejo-update.sh    (checks for new releases, verifies sha256)"
echo "============================================================"
