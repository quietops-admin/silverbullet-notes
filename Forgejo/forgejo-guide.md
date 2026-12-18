---
title: "Forgejo on a VPS — Install, Secure, Maintain"
subtitle: "A copy-paste guide from empty server to a locked-down, Cloudflare-fronted Git forge."
author: "Z.ai"
date: "2026-12-07"
---

# Forgejo on a VPS — Install, Secure, Maintain

*A copy-paste guide from empty server to a locked-down, Cloudflare-fronted Git forge.*

**Audience:** You, running your first service on a fresh Ubuntu/Debian VPS.
**Target OS:** Ubuntu 22.04 / 24.04 and Debian 12 (apt-based).
**Stack:** Forgejo (native binary + systemd — no Docker) · SQLite · Nginx · Let's Encrypt via Cloudflare DNS · git over HTTPS only.
**Version:** 1.0 · **Date:** 2026-12-07

---

## Prerequisites & Architecture

### What you need before starting

1. **A VPS** (any provider) running Ubuntu 22.04/24.04 or Debian 12, with root or sudo access. The specs in this guide's examples (12 CPU / 48 GB RAM / 500 GB disk) are far more than Forgejo needs — a single-user Forgejo runs comfortably in 1 GB of RAM, so you have plenty of headroom for future services.
2. **A domain name** managed in Cloudflare. You will create one DNS record and one API token.
3. **A local terminal** (Linux, macOS, WSL, or Git Bash) for SSH and git.
4. **Your admin SSH access working** — if you have not set that up yet, run the `vps-setup.sh` and `vps-harden.sh` toolkit from the previous guide first. The Forgejo install script also does a minimal base prep on its own, but the full toolkit is the safer path.

### The architecture (and why)

```
                   ┌─────────────────┐
   You / git ──────►  Cloudflare      │  proxy ON (orange cloud)
   (HTTPS 443)      │  WAF + DDoS     │  hides your real VPS IP
                   └────────┬────────┘
                            │ 443, only from Cloudflare IPs (UFW rule)
                   ┌────────▼────────┐
                   │  Nginx          │  TLS termination (Let's Encrypt)
                   │  + real IP      │  restores visitor IPs from CF headers
                   └────────┬────────┘
                            │ 127.0.0.1:3000 (localhost only)
                   ┌────────▼────────┐
                   │  Forgejo        │  runs as the unprivileged 'git' user
                   │  (systemd)      │  SQLite database, no registration
                   └─────────────────┘

   Admin SSH ──────► port 2222 (separate, key-only, Fail2ban-guarded)
```

Every choice here is deliberate:

- **Native binary, not Docker.** You asked for no Docker. Forgejo is a single Go binary with a systemd unit — the standard production method, and one less daemon to secure.
- **SQLite, not PostgreSQL.** For a single-user forge, SQLite is more than enough and removes a whole service (ports, users, passwords) from the attack surface. If you later need heavy CI or many users, Appendix C shows the migration path to PostgreSQL.
- **Nginx in front.** Forgejo never listens on a public interface — only on `127.0.0.1:3000`. Nginx handles TLS, large pushes, and adds headers.
- **Cloudflare proxy stays ON.** Your origin IP is never exposed, you get free DDoS protection and WAF rules, and the certificate is issued via a **DNS-01 challenge** so nothing about issuance depends on inbound HTTP.
- **Ports 80/443 in the firewall are restricted to Cloudflare's IP ranges.** Even if someone learns your real IP, they cannot reach the web server directly — the only non-Cloudflare door is your admin SSH.
- **Git over HTTPS only.** Cloning and pushing use a Forgejo *access token* as the password, straight through Cloudflare. No extra port, no SSH surface for git, works from behind any firewall. (SSH for git can be added later if you ever want it — see Part 9.)
- **Registration disabled, everything private.** The instance answers only to your login. Nobody else can even see the repos exist.

### The three scripts that ship with this guide

| File | What it does |
|------|--------------|
| `forgejo-install.conf` | The one file you edit: domain, admin details, Cloudflare token. |
| `forgejo-install.sh` | Does everything in this guide automatically, in the safe order. |
| `forgejo-backup.sh` | Daily full backup (repos, DB, config) with retention + cron. |
| `forgejo-update.sh` | Checks for a new Forgejo release, verifies sha256, swaps the binary, health-checks, auto-rolls-back on failure. |

