#!/usr/bin/env bash
# =============================================================================
# vps-setup.sh  —  First-run VPS setup, driven by vps-setup.conf
# -----------------------------------------------------------------------------
# What it does, in order:
#   1. Reads vps-setup.conf (same folder as this script)
#   2. Generates an ed25519 SSH key on your LOCAL machine (skips if it exists)
#   3. Copies the public key to the VPS using the root password (one-time)
#   4. SSHes into the VPS as root and runs the first-login setup:
#        - apt update && apt full-upgrade
#        - sets hostname and timezone
#        - creates a non-root sudo user
#        - installs your SSH key for that user
#   5. Verifies that key-based login as the new user works on SSH_PORT
#   6. Prints the exact ssh command to use from now on
#
# Nothing destructive — the script only ADDS. Re-running is safe.
# Designed for Ubuntu 22.04/24.04 and Debian 12.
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

# ---------- 1. read config ----------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF_FILE="${SCRIPT_DIR}/vps-setup.conf"

[ -f "$CONF_FILE" ] || die "Config file not found: $CONF_FILE"
# shellcheck disable=SC1090
source "$CONF_FILE"

# ---------- 2. validate config ----------
[ -n "${VPS_IP:-}" ]        || die "VPS_IP is required in $CONF_FILE"
[ -n "${VPS_USER:-}" ]      || die "VPS_USER is required in $CONF_FILE"
[ -n "${NEW_USERNAME:-}" ]  || die "NEW_USERNAME is required in $CONF_FILE"
[ -n "${KEY_NAME:-}" ]      || die "KEY_NAME is required in $CONF_FILE"

SSH_PORT="${SSH_PORT:-22}"
NEW_SSH_PORT="${NEW_SSH_PORT:-2222}"
HOSTNAME="${HOSTNAME:-vps-$(date +%s)}"
TIMEZONE="${TIMEZONE:-UTC}"
KEY_COMMENT="${KEY_COMMENT:-vps-key}"
SSH_DIR="${SSH_DIR:-$HOME/.ssh}"
AUTO_CONFIRM="${AUTO_CONFIRM:-no}"

PRIV_KEY="${SSH_DIR}/${KEY_NAME}"
PUB_KEY="${PRIV_KEY}.pub"

# ---------- 3. confirm before starting ----------
echo
echo "============================================================"
echo "  vps-setup.sh — first-run VPS setup"
echo "============================================================"
echo "  VPS_IP        : $VPS_IP"
echo "  VPS_USER      : $VPS_USER (initial login)"
echo "  NEW_USERNAME  : $NEW_USERNAME (will be created on the VPS)"
echo "  KEY_NAME      : $KEY_NAME  ->  $PRIV_KEY"
echo "  SSH_PORT      : $SSH_PORT  (current)"
echo "  NEW_SSH_PORT  : $NEW_SSH_PORT  (set later by vps-harden.sh)"
echo "  HOSTNAME      : $HOSTNAME"
echo "  TIMEZONE      : $TIMEZONE"
echo "============================================================"

if [ "$AUTO_CONFIRM" != "yes" ]; then
  read -r -p "$(printf '%s Continue? [y/N] ' "$(c_bold '')")" ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ] || die "Aborted by user."
fi

# ---------- 4. check local tools ----------
command -v ssh-keygen >/dev/null  || die "ssh-keygen not found. Install openssh-client."
command -v ssh-copy-id >/dev/null || die "ssh-copy-id not found. Install openssh-client."
command -v ssh >/dev/null         || die "ssh not found. Install openssh-client."
# ssh-copy-id reads the password interactively — no sshpass needed.

mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"

# ---------- 5. generate key (skip if exists) ----------
log "Step 1/5 — SSH key"
if [ -f "$PRIV_KEY" ]; then
  ok "Key already exists: $PRIV_KEY  (skipping generation)"
else
  log "Generating ed25519 key: $PRIV_KEY"
  ssh-keygen -t ed25519 -C "$KEY_COMMENT" -f "$PRIV_KEY" -N ""
  ok "Key created"
fi
[ -f "$PUB_KEY" ] || die "Public key file missing: $PUB_KEY"
chmod 600 "$PRIV_KEY"
chmod 644 "$PUB_KEY"
ok "Public key: $PUB_KEY"

# ---------- 6. copy public key to the VPS (uses root password one time) ----------
log "Step 2/5 — Copy public key to $VPS_USER@$VPS_IP"
echo "  You will be prompted for the $VPS_USER password (this is the only time)."
if ssh-copy-id -p "$SSH_PORT" -i "$PUB_KEY" "${VPS_USER}@${VPS_IP}"; then
  ok "Public key copied to VPS"
