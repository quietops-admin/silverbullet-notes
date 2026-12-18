#!/usr/bin/env bash
# =============================================================================
# forgejo-backup.sh  —  Daily Forgejo backup with retention
# -----------------------------------------------------------------------------
# Creates a full snapshot (repositories, SQLite database, config, LFS,
# avatars, attachments) using 'forgejo dump', keeps the last N days.
#
# Usage (as root or with sudo):
#   sudo ./forgejo-backup.sh               # run a backup now
#   sudo ./forgejo-backup.sh --test        # same as above, louder output
#   sudo ./forgejo-backup.sh --install-cron  # install the daily 03:30 cron
#   sudo ./forgejo-backup.sh --help
#
# Files:
#   Backups land in /var/backups/forgejo/forgejo-dump-<timestamp>.zip
#   Log: /var/log/forgejo-backup.log
#
# NOTE: the dump contains app.ini with its secrets — /var/backups/forgejo
# is mode 700 (git user only) and the log only records file names/sizes.
# =============================================================================

set -euo pipefail

CONF_FILE="$(dirname "${BASH_SOURCE[0]}")/forgejo-install.conf"
BACKUP_KEEP="14"
if [ -f "$CONF_FILE" ]; then
  # shellcheck disable=SC1090
  source "$CONF_FILE"
fi
BACKUP_KEEP="${BACKUP_KEEP:-14}"

BACKUP_DIR="/var/backups/forgejo"
LOG_FILE="/var/log/forgejo-backup.log"
Cron_FILE="/etc/cron.d/forgejo-backup"

c_red()    { printf "\033[31m%s\033[0m" "$1"; }
c_green()  { printf "\033[32m%s\033[0m" "$1"; }
c_yellow() { printf "\033[33m%s\033[0m" "$1"; }
c_bold()   { printf "\033[1m%s\033[0m" "$1"; }

logline() { echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$LOG_FILE"; }

# ---------- modes ----------
case "${1:-}" in
  --help|-h)
    echo "Usage: sudo ./forgejo-backup.sh [--test | --install-cron]"
    echo "  (no args)        run a backup now (quiet, for cron)"
    echo "  --test           run a backup now (verbose)"
    echo "  --install-cron   install the daily 03:30 cron entry"
    exit 0
    ;;
  --install-cron)
    [ "$(id -u)" -eq 0 ] || { echo "Run --install-cron as root (sudo)." >&2; exit 1; }
    SCRIPT_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
    cat > "$Cron_FILE" <<EOF
# Daily Forgejo backup — installed by forgejo-backup.sh
SHELL=/bin/sh
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
30 3 * * * root ${SCRIPT_PATH} --silent
EOF
    chmod 644 "$Cron_FILE"
    echo "$(c_bold 'OK') cron installed: $Cron_FILE (daily 03:30, retention ${BACKUP_KEEP} days)"
    exit 0
    ;;
  --test) VERBOSE=1 ;;
  ""|--silent) VERBOSE=0 ;;
  *) echo "Unknown option: $1 (try --help)" >&2; exit 1 ;;
esac

# ---------- run ----------
[ "$(id -u)" -eq 0 ] || { echo "Run as root or with sudo." >&2; exit 1; }
command -v forgejo >/dev/null || { echo "forgejo binary not found in PATH (/usr/local/bin/forgejo)." >&2; exit 1; }
systemctl is-active --quiet forgejo || echo "$(c_yellow '!!') forgejo is not running — dumping anyway." >&2

# Prepare the backup directory (git user writes, root reads)
install -d -o git -g git -m 700 "$BACKUP_DIR"
touch "$LOG_FILE" && chmod 640 "$LOG_FILE"

STAMP="$(date '+%Y-%m-%d_%H%M%S')"
OUT_FILE="${BACKUP_DIR}/forgejo-dump-${STAMP}.zip"

say() { [ "$VERBOSE" = "1" ] && echo "$1" || true; }

say "$(c_bold '==>') Creating Forgejo dump..."
DUMP_LOG="$(mktemp)"
# Redirect is performed by THIS shell, which is root (enforced above) —
# sudo only switches the command to the git user. Safe: SC2024
# shellcheck disable=SC2024
if sudo -u git /usr/local/bin/forgejo dump \
     --config /etc/forgejo/app.ini \
     --tempdir /tmp \
     --file "$OUT_FILE" > "$DUMP_LOG" 2>&1; then
  cat "$DUMP_LOG" >> "$LOG_FILE"
  rm -f "$DUMP_LOG"
else
  cat "$DUMP_LOG" >> "$LOG_FILE"
  rm -f "$DUMP_LOG"
  echo "$(c_red 'XX') forgejo dump FAILED — see $LOG_FILE" >&2
  logline "FAIL dump error"
  exit 1
fi

if [ -s "$OUT_FILE" ]; then
  SIZE="$(du -h "$OUT_FILE" | cut -f1)"
  logline "OK $OUT_FILE ($SIZE)"
  say "$(c_green 'OK') backup complete: $OUT_FILE ($SIZE)"
else
  echo "$(c_red 'XX') dump file is missing or empty" >&2
  logline "FAIL empty dump"
  exit 1
fi

# ---------- retention ----------
say "$(c_bold '==>') Pruning backups older than ${BACKUP_KEEP} days..."
DELETED="$(find "$BACKUP_DIR" -name 'forgejo-dump-*.zip' -type f -mtime "+${BACKUP_KEEP}" -print -delete | wc -l)"
[ "$DELETED" -gt 0 ] && logline "pruned ${DELETED} old backup(s)"
say "$(c_green 'OK') pruned ${DELETED} old backup(s), keeping the last ${BACKUP_KEEP} days"

# ---------- summary ----------
COUNT="$(find "$BACKUP_DIR" -name 'forgejo-dump-*.zip' -type f | wc -l)"
TOTAL="$(du -sh "$BACKUP_DIR" | cut -f1)"
say ""
say "$(c_bold 'Backups:') $COUNT file(s), $TOTAL total in $BACKUP_DIR"
if [ "$VERBOSE" = "1" ]; then
  ls -lh "$BACKUP_DIR" | tail -n +2 | awk '{printf "  %s  %s  %s %s %s\n", $6, $7, $8, $5, $9}'
fi
say ""
say "$(c_yellow '!!') Local backups protect against server failure, not against the server"
say "    itself being lost. Copy dumps offsite (rclone to cloud storage, or scp them"
say "    to your laptop) for real protection."