Parts 1–5 walk the manual path so you understand every command. Parts 6–8 are the operational side: the scripts, daily git use, backups, updates. Appendix A is a cheat sheet you will keep coming back to.

One rule throughout: **the web installer is never exposed.** The install script locks the config (`INSTALL_LOCK = true`) and creates your admin account from the command line before Nginx ever serves a page — a half-installed Forgejo is never reachable from the internet.

---

## Part 1 — Cloudflare: DNS Record and API Token

Two one-time jobs in the Cloudflare dashboard.

### 1.1 Point the domain at your VPS

In the Cloudflare dashboard, pick your domain → **DNS → Records → Add record**:

| Field | Value |
|-------|-------|
| Type | `A` |
| Name | `git` (gives you `git.example.com`; or `@` for the apex domain) |
| IPv4 address | your VPS public IP |
| Proxy status | **Proxied (orange cloud)** — this is the default |
| TTL | Auto |

The orange cloud is the whole point: traffic flows through Cloudflare, your VPS IP stays private, and the firewall rules later will only accept web traffic from Cloudflare.

### 1.2 Set the SSL mode to Full (strict)

**SSL/TLS → Overview → set the mode to "Full (strict)"**.

This tells Cloudflare to connect to your origin over HTTPS and to *verify* your certificate. If you leave it on the default "Flexible", you will get redirect loops (Cloudflare asks for HTTPS, your server redirects to HTTPS, forever). "Full (strict)" works because we issue a real Let's Encrypt certificate.

### 1.3 Create the API token (for certificate issuance)

The Let's Encrypt DNS-01 challenge needs a token that can create one TXT record in your zone — nothing more.

1. Cloudflare dashboard → **My Profile → API Tokens → Create Token**.
2. Use the **"Edit zone DNS"** template.
3. **Permissions**: `Zone → DNS → Edit`.
4. **Zone Resources**: `Include → Specific zone → your domain` (scope it to one zone, not all zones).
5. Create, and copy the token somewhere safe. It is shown **only once**.

Paste it into `forgejo-install.conf` later, or use it manually in Part 4.

> **Security note:** this token can edit DNS records in your zone. That is enough for DNS-01 but it is still a credential — store it like a password. If it ever leaks, roll it in the same dashboard (API Tokens → Roll).

---

## Part 2 — Base Server Prep

Skip this part if you already ran `vps-setup.sh` + `vps-harden.sh` from the VPS toolkit — just make sure you know your SSH port (default there: 2222).

The manual equivalent of what the install script's Phase 1 does:

```bash
# Update everything
sudo apt update && sudo apt full-upgrade -y

# Install what Forgejo needs
sudo apt install -y git git-lfs nginx certbot \
                    python3-certbot-dns-cloudflare sqlite3 curl
```

### Firewall

```bash
sudo apt install -y ufw

# 1. ALWAYS allow your admin SSH port first
sudo ufw allow 2222/tcp        # use 22 if you have not moved SSH

# 2. Restrict web ports to Cloudflare only (recommended!)
#    Fetch the current ranges and allow 80/443 from each:
for cidr in $(curl -fsSL https://www.cloudflare.com/ips-v4); do
  sudo ufw allow from "$cidr" to any port 80 proto tcp
  sudo ufw allow from "$cidr" to any port 443 proto tcp
done

# 3. Enable and verify
sudo ufw enable
sudo ufw status | head -20
```

If you later want to serve the site without Cloudflare, remove those rules with `sudo ufw status numbered` → `sudo ufw delete <N>` and add blanket rules instead.

### Fail2ban and automatic updates

```bash
sudo apt install -y fail2ban
sudo systemctl enable --now fail2ban

sudo apt install -y unattended-upgrades apt-listchanges
echo "unattended-upgrades unattended-upgrades/enable_auto_updates boolean true" | sudo debconf-set-selections
sudo dpkg-reconfigure -f noninteractive -plow unattended-upgrades
```

Fail2ban here guards your **admin SSH** logins. The web side is guarded by Cloudflare's WAF and rate limiting (dashboard → Security → WAF), which see the real client IPs before they ever reach you.

---

## Part 3 — Install Forgejo (Manual Method)

### 3.1 Create the dedicated `git` user

Forgejo must never run as root. It runs as an unprivileged system user — traditionally named `git`:

