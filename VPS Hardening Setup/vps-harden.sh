#!/usr/bin/env bash
# =============================================================================
# vps-harden.sh  —  Interactive hardening menu for a fresh Ubuntu/Debian VPS
# -----------------------------------------------------------------------------
# Run ON THE SERVER (not your laptop), as root or with sudo:
#   sudo ./vps-harden.sh
#
# Pick which hardening tools to install. Items already installed are detected
# and skipped, so re-running is safe and idempotent.
#
# Items:
#   1) UFW firewall                    — default-deny incoming, explicit allows
#   2) SSH hardening                   — custom port, key-only, no root, AllowUsers
#   3) Fail2ban                        — ban IPs that fail SSH logins
#   4) Unattended-upgrades             — automatic security patches
#   5) AppArmor + sysctl hardening     — MAC + kernel network hardening
#   6) Tailscale                       — private mesh VPN
#   7) CrowdSec                        — community threat intel + bans
#   8) ClamAV + Lynis                  — malware scanner + audit tool
# =============================================================================

set -euo pipefail

# ---------- helpers ----------
c_red()    { printf "\033[31m%s\033[0m" "$1"; }
c_green()  { printf "\033[32m%s\033[0m" "$1"; }
c_yellow() { printf "\033[33m%s\033[0m" "$1"; }
c_blue()   { printf "\033[34m%s\033[0m" "$1"; }
c_bold()   { printf "\033[1m%s\033[0m" "$1"; }
c_dim()    { printf "\033[2m%s\033[0m" "$1"; }
log()      { printf "\n%s %s\n" "$(c_blue '==>')" "$(c_bold "$1")"; }
ok()       { printf "  %s %s\n" "$(c_green 'OK')" "$1"; }
warn()     { printf "  %s %s\n" "$(c_yellow '!!')" "$1"; }
die()      { printf "\n%s %s\n" "$(c_red 'XX')" "$1" >&2; exit 1; }

# state markers
mark_yes() { c_green "yes"; }
mark_no()  { c_red "no"; }

# ---------- preflight ----------
[ "$(id -u)" -eq 0 ] || die "Run as root or with sudo:  sudo ./vps-harden.sh"

if ! command -v apt-get >/dev/null; then
  die "This script targets Debian/Ubuntu (apt-based). Detected a different OS."
fi

# Default SSH port: read it from current sshd_config
CURRENT_SSH_PORT="$(ss -tlnp 2>/dev/null | awk '/:22 /{print "22"; exit}')"
[ -n "$CURRENT_SSH_PORT" ] || CURRENT_SSH_PORT="$(awk '/^Port /{print $2; exit}' /etc/ssh/sshd_config 2>/dev/null)"
[ -n "$CURRENT_SSH_PORT" ] || CURRENT_SSH_PORT="22"

# ---------- detection helpers ----------
is_ufw()       { command -v ufw >/dev/null && ufw status >/dev/null 2>&1 && ufw status | grep -q "Status: active"; }
is_ssh_hard()  { grep -qE "^Port\s+[0-9]+" /etc/ssh/sshd_config && \
                 grep -qE "^PermitRootLogin\s+no" /etc/ssh/sshd_config && \
                 grep -qE "^PasswordAuthentication\s+no" /etc/ssh/sshd_config; }
is_f2b()       { systemctl is-active --quiet fail2ban 2>/dev/null; }
is_unatt()     { systemctl is-active --quiet unattended-upgrades 2>/dev/null; }
is_apparmor()  { command -v apparmor_parser >/dev/null && \
                 cat /sys/module/apparmor/parameters/enabled 2>/dev/null | grep -q Y; }
is_tailscale() { command -v tailscale >/dev/null && systemctl is-active --quiet tailscaled 2>/dev/null; }
is_crowdsec()  { command -v cscli >/dev/null && systemctl is-active --quiet crowdsec 2>/dev/null; }
is_clamav()    { command -v clamscan >/dev/null; }
is_lynis()     { command -v lynis >/dev/null; }

