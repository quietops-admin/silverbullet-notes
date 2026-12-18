#!/usr/bin/env bash
# =============================================================================
# forgejo-update.sh  —  Safely upgrade Forgejo to the latest release
# -----------------------------------------------------------------------------
#   sudo ./forgejo-update.sh             # check + upgrade if a new version
#   sudo ./forgejo-update.sh --check     # only report, change nothing
#
# What it does:
#   1. Reads the installed version and the latest release from Codeberg
#   2. Warns if you would jump more than one MAJOR version (Forgejo
#      sometimes requires stepping through majors one at a time)
#   3. Downloads the new binary and verifies its SHA256
#   4. Backs up the current binary, swaps in the new one, restarts
#   5. Health-checks the service; rolls back automatically on failure
#
# BEFORE a major upgrade: take a fresh backup first!
#   sudo ./forgejo-backup.sh --test
# Read the release notes: https://codeberg.org/forgejo/forgejo/releases
# =============================================================================

set -euo pipefail

c_red()    { printf "\033[31m%s\033[0m" "$1"; }
c_green()  { printf "\033[32m%s\033[0m" "$1"; }
c_yellow() { printf "\033[33m%s\033[0m" "$1"; }
c_blue()   { printf "\033[34m%s\033[0m" "$1"; }
c_bold()   { printf "\033[1m%s\033[0m" "$1"; }
log()      { printf "\n%s %s\n" "$(c_blue '==>')" "$(c_bold "$1")"; }
ok()       { printf "  %s %s\n" "$(c_green 'OK')" "$1"; }
warn()     { printf "  %s %s\n" "$(c_yellow '!!')" "$1"; }
die()      { printf "\n%s %s\n" "$(c_red 'XX')" "$1" >&2; exit 1; }

CHECK_ONLY=0
[ "${1:-}" = "--check" ] && CHECK_ONLY=1

# ---------- preflight ----------
[ "$(id -u)" -eq 0 ] || die "Run as root or with sudo:  sudo ./forgejo-update.sh"
[ -x /usr/local/bin/forgejo ] || die "/usr/local/bin/forgejo not found — is Forgejo installed?"

# ---------- versions ----------
log "Checking versions"
INSTALLED="$(/usr/local/bin/forgejo --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)"
[ -n "$INSTALLED" ] || die "Could not parse the installed version."

RELEASE_JSON="$(curl -fsSL --max-time 30 https://codeberg.org/api/v1/repos/forgejo/forgejo/releases/latest)" \
  || die "Could not reach the Codeberg release API."
TAG="$(printf '%s' "$RELEASE_JSON" | grep -oP '"tag_name"\s*:\s*"\K[^"]+')"
LATEST="${TAG#v}"
[ -n "$LATEST" ] || die "Could not parse the latest release tag."

INST_MAJOR="${INSTALLED%%.*}"
LATEST_MAJOR="${LATEST%%.*}"

echo "  Installed : $INSTALLED"
echo "  Latest    : $LATEST"

if [ "$INSTALLED" = "$LATEST" ]; then
  ok "Already up to date — nothing to do."
  exit 0
fi

MAJOR_JUMP=$(( LATEST_MAJOR - INST_MAJOR ))
if [ "$MAJOR_JUMP" -gt 1 ]; then
  warn "You would jump $MAJOR_JUMP major versions ($INSTALLED -> $LATEST)."
  warn "Forgejo major upgrades sometimes require stepping through majors."
  warn "Read: https://forgejo.org/docs/latest/admin/upgrade/ and the release notes."
  read -r -p "Continue anyway? [y/N] " ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ] || die "Aborted (good call — upgrade step by step)."
fi

if [ "$CHECK_ONLY" = "1" ]; then
  echo
  ok "Update available: $INSTALLED -> $LATEST. Re-run without --check to apply."
  exit 0
fi

# ---------- fresh backup before touching anything ----------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -x "${SCRIPT_DIR}/forgejo-backup.sh" ]; then
  log "Taking a fresh backup first"
  "${SCRIPT_DIR}/forgejo-backup.sh" --test || warn "Backup failed — continue anyway? (recommended: NO)"
  read -r -p "Continue with the upgrade? [y/N] " ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ] || die "Aborted by user."
fi

# ---------- download ----------
log "Downloading Forgejo $LATEST"
ARCH="$(uname -m)"
case "$ARCH" in
  x86_64)  ARCH="amd64" ;;
  aarch64) ARCH="arm64" ;;
  *) die "Unsupported architecture: $ARCH."
esac

DL_DIR="$(mktemp -d)"
BIN_NAME="forgejo-${LATEST}-linux-${ARCH}"
BIN_URL="https://codeberg.org/forgejo/forgejo/releases/download/${TAG}/${BIN_NAME}"

curl -fsSL --max-time 300 -o "${DL_DIR}/${BIN_NAME}" "$BIN_URL" \
  || die "Failed to download ${BIN_URL}"
curl -fsSL --max-time 60 -o "${DL_DIR}/${BIN_NAME}.sha256" "${BIN_URL}.sha256" \
  || die "Failed to download the SHA256 checksum file."

log "Verifying SHA256 checksum"
(cd "$DL_DIR" && sha256sum -c "${BIN_NAME}.sha256") \
  || die "Checksum verification FAILED — aborting (download corrupt)."

# ---------- swap and restart ----------
log "Swapping the binary and restarting"
BAK="/usr/local/bin/forgejo.bak-${INSTALLED}"
systemctl stop forgejo
cp /usr/local/bin/forgejo "$BAK"
install -m 755 "${DL_DIR}/${BIN_NAME}" /usr/local/bin/forgejo
rm -rf "$DL_DIR"

# Run migrations explicitly (also runs automatically at web start)
sudo -u git /usr/local/bin/forgejo migrate --config /etc/forgejo/app.ini || true
systemctl start forgejo
sleep 5

# ---------- health check + rollback ----------
log "Health check"
if systemctl is-active --quiet forgejo && \
   curl -fsS --max-time 15 http://127.0.0.1:3000/api/health >/dev/null 2>&1; then
  ok "Forgejo $LATEST is running and healthy"
  echo "  Previous binary kept at: $BAK"
  echo "  Remove it after a few good days:  rm ${BAK}"
else
  c_yellow "\n  !! New version failed the health check — ROLLING BACK to $INSTALLED\n" >&2 || true
  systemctl stop forgejo || true
  cp "$BAK" /usr/local/bin/forgejo
  systemctl start forgejo || true
  die "Rolled back to $INSTALLED. Check the logs for why $LATEST failed:
   journalctl -u forgejo -n 100"
fi

echo
ok "Upgrade complete: $INSTALLED -> $LATEST"
echo "  Verify the web UI at your domain, then check the logs for warnings:"
echo "    journalctl -u forgejo -n 50"