```bash
sudo adduser --system --shell /bin/bash --gecos 'Git Version Control' \
             --group --disabled-password --home /home/git git
```

`--disabled-password` means nobody can log in as this user with a password — it is a service account, not a login account.

### 3.2 Create the directory layout

```bash
sudo mkdir -p /var/lib/forgejo/{custom,data,log}
sudo chown -R git:git /var/lib/forgejo
sudo chmod -R 750 /var/lib/forgejo

sudo mkdir /etc/forgejo
sudo chown root:git /etc/forgejo
sudo chmod 750 /etc/forgejo
```

| Path | Contents | Owner |
|------|----------|-------|
| `/usr/local/bin/forgejo` | the binary | root, 755 |
| `/etc/forgejo/app.ini` | configuration + secrets | root:git, 640 |
| `/var/lib/forgejo/custom/` | templates, options | git:git |
| `/var/lib/forgejo/data/` | SQLite DB, repos, LFS, avatars | git:git |
| `/var/lib/forgejo/log/` | Forgejo's own logs | git:git |

### 3.3 Download the binary and verify it

Find the latest release and download it for your architecture. For x86_64:

```bash
# Check what the latest release is
curl -fsSL https://codeberg.org/api/v1/repos/forgejo/forgejo/releases/latest \
  | grep -oP '"tag_name"\s*:\s*"\K[^"]+'
# e.g. v17.0.2 — substitute below

VER="17.0.2"
curl -fsSL -o /tmp/forgejo-bin \
  "https://codeberg.org/forgejo/forgejo/releases/download/v${VER}/forgejo-${VER}-linux-amd64"
curl -fsSL -o /tmp/forgejo-bin.sha256 \
  "https://codeberg.org/forgejo/forgejo/releases/download/v${VER}/forgejo-${VER}-linux-amd64.sha256"

# Verify (must print OK)
cd /tmp && mv forgejo-bin "forgejo-${VER}-linux-amd64" \
  && mv forgejo-bin.sha256 "forgejo-${VER}-linux-amd64.sha256" \
  && sha256sum -c "forgejo-${VER}-linux-amd64.sha256"

sudo install -m 755 "/tmp/forgejo-${VER}-linux-amd64" /usr/local/bin/forgejo
```