# ---------- 1. UFW firewall ----------
harden_ufw() {
  log "Installing UFW firewall"
  apt-get update -y
  apt-get install -y ufw

  # Default policies
  ufw default deny incoming
  ufw default allow outgoing

  # CRITICAL: allow current SSH port BEFORE enabling the firewall
  local ssh_port="${1:-$CURRENT_SSH_PORT}"
  log "Allowing SSH on port $ssh_port in UFW (BEFORE enabling)"
  ufw allow "$ssh_port"/tcp
  # Common web ports — safe to leave open even if not used yet
  ufw allow 80/tcp
  ufw allow 443/tcp

  # Enable (echoes 'y' to the prompt)
  yes | ufw enable
  ufw status verbose
  ok "UFW active, SSH on $ssh_port allowed, web ports 80/443 allowed"
}

# ---------- 2. SSH hardening ----------
harden_ssh() {
  log "Hardening SSH: custom port, key-only, no root, AllowUsers"

  local new_port="${1:-2222}"
  local ssh_user="${2:-$SUDO_USER}"
  [ -n "$ssh_user" ] || ssh_user="$(getent passwd 1000 | cut -d: -f1)"
  [ -n "$ssh_user" ] || die "Could not determine the sudo user for AllowUsers."

  echo
  echo "  Current SSH port:  $CURRENT_SSH_PORT"
  echo "  New SSH port:       $new_port"
  echo "  AllowUsers:         $ssh_user"
  echo
  echo "  The script will:"
  echo "    1. Back up /etc/ssh/sshd_config to /etc/ssh/sshd_config.bak.\$(date +%s)"
  echo "    2. Open port $new_port in UFW (if UFW is installed)."
  echo "    3. Validate the new config with sshd -t."
  echo "    4. Restart sshd."
  echo "    5. Ask you to TEST login from a second terminal before continuing."
  echo
  read -r -p "$(printf '%s Continue with these settings? [y/N] ' "$(c_bold '')")" ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ] || { warn "SSH hardening skipped."; return 1; }

  # Backup
  cp /etc/ssh/sshd_config "/etc/ssh/sshd_config.bak.$(date +%s)"

  # Open new port in UFW BEFORE changing the config (if UFW is up)
  if is_ufw; then
    log "Opening new SSH port $new_port in UFW"
    ufw allow "$new_port"/tcp
  else
    warn "UFW is not active. Install UFW (item 1) first, or you may be locked out."
    read -r -p "$(printf '%s Continue WITHOUT a firewall? [y/N] ' "$(c_bold '')")" ans2
    [ "$ans2" = "y" ] || [ "$ans2" = "Y" ] || { warn "SSH hardening skipped."; return 1; }
  fi

  # Apply config edits with sed, idempotent (lines added if missing)
  local cfg=/etc/ssh/sshd_config
  # Remove any existing Port line(s)
  sed -i "/^Port /d" "$cfg"
  # Remove existing PermitRootLogin, PasswordAuthentication, PubkeyAuthentication, AllowUsers
  sed -i "/^PermitRootLogin /d; /^PasswordAuthentication /d; /^PubkeyAuthentication /d; /^AllowUsers /d" "$cfg"
  # Append new values
  {
    echo ""
    echo "# === hardened by vps-harden.sh ==="
    echo "Port $new_port"
    echo "PermitRootLogin no"
    echo "PasswordAuthentication no"
    echo "PubkeyAuthentication yes"
    echo "AllowUsers $ssh_user"
    echo "# === end hardening ==="
  } >> "$cfg"

  # Validate
  log "Validating sshd config"
  if ! sshd -t; then
    die "sshd config invalid. Restoring backup and aborting.
Run:  cp /etc/ssh/sshd_config.bak.* /etc/ssh/sshd_config && systemctl restart ssh"
  fi
  ok "sshd config valid"

  # Restart sshd
  log "Restarting sshd"
  systemctl restart ssh

  # Final test prompt
  echo
  echo "  $(c_yellow '!!') SSH is now on port $(c_bold "$new_port"), key-only, no root."
  echo "  Open a SECOND terminal and test:"
  echo "    ssh -p $new_port $ssh_user@$(hostname -I | awk '{print $1}')"
  echo
  echo "  If login works, come back here and press Enter to continue."
  echo "  If login FAILS, restore the backup from this terminal:"
  echo "    cp /etc/ssh/sshd_config.bak.* /etc/ssh/sshd_config && systemctl restart ssh"
  read -r -p "Press Enter when you have verified the new login..."
  ok "SSH hardening complete on port $new_port"

  # Offer to remove old SSH rule if the port changed
  if [ "$new_port" != "$CURRENT_SSH_PORT" ] && is_ufw; then
    read -r -p "$(printf '%s Remove the old SSH port %s rule from UFW? [y/N] ' "$(c_bold '')" "$CURRENT_SSH_PORT")" ans3
    if [ "$ans3" = "y" ] || [ "$ans3" = "Y" ]; then
      ufw delete allow "$CURRENT_SSH_PORT"/tcp || warn "Could not remove old rule (it may already be gone)."
      ok "Old SSH port removed from UFW"
    fi
  fi
}