else
  die "ssh-copy-id failed. Check the IP, port, and password, then re-run."
fi

# ---------- 7. run first-login setup on the VPS over SSH ----------
log "Step 3/5 — First-login setup on the VPS"
# We pipe a here-doc to bash on the remote server. The script is idempotent.
# shellcheck disable=SC2087
ssh -p "$SSH_PORT" -o StrictHostKeyChecking=accept-new "${VPS_USER}@${VPS_IP}" 'bash -s' <<REMOTE_SETUP
set -euo pipefail

echo "  [remote] apt update && full-upgrade"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get full-upgrade -y

echo "  [remote] set hostname and timezone"
hostnamectl set-hostname "${HOSTNAME}"
timedatectl set-timezone "${TIMEZONE}"

echo "  [remote] create sudo user '${NEW_USERNAME}'"
if id -u "${NEW_USERNAME}" >/dev/null 2>&1; then
  echo "  [remote] user '${NEW_USERNAME}' already exists — skipping creation"
else
  # Non-interactive adduser with a random password; the user will use SSH keys,
  # but a password is required for sudo. We set a random one and print it.
  adduser --quiet --disabled-gecos --add_extra_groups sudo "${NEW_USERNAME}"
  RAND_PW="\$(openssl rand -base64 18 2>/dev/null || head -c 18 /dev/urandom | base64)"
  echo "\${NEW_USERNAME}:\${RAND_PW}" | chpasswd
  echo "  [remote] sudo password for ${NEW_USERNAME}: \${RAND_PW}"
  echo "  [remote] >>> WRITE THIS DOWN. You will need it for sudo commands. <<<"
fi

echo "  [remote] install SSH key for '${NEW_USERNAME}'"
HOME_DIR="\$(getent passwd "${NEW_USERNAME}" | cut -d: -f6)"
mkdir -p "\${HOME_DIR}/.ssh"
# Pull the public key from the root user's authorized_keys (we just copied it there)
grep -E 'ssh-ed25519|ssh-rsa' /root/.ssh/authorized_keys 2>/dev/null | head -1 > "\${HOME_DIR}/.ssh/authorized_keys"
chown -R "${NEW_USERNAME}:${NEW_USERNAME}" "\${HOME_DIR}/.ssh"
chmod 700 "\${HOME_DIR}/.ssh"
chmod 600 "\${HOME_DIR}/.ssh/authorized_keys"

echo "  [remote] first-login setup complete"
REMOTE_SETUP

ok "First-login setup complete on $VPS_IP"

# ---------- 8. verify key login works as the new user ----------
log "Step 4/5 — Verify key login as ${NEW_USERNAME}@${VPS_IP} (port ${SSH_PORT})"
if ssh -p "$SSH_PORT" -o BatchMode=yes -o ConnectTimeout=10 \
     -i "$PRIV_KEY" "${NEW_USERNAME}@${VPS_IP}" 'sudo -n whoami 2>/dev/null || whoami' >/dev/null 2>&1; then
  ok "Key-based login as ${NEW_USERNAME} works"
else
  warn "Key login test did not return cleanly — try the manual command below to confirm."
fi

# ---------- 9. final instructions ----------
log "Step 5/5 — Done"
echo
echo "============================================================"
echo "  Next steps"
echo "============================================================"
echo "  1. Test the new login from a fresh terminal:"
echo "       ssh -p ${SSH_PORT} -i ${PRIV_KEY} ${NEW_USERNAME}@${VPS_IP}"
echo
echo "  2. (Optional) Add this to ~/.ssh/config on your laptop:"
echo "       Host ${HOSTNAME}"
echo "         HostName ${VPS_IP}"
echo "         User ${NEW_USERNAME}"
echo "         Port ${SSH_PORT}"
echo "         IdentityFile ${PRIV_KEY}"
echo
echo "  3. Copy vps-harden.sh to the VPS and run it to install security tools:"
echo "       scp -P ${SSH_PORT} vps-harden.sh ${NEW_USERNAME}@${VPS_IP}:~/"
echo "       ssh -p ${SSH_PORT} ${NEW_USERNAME}@${VPS_IP}"
echo "       chmod +x vps-harden.sh && sudo ./vps-harden.sh"
echo
echo "  4. After hardening moves SSH to port ${NEW_SSH_PORT}, use:"
echo "       ssh -p ${NEW_SSH_PORT} -i ${PRIV_KEY} ${NEW_USERNAME}@${VPS_IP}"
echo "============================================================"
echo
ok "Setup complete."