> For extra assurance you can also verify the GPG signature — the `.asc` files and instructions are on the [Forgejo download page](https://forgejo.org/download/). The scripts in this kit do the SHA256 check automatically.

### 3.4 Generate the configuration

Secrets first — the binary can generate them:

```bash
SECRET_KEY=$(forgejo generate secret SECRET_KEY)
INTERNAL_TOKEN=$(forgejo generate secret INTERNAL_TOKEN)
LFS_JWT=$(forgejo generate secret LFS_JWT_SECRET)
```

Then write `/etc/forgejo/app.ini`:

```bash
sudo tee /etc/forgejo/app.ini > /dev/null <<EOF
APP_NAME = My Forge
RUN_USER = git
RUN_MODE = prod
WORK_PATH = /var/lib/forgejo

[database]
DB_TYPE = sqlite3
PATH = /var/lib/forgejo/data/forgejo.db

[server]
DOMAIN = git.example.com
ROOT_URL = https://git.example.com/
HTTP_ADDR = 127.0.0.1
HTTP_PORT = 3000
DISABLE_SSH = true
LFS_START_SERVER = true
LFS_JWT_SECRET = ${LFS_JWT}

[security]
INSTALL_LOCK = true
SECRET_KEY = ${SECRET_KEY}
INTERNAL_TOKEN = ${INTERNAL_TOKEN}
LOGIN_REMEMBER_DAYS = 14
MIN_PASSWORD_LENGTH = 12
PASSWORD_COMPLEXITY = lower,upper,digit
DEFAULT_KEEP_EMAIL_PRIVATE = true

[service]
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

sudo chown root:git /etc/forgejo/app.ini
sudo chmod 640 /etc/forgejo/app.ini
```

The lines that matter most:

- **`INSTALL_LOCK = true`** — the web-based setup wizard is disabled. A half-configured Forgejo is never exposed to the internet.
- **`HTTP_ADDR = 127.0.0.1`** — Forgejo only listens on localhost. Nginx is the only thing that can talk to it.
- **`DISABLE_SSH = true`** — no git SSH listener at all; every clone/push goes over HTTPS.
- **`DISABLE_REGISTRATION = true` + `REQUIRE_SIGNIN_VIEW = true`** — a single-user, fully private instance. Even the list of repos needs your login.

### 3.5 Create the systemd service

```bash
sudo tee /etc/systemd/system/forgejo.service > /dev/null <<'EOF'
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

sudo systemctl daemon-reload
sudo systemctl enable --now forgejo

# Create the database schema
sudo -u git forgejo migrate --config /etc/forgejo/app.ini

# Verify it is alive on localhost only
sudo systemctl status forgejo --no-pager
curl -s http://127.0.0.1:3000/api/health
```

### 3.6 Create your admin account (from the CLI, not the web)

Because the web installer is locked, the first admin is created from the command line:

```bash
sudo -u git forgejo admin user create \
  --admin \
  --config /etc/forgejo/app.ini \
  --username admin \
  --email you@example.com \
  --password "$(openssl rand -base64 18)"
```

Print a password you can keep — or generate one, log in, and change it immediately. If you ever lose it:

```bash
sudo -u git forgejo admin user change-password \
  --config /etc/forgejo/app.ini -u admin -p NEWPASSWORD
```

At this point Forgejo is running, but only reachable on localhost. The next part puts Nginx and TLS in front.

---

## Part 4 — Nginx, Real IPs, and the TLS Certificate

### 4.1 Restore visitor IPs behind Cloudflare

Everything arrives from Cloudflare IPs. This snippet makes nginx log the real client IP (from the `CF-Connecting-IP` header), which keeps your logs and any rate-limiting meaningful:

```bash
sudo tee /etc/nginx/snippets/cloudflare-realip.conf > /dev/null <<EOF
# Cloudflare real-IP restoration — regenerate when CF ranges change
$(curl -fsSL https://www.cloudflare.com/ips-v4 | sed 's/^/set_real_ip_from /; s/$/;/')
$(curl -fsSL https://www.cloudflare.com/ips-v6 | sed 's/^/set_real_ip_from /; s/$/;/')
real_ip_header CF-Connecting-IP;
EOF
```

### 4.2 Issue the certificate (DNS-01)

Write the Cloudflare token to the credentials file certbot will use:

```bash
sudo mkdir -p /etc/letsencrypt
sudo tee /etc/letsencrypt/cloudflare.ini > /dev/null <<'EOF'
dns_cloudflare_api_token = YOUR_CF_API_TOKEN
EOF
sudo chmod 600 /etc/letsencrypt/cloudflare.ini

sudo certbot certonly \
  --dns-cloudflare \
  --dns-cloudflare-credentials /etc/letsencrypt/cloudflare.ini \
  --dns-cloudflare-propagation-seconds 30 \
  -d git.example.com \
  -m you@example.com \
  --agree-tos --non-interactive \
  --deploy-hook "systemctl reload nginx"
```

Because the challenge happens in DNS, this works even with the proxy ON and nothing listening on port 80 yet. Renewal is automatic (`systemctl list-timers certbot.timer`), and the deploy hook reloads nginx after each renewal.

### 4.3 The nginx site

```bash
sudo tee /etc/nginx/sites-available/forgejo.conf > /dev/null <<'EOF'
include /etc/nginx/snippets/cloudflare-realip.conf;

server {
    listen 80;
    server_name git.example.com;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name git.example.com;

    ssl_certificate     /etc/letsencrypt/live/git.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/git.example.com/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 1d;
    ssl_session_tickets off;

    # Git pushes can be large
    client_max_body_size 512m;

    add_header Strict-Transport-Security "max-age=31536000" always;

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 300s;
        proxy_send_timeout 300s;
        proxy_buffering off;
        proxy_http_version 1.1;
    }
}
EOF

sudo ln -sf /etc/nginx/sites-available/forgejo.conf /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default

sudo nginx -t && sudo systemctl reload nginx
```

Notes: `client_max_body_size 512m` allows large pushes and LFS uploads through nginx; `proxy_buffering off` streams push progress instead of buffering it; the long timeouts keep big clones from being cut off.

### 4.4 Verify

From the server:

```bash
# Direct to Forgejo (bypasses nginx)
curl -s http://127.0.0.1:3000/api/health

# Through nginx with proper SNI (bypasses Cloudflare)
curl -s --resolve git.example.com:443:127.0.0.1 https://git.example.com/api/health
```

From your laptop:

```
https://git.example.com
```

If the last check fails from the laptop but works from the server, it is almost always DNS propagation or the record not being proxied — give it a few minutes and re-check.

---

## Part 5 — First Login and Lockdown

Browse to `https://git.example.com` and log in with the admin account from 3.6. Then:

1. **Change the password** (top-right avatar → *Settings → Account*). If the install script printed a random one, this is the moment to replace it. Make it long; `MIN_PASSWORD_LENGTH` is set to 12.
2. **Enable two-factor authentication** — *Settings → Security → Two-Factor Authentication*. Use an app (Aegis, 1Password, Google Authenticator…) and **save the scratch tokens** somewhere safe. This is the single best protection for the account that owns everything.
3. **Create a git access token** — *Settings → Applications → Generate new token*. Give it a name and at minimum the `repository` scope (add `write:organization` only if you need it). Copy it now: it is shown once.
4. **Optional hardening in the admin panel** (avatar → *Site Administration*):
   - Under *Identity & Access*, confirm only your one user exists.
   - *Disable* "Allow new user registrations" is already enforced by config; the panel confirms it.

### The one Cloudflare setting worth adding

Dashboard → your domain → **Security → WAF → Rate limiting rules** (free plan includes a basic version): create a rule like *"URI Path contains `/user/login`*, requests > 10 per minute per IP → Block for 10 minutes". Bots hammering the login form die at the edge, never touching your server.

---

## Part 6 — Using the Scripts

Everything above, automated.

### Install

```bash
# 1. Edit the config
nano forgejo-install.conf
#    DOMAIN, ADMIN_USERNAME, ADMIN_EMAIL, CF_API_TOKEN are required

# 2. Run it (as root or sudo, on the VPS)
chmod +x forgejo-install.sh
sudo ./forgejo-install.sh
```

The script prints everything it does, asks one confirmation, and ends with your URL, username, and (if you did not set one) a randomly generated password shown **once**. It also installs the daily backup cron automatically.

Re-running is safe: it refuses to reinstall over an existing Forgejo and tells you to use the update script instead.

### Back up

```bash
sudo ./forgejo-backup.sh --test      # run one now, verbose
sudo ./forgejo-backup.sh --install-cron   # schedule it daily at 03:30
```

Backups are complete snapshots (repos, SQLite database, config, LFS, avatars) as zip files in `/var/backups/forgejo/`, pruned after 14 days by default (`BACKUP_KEEP` in the config). The log is `/var/log/forgejo-backup.log`.

> **Offsite or it did not happen.** Local backups survive a bad update, not a dead disk. The simplest offsite copy:
> `rclone` (or `scp`) the newest `/var/backups/forgejo/forgejo-dump-*.zip` to cloud storage or your laptop on a schedule.

### Update

```bash
sudo ./forgejo-update.sh --check    # just look for a new version
sudo ./forgejo-update.sh            # back up, download, verify, swap, restart
```

The update script verifies the SHA256, refuses to jump multiple major versions without an explicit confirmation, and **automatically rolls back** to the previous binary if the new one fails its health check. The old binary is kept at `/usr/local/bin/forgejo.bak-<version>` — delete it after a few good days.

---

## Part 7 — Day-to-Day Git Usage

You work with Forgejo exactly like GitHub, over HTTPS, with a token instead of a password.

### Clone

```bash
git clone https://git.example.com/admin/my-repo.git
Username: admin
Password: <paste the access token, not your login password>
```

Create the repo first in the web UI (big **+** → *New Repository*), then push to it, or create it empty locally and push.

### Stop typing the token every time

```bash
# Cache in memory for 8 hours (safer — nothing written to disk)
git config --global credential.helper 'cache --timeout=28800'

# or: store in plaintext ~/.git-credentials (convenient, less safe)
git config --global credential.helper store
```

On a desktop Linux machine, `libsecret` stores it in the keyring instead: `git config --global credential.helper /usr/share/doc/git/contrib/credential/libsecret/git-credential-libsecret` (install `libsecret-tools` first).

### Large files: LFS

Already enabled server-side. Just opt the repo in:

```bash
git lfs install                       # once per machine
cd my-repo
git lfs track "*.psd" "*.zip"         # patterns to store in LFS
git add .gitattributes && git commit -m "Enable LFS"
```

### One Cloudflare caveat

The free Cloudflare plan rejects request bodies over **100 MB**. Ordinary commits are nowhere near that, but a multi-hundred-MB push or LFS upload in one shot can fail with `413`. Workarounds: push in smaller commits, use LFS (chunks), or temporarily set the DNS record to *DNS only* (gray cloud) for the one big push from a network that can reach your VPS directly, then re-enable the proxy. With the firewall restricted to Cloudflare ranges, gray-clouding also requires temporarily allowing your IP:

```bash
sudo ufw allow from YOUR.IP.HERE to any port 443 proto tcp
# ... push ...
sudo ufw delete allow from YOUR.IP.HERE to any port 443 proto tcp
# ... and re-enable the orange cloud in Cloudflare ...
```

---

## Part 8 — Maintenance, Monitoring, Restore

### Weekly checklist

```bash
systemctl is-active forgejo nginx                    # both should say active
sudo journalctl -u forgejo --since "7 days" -p warning..alert | tail -30
sudo tail -20 /var/log/forgejo-backup.log            # last backup OK?
ls -lh /var/backups/forgejo/ | tail -5               # dumps exist and are large
sudo certbot renew --dry-run                         # renewal will work?
df -h /var/lib/forgejo                               # disk headroom
```

### Updating

```bash
sudo ./forgejo-update.sh --check     # see what's new first
sudo ./forgejo-update.sh             # apply (backup + rollback included)
sudo apt update && sudo apt full-upgrade -y   # OS packages, then:
sudo reboot                                    # only if the kernel was updated
```

### Restoring from a backup

The dump is a zip of the whole instance. The full procedure is in the [Forgejo upgrade/restore docs](https://forgejo.org/docs/latest/admin/upgrade/); the short version for disaster recovery on a fresh server:

```bash
# 1. Install Forgejo (same version) but do NOT create an admin
# 2. Stop it
sudo systemctl stop forgejo

# 3. Unpack the dump
sudo unzip /var/backups/forgejo/forgejo-dump-YYYY-MM-DD_HHMMSS.zip -d /tmp/restore

# 4. Put things back
sudo rsync -a /tmp/restore/data/ /var/lib/forgejo/data/
sudo rsync -a /tmp/restore/custom/ /var/lib/forgejo/custom/
sudo cp /tmp/restore/app.ini /etc/forgejo/app.ini
sudo chown -R git:git /var/lib/forgejo
sudo chown root:git /etc/forgejo/app.ini && sudo chmod 640 /etc/forgejo/app.ini

# 5. Restart
sudo systemctl start forgejo
```

Test the procedure once on a scratch server — a backup you have never restored is a hope, not a backup.

---

## Part 9 — Troubleshooting

**502 Bad Gateway from Cloudflare.** Nginx is up but Forgejo is not, or the wrong port. Check `systemctl status forgejo`, `journalctl -u forgejo -n 50`, and that nginx's `proxy_pass` matches `HTTP_PORT` in `app.ini`.

**Redirect loop (page reloads forever).** Cloudflare SSL mode is "Flexible". Set it to **Full (strict)** (Part 1.2).

**`curl` works from the server but the site is down for you.** Either DNS has not propagated yet, or the record is not proxied (orange cloud), or — if you gray-clouded it — the firewall is (correctly) blocking non-Cloudflare traffic. Re-enable the proxy.

**Let's Encrypt renewal fails.** Check `sudo certbot renew --dry-run` and `systemctl status certbot.timer`. The usual cause is a rolled or revoked Cloudflare token — update `/etc/letsencrypt/cloudflare.ini`.

**Lost the admin password.** `sudo -u git forgejo admin user change-password --config /etc/forgejo/app.ini -u admin -p NEWPASSWORD`.

**Locked out of 2FA.** Use a scratch token. If those are gone too, the account-level reset is: disable 2FA in the database is messy — instead create a second admin from the CLI, log in with it, and reset 2FA for the first account from the web UI:

```bash
sudo -u git forgejo admin user create \
  --admin --config /etc/forgejo/app.ini \
  --username rescue --email rescue@example.com --password SomeLongPassword1
```

**A push fails with 413.** Cloudflare's 100 MB body limit — see Part 7.

**Forgejo will not start after a config edit.** Nine times out of ten, an `app.ini` typo. `sudo journalctl -u forgejo -n 30` names the exact line. Fix, then `systemctl restart forgejo`.

**Adding SSH for git later.** Set `DISABLE_SSH = false` and `START_SSH_SERVER = true` + `SSH_PORT` (e.g. 2266) in `app.ini`, open that port in UFW to everyone (Cloudflare cannot proxy SSH), and create a gray-cloud (DNS only) record like `ssh.example.com` pointing at the VPS, then set `SSH_DOMAIN = ssh.example.com`. Clones become `ssh://git@ssh.example.com:2266/admin/my-repo.git`. This adds surface — only do it if HTTPS tokens genuinely are not enough.

---

## Appendix A — Command Quick Reference

```bash
# Service
sudo systemctl status forgejo          # is it up?
sudo systemctl restart forgejo         # after app.ini edits
sudo journalctl -u forgejo -f          # follow live logs

# Health
curl -s http://127.0.0.1:3000/api/health
curl -s --resolve git.example.com:443:127.0.0.1 https://git.example.com/api/health

# Admin CLI (run as root, they act as the git user)
sudo -u git forgejo admin user list --config /etc/forgejo/app.ini
sudo -u git forgejo admin user create --admin --config /etc/forgejo/app.ini \
     --username NAME --email EMAIL --password PASS
sudo -u git forgejo admin user change-password --config /etc/forgejo/app.ini -u NAME -p PASS

# Certificates
sudo certbot renew --dry-run
sudo certbot certificates
systemctl list-timers certbot.timer

# Nginx
sudo nginx -t && sudo systemctl reload nginx
sudo tail -50 /var/log/nginx/access.log

# Backups
sudo ./forgejo-backup.sh --test
sudo tail -20 /var/log/forgejo-backup.log
ls -lh /var/backups/forgejo/

# Firewall
sudo ufw status verbose
sudo ufw status numbered           # find a rule's number
sudo ufw delete N                  # remove rule N

# Updates
sudo ./forgejo-update.sh --check
sudo ./forgejo-update.sh
```

---

## Appendix B — The app.ini Settings That Matter

| Setting | Value here | Why |
|---------|-----------|-----|
| `INSTALL_LOCK` | `true` | Web setup wizard disabled; config only via CLI |
| `HTTP_ADDR` | `127.0.0.1` | Forgejo unreachable except via nginx |
| `DISABLE_SSH` | `true` | Git over HTTPS only; no SSH surface |
| `DISABLE_REGISTRATION` | `true` | No sign-ups, ever |
| `REQUIRE_SIGNIN_VIEW` | `true` | Even repo listings need your login |
| `SHOW_FOOTER_VERSION` | `false` | Do not advertise the version publicly |
| `MIN_PASSWORD_LENGTH` | `12` | For the (single) account that matters |
| `LFS_START_SERVER` | `true` | Large-file support on |
| `ROOT_URL` | `https://…/` | Correct links in emails, webhooks, clones |
| `WORK_PATH` | `/var/lib/forgejo` | All state under one directory, easy to back up |

After any edit: `sudo systemctl restart forgejo`, then `journalctl -u forgejo -n 20` to confirm it came back.

The full reference: [Configuration Cheat Sheet](https://forgejo.org/docs/latest/admin/config-cheat-sheet/).

---

## Appendix C — Growing Out of SQLite

SQLite is the right choice today. Revisit if you see all of these: multiple daily users, CI hammering the instance (hundreds of jobs/day), or the DB file passing a few GB with write contention (watch `database locked` warnings in the logs).

The migration is a documented, supported path — [Forgejo docs: migration](https://forgejo.org/docs/latest/admin/migration/):

1. Install PostgreSQL and create a `forgejo` database + user.
2. Stop Forgejo. Take a backup.
3. Change `[database]` to `DB_TYPE = postgres`, `HOST = 127.0.0.1:5432`, and credentials.
4. Run `sudo -u git forgejo migrate --config /etc/forgejo/app.ini` — the data copies across.
5. Start Forgejo and verify. Keep the SQLite file for a week as a safety net.

Your 12 CPU / 48 GB machine will not notice the difference; the change is about concurrent-write robustness, not speed.

---

*End of guide. Questions live in `README.md` next to the scripts — and the Forgejo community at https://forgejo.org/chat/ is genuinely friendly.*