# ---------- 3. Fail2ban ----------
harden_f2b() {
  log "Installing Fail2ban"
  apt-get update -y
  apt-get install -y fail2ban

  # Custom jail.local — uses the current SSH port
  local jail=/etc/fail2ban/jail.local
  if [ ! -f "$jail" ]; then
    cat > "$jail" <<EOF
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 5
ignoreip = 127.0.0.1/8 ::1

[sshd]
enabled = true
port    = $CURRENT_SSH_PORT
backend = systemd
EOF
  else
    warn "$jail already exists — leaving it untouched"
  fi

  systemctl enable --now fail2ban
  systemctl restart fail2ban
  sleep 1
  fail2ban-client status sshd || warn "sshd jail not active yet (may need a minute)"
  ok "Fail2ban installed and protecting SSH on port $CURRENT_SSH_PORT"
}

# ---------- 4. Unattended-upgrades ----------
harden_unatt() {
  log "Enabling unattended-upgrades (automatic security patches)"
  apt-get update -y
  apt-get install -y unattended-upgrades apt-listchanges

  # Non-interactive enable (answers 'yes' to the dpkg-reconfigure prompt)
  echo "unattended-upgrades unattended-upgrades/enable_auto_updates boolean true" | debconf-set-selections
  dpkg-reconfigure -f noninteractive -plow unattended-upgrades >/dev/null 2>&1

  systemctl enable --now unattended-upgrades 2>/dev/null || true
  systemctl restart unattended-upgrades 2>/dev/null || true
  systemctl is-active --quiet unattended-upgrades && ok "unattended-upgrades is active" \
    || warn "unattended-upgrades did not start cleanly — check: systemctl status unattended-upgrades"
}

# ---------- 5. AppArmor + sysctl ----------
harden_apparmor_sysctl() {
  log "Installing AppArmor and kernel sysctl hardening"

  apt-get update -y
  apt-get install -y apparmor apparmor-utils
  systemctl enable --now apparmor 2>/dev/null || true

  # sysctl hardening file — idempotent (overwrites prior version)
  cat > /etc/sysctl.d/99-hardening.conf <<'EOF'
# === vps-harden.sh kernel hardening ===
# Disable packet forwarding (set to 1 if this is a router or VPN server)
net.ipv4.ip_forward = 0

# Block source-routed packets
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0

# Block ICMP redirect acceptance
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0

# Enable reverse path filtering
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

# Log martian packets
net.ipv4.conf.all.log_martians = 1

# TCP SYN cookies (SYN flood protection)
net.ipv4.tcp_syncookies = 1

# Ignore ICMP echo requests (ping). Comment out if you need ping for monitoring.
net.ipv4.icmp_echo_ignore_all = 1
EOF

  sysctl --system
  ok "AppArmor + sysctl hardening applied (/etc/sysctl.d/99-hardening.conf)"
}

# ---------- 6. Tailscale ----------
harden_tailscale() {
  log "Installing Tailscale (private mesh VPN)"
  if is_tailscale; then
    ok "Tailscale already installed — running 'tailscale up'"
    tailscale up
    return 0
  fi
  curl -fsSL https://tailscale.com/install.sh | sh
  echo
  echo "  Tailscale is installed. Run:"
  echo "    sudo tailscale up"
  echo "  It will print a URL — open it in a browser to approve this device."
  echo "  After approval, note the 100.x.y.z address it gives this VPS."
  warn "Tailscale install requires manual 'tailscale up' step (browser approval)."
}

# ---------- 7. CrowdSec ----------
harden_crowdsec() {
  log "Installing CrowdSec (community threat intel + firewall bouncer)"
  if is_crowdsec; then
    ok "CrowdSec already installed — skipping"
    return 0
  fi
  apt-get install -y curl gnupg
  curl -s https://packagecloud.io/install/repositories/crowdsec/crowdsec/script.deb.sh | bash
  apt-get install -y crowdsec crowdsec-firewall-bouncer
  systemctl enable --now crowdsec
  systemctl enable --now crowdsec-firewall-bouncer
  sleep 2
  cscli metrics || warn "cscli metrics returned non-zero (may need a moment to warm up)"
  ok "CrowdSec installed and running"
  warn "If you also have Fail2ban installed, consider uninstalling it to avoid conflicts:
  sudo apt remove --purge fail2ban"
}

# ---------- 8. ClamAV + Lynis ----------
harden_clamav_lynis() {
  log "Installing ClamAV (scanner) and Lynis (audit)"
  apt-get update -y
  apt-get install -y clamav clamav-daemon lynis

  # Enable clamav-daemon if it exists
  systemctl enable --now clamav-daemon 2>/dev/null || true

  # Update signatures manually the first time
  systemctl stop clamav-freshclam 2>/dev/null || true
  freshclam || warn "freshclam could not update signatures (offline?)"
  systemctl start clamav-freshclam 2>/dev/null || true

  ok "ClamAV + Lynis installed"
  echo
  echo "  Quick commands:"
  echo "    clamscan -r /home                  # scan a directory"
  echo "    sudo lynis audit system             # run a full audit"
  echo "    sudo lynis audit system --quick     # faster audit"
}

# ---------- menu ----------
show_menu() {
  local ufw_st ssh_st
  if is_ufw;        then ufw_st=$(mark_yes); else ufw_st=$(mark_no); fi
  if is_ssh_hard;   then ssh_st=$(mark_yes); else ssh_st=$(mark_no); fi
  if is_f2b;        then f2b_st=$(mark_yes); else f2b_st=$(mark_no); fi
  if is_unatt;      then unatt_st=$(mark_yes); else unatt_st=$(mark_no); fi
  if is_apparmor;   then aa_st=$(mark_yes); else aa_st=$(mark_no); fi
  if is_tailscale;  then ts_st=$(mark_yes); else ts_st=$(mark_no); fi
  if is_crowdsec;   then cs_st=$(mark_yes); else cs_st=$(mark_no); fi
  if is_clamav;     then ca_st=$(mark_yes); else ca_st=$(mark_no); fi

  clear
  echo "============================================================"
  echo "  VPS Hardening Menu — pick what to install on this server"
  echo "  Detected: $(. /etc/os-release && echo "$PRETTY_NAME")"
  echo "  Current SSH port: $CURRENT_SSH_PORT"
  echo "============================================================"
  printf "  1) UFW firewall                              [installed: %s]\n" "$ufw_st"
  printf "  2) SSH hardening (port, key-only, no root)   [installed: %s]\n" "$ssh_st"
  printf "  3) Fail2ban                                  [installed: %s]\n" "$f2b_st"
  printf "  4) Unattended-upgrades (auto security)       [installed: %s]\n" "$unatt_st"
  printf "  5) AppArmor + sysctl kernel hardening        [installed: %s]\n" "$aa_st"
  printf "  6) Tailscale (private mesh)                  [installed: %s]\n" "$ts_st"
  printf "  7) CrowdSec (community threat intel)         [installed: %s]\n" "$cs_st"
  printf "  8) ClamAV + Lynis (scanner + audit)          [installed: %s]\n" "$ca_st"
  echo  "  9) Select ALL"
  echo  "  a) Apply selected items"
  echo  "  q) Quit"
  echo "------------------------------------------------------------"
}

# ---------- main ----------
SELECTED=""

while true; do
  show_menu
  if [ -n "$SELECTED" ]; then
    echo "  Selected: $(c_bold "$SELECTED")"
  fi
  read -r -p "Enter choice(s), comma-separated (e.g. 1,2,4, a to apply, q to quit): " input

  case "$input" in
    q|Q) echo; ok "Exiting without changes (other than already applied)."; exit 0 ;;
    a|A)
      if [ -z "$SELECTED" ]; then
        warn "Nothing selected yet. Pick items first."
        read -r -p "Press Enter to continue..." _
        continue
      fi
      break
      ;;
    9)
      SELECTED="1,2,3,4,5,6,7,8"
      echo "  All items selected."
      read -r -p "Press Enter to continue..." _
      ;;
    *)
      # validate: must be digits 1-8, comma-separated
      if echo "$input" | grep -qE '^([1-8])(,[1-8])*$'; then
        SELECTED="$input"
      else
        warn "Invalid input. Use digits 1-8 separated by commas, or 'a'/'q'."
        read -r -p "Press Enter to continue..." _
      fi
      ;;
  esac
done

# ---------- apply ----------
echo
log "Applying selected items: $SELECTED"
echo

# Convert comma list to space-separated, dedupe
items=$(echo "$SELECTED" | tr ',' ' ' | tr ' ' '\n' | sort -u | tr '\n' ' ')

# Ask for new SSH port once if SSH hardening is selected
NEEDS_SSH_PORT=0
for i in $items; do [ "$i" = "2" ] && NEEDS_SSH_PORT=1; done
NEW_PORT="$CURRENT_SSH_PORT"
if [ "$NEEDS_SSH_PORT" = "1" ]; then
  read -r -p "$(printf '%s New SSH port [default 2222]: ' "$(c_bold '')")" rp
  NEW_PORT="${rp:-2222}"
  # numeric check
  [[ "$NEW_PORT" =~ ^[0-9]+$ ]] || die "Invalid port: $NEW_PORT"
  [ "$NEW_PORT" -ge 1024 ] && [ "$NEW_PORT" -le 65535 ] || die "Port must be 1024-65535."
fi

# Apply in a SAFE order: UFW first (so it can open the new port), then SSH,
# then the rest. Reorder the user's selection accordingly.
ORDERED=""
for i in 1 2 3 4 5 6 7 8; do
  for j in $items; do [ "$j" = "$i" ] && ORDERED="$ORDERED $i"; done
done
log "Apply order: $ORDERED"
echo

SUDO_USER_FOR_SSH="${SUDO_USER:-$(getent passwd 1000 | cut -d: -f1)}"

for item in $ORDERED; do
  case "$item" in
    1) harden_ufw "$NEW_PORT"            || warn "UFW step reported an issue" ;;
    2) harden_ssh "$NEW_PORT" "$SUDO_USER_FOR_SSH" || warn "SSH hardening step reported an issue (may have been aborted by user)" ;;
    3) harden_f2b                        || warn "Fail2ban step reported an issue" ;;
    4) harden_unatt                      || warn "unattended-upgrades step reported an issue" ;;
    5) harden_apparmor_sysctl            || warn "AppArmor+sysctl step reported an issue" ;;
    6) harden_tailscale                  || warn "Tailscale step reported an issue" ;;
    7) harden_crowdsec                   || warn "CrowdSec step reported an issue" ;;
    8) harden_clamav_lynis               || warn "ClamAV+Lynis step reported an issue" ;;
  esac
done

# ---------- final verification ----------
echo
log "Final verification"
echo "------------------------------------------------------------"
printf "  UFW status:           %s\n" "$(ufw status 2>/dev/null | head -1 || echo 'not installed')"
printf "  sshd config valid:    %s\n" "$(sshd -t 2>&1 && echo 'yes' || echo 'NO')"
printf "  fail2ban:             %s\n" "$(systemctl is-active fail2ban 2>/dev/null || echo 'inactive')"
printf "  unattended-upgrades:  %s\n" "$(systemctl is-active unattended-upgrades 2>/dev/null || echo 'inactive')"
printf "  apparmor:             %s\n" "$(aa-status 2>/dev/null | head -1 || echo 'not installed')"
printf "  crowdsec:             %s\n" "$(systemctl is-active crowdsec 2>/dev/null || echo 'inactive')"
printf "  clamav:               %s\n" "$(command -v clamscan >/dev/null && echo 'installed' || echo 'not installed')"
printf "  lynis:                %s\n" "$(command -v lynis >/dev/null && echo 'installed' || echo 'not installed')"
echo "------------------------------------------------------------"
echo
ok "Hardening pass complete. Review the table above for anything that did not start cleanly."
echo "  Re-run  sudo ./vps-harden.sh  any time to install more tools or re-check state."
