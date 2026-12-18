#!/usr/bin/env bash
#===============================================================================
# sec-audit.sh — Daily users & groups security audit
#-------------------------------------------------------------------------------
# WHAT THIS SCRIPT DOES (read this header before running):
#
#   For EVERY user account on the machine it records: username, UID, GID,
#   home directory, login shell, password status (locked / has password /
#   empty), group memberships, home-directory permissions, whether an SSH
#   authorized_keys file exists (and how many keys are in it), how many
#   processes currently run as that user, that user's crontab, and their
#   last login time. For EVERY group it records the GID and member list.
#   It then runs targeted anomaly checks (see below) and writes everything
#   to a timestamped report file readable only by root.
#
# SECTIONS AND THE COMMANDS THEY USE:
#   1. System snapshot      : hostname, uname -r, uptime
#   2. User inventory       : awk over /etc/passwd (uid/gid/home/shell)
#   3. Per-login-user cards : passwd -S <user>, id <user>, stat <home>,
#                             ls <home>/.ssh, crontab -l <user>,
#                             ps -u <user> --no-headers, lastlog -u <user>
#   4. Group inventory      : awk over /etc/group (gid + members)
#   5. Privileged groups    : getent group sudo/adm/wheel/docker/lxd/disk
#   6. sudo configuration  : ls -la /etc/sudoers.d, grep for NOPASSWD and
#                             "ALL" grants across /etc/sudoers + sudoers.d,
#                             flags any world-writable sudoers file
#   7. Anomaly checks       : UID-0 accounts other than root; empty passwords
#                             in /etc/shadow (field 2 empty); duplicate UIDs;
#                             duplicate usernames; missing home directories;
#                             group- or world-writable home directories
#   8. Processes per user    : ps -eo user --no-headers, counted per user
#   9. Scheduled work        : /etc/crontab, /etc/cron.d/*, per-user crontabs
#                             under /var/spool/cron/crontabs/
#  10. systemd state        : count of enabled units, failed units, and
#                             per-user unit files under ~/.config/systemd/user
#  11. Login history        : last -a -n 25, lastb -n 15 (failed logins,
#                             only if the binary exists and is readable)
#  12. /etc writability     : world-writable files under /etc (max 20 listed)
#
# LOGGING:
#   Primary log : $LOGDIR/audit-<timestamp>.log   (default /var/log/sec-monitor,
#                owned root:root, mode 0700 — readable only via sudo)
#   Mirror copy : $MIRROR_DIR/audit-<timestamp>.log (default ~/sec-monitor-logs,
#                owned by $MIRROR_OWNER, mode 0700)
#   NOTE (honest limitation): any process running as root can still read the
#   root-owned copy. Mode 0700 + root ownership is the strongest simple
#   guarantee available without encryption.
#
# CONFIG: /etc/sec-monitor.conf (optional; created by install-sec-monitor.sh)
#   LOGDIR, MIRROR_DIR, MIRROR_OWNER, RETENTION_DAYS may be overridden there.
#   For testing you can point the conf elsewhere: SEC_MONITOR_CONF=/path
#
# USAGE:  sudo sec-audit.sh          (run now)
#         sudo sec-audit.sh --quiet  (no terminal output, log only)
#
# Exit codes: 0 = audit completed (anomalies, if any, are IN the report),
#             2 = environment problem (not root, no writable log dir).
#===============================================================================

set -u
VERSION="1.0"

#--------------- load optional config -----------------------------------------
# /etc/sec-monitor.conf by default; override for testing via SEC_MONITOR_CONF=...
CONF="${SEC_MONITOR_CONF:-/etc/sec-monitor.conf}"
LOGDIR="/var/log/sec-monitor"
STATE_DIR="/var/lib/sec-monitor"
MIRROR_DIR=""
MIRROR_OWNER=""
RETENTION_DAYS="90"
[ -r "$CONF" ] && . "$CONF"

QUIET=0
[ "${1:-}" = "--quiet" ] && QUIET=1

TS="$(date +%Y%m%d-%H%M%S)"
OUT="$LOGDIR/audit-$TS.log"

#--------------- helpers -------------------------------------------------------
say()  { [ "$QUIET" -eq 1 ] || printf '%s\n' "$*"; }          # terminal only
both() { printf '%s\n' "$*" >>"$OUT"; say "$*"; }             # log + terminal
pb()   { local l; while IFS= read -r l; do printf '%s\n' "$l" >>"$OUT"; say "$l"; done; } # streamed -> log+terminal
banner() { both ""; both "=================================================================="; both "== $*"; both "=================================================================="; }
die() { printf '%s\n' "ERROR: $*" >&2; exit 2; }

# group-write bit set in an octal mode (e.g. 750, 2770)?
gw_write() { local m3="${1: -3}"; case "${m3:1:1}" in 2|3|6|7) return 0;; *) return 1;; esac; }
# world-write bit set?
ww_write() { local m3="${1: -3}"; case "${m3:2:1}" in 2|3|6|7) return 0;; *) return 1;; esac; }

#--------------- pre-flight ----------------------------------------------------
[ "$(id -u)" -eq 0 ] || die "must run as root (sudo $0)"
mkdir -p "$LOGDIR" 2>/dev/null || die "cannot create log dir $LOGDIR"
chown root:root "$LOGDIR" && chmod 700 "$LOGDIR"
: >"$OUT" || die "cannot write $OUT"
chmod 600 "$OUT"

both "SECURITY AUDIT — users, groups, permissions"
both "host: $(hostname)   kernel: $(uname -r)   started: $(date '+%Y-%m-%d %H:%M:%S %Z')"
both "auditor uid: $(id -u) (root)   script: sec-audit.sh v$VERSION"

#--------------- 1. system snapshot --------------------------------------------
banner "1. SYSTEM SNAPSHOT"
both "uptime: $(uptime -p 2>/dev/null || echo 'n/a')"

#--------------- 2. user inventory --------------------------------------------
banner "2. USER ACCOUNTS (/etc/passwd)"
both "UID 0 (superuser) accounts:"
awk -F: '$3==0 {printf "  - %s (uid 0, home %s, shell %s)\n",$1,$6,$7}' /etc/passwd | pb
both ""
both "Interactive login users (uid >= 1000):"
awk -F: '$3>=1000 {printf "  - %-16s uid=%-6s gid=%-6s home=%-24s shell=%s\n",$1,$3,$4,$6,$7}' /etc/passwd | pb
both ""
both "System / service accounts (uid < 1000), grouped by shell:"
awk -F: '$3<1000 {print $7}' /etc/passwd | sort | uniq -c | sort -rn | sed 's/^/  /' | pb
both "total accounts: $(wc -l < /etc/passwd)"

#--------------- 3. per-login-user detail cards --------------------------------
banner "3. PER-USER DETAIL (one card per interactive account)"
while IFS=: read -r u _ uid _ _ home shell; do
    [ "$uid" -lt 1000 ] && continue
    both ""
    both "---- user: $u (uid $uid, shell $shell, home $home) ----"
    # password status: L=locked, P=password set, NP=no password
    command -v passwd >/dev/null && \
        both "  password status : $(passwd -S "$u" 2>/dev/null || echo 'unknown')"
    both "  identity        : $(id "$u" 2>/dev/null || echo 'id failed')"
    if [ -d "$home" ]; then
        oct=$(stat -c '%a' "$home" 2>/dev/null)
        both "  home perms      : $(stat -c '%A' "$home") ($oct), owner $(stat -c '%U:%G' "$home")"
        if gw_write "$oct" || ww_write "$oct"; then
            both "  !! WARNING: home is group/world writable (mode $oct)"
        fi
    else
        both "  home perms      : !! home directory MISSING"
    fi
    if [ -f "$home/.ssh/authorized_keys" ]; then
        nkeys=$(grep -cE '(ssh|ecdsa|sk)-' "$home/.ssh/authorized_keys" 2>/dev/null || echo 0)
        both "  ssh keys        : authorized_keys EXISTS, ~$nkeys key(s), perms $(stat -c '%a' "$home/.ssh/authorized_keys")"
    else
        both "  ssh keys        : none"
    fi
    ct="none"
    [ -r "/var/spool/cron/crontabs/$u" ] && ct="has crontab ($(wc -l < "/var/spool/cron/crontabs/$u") lines)"
    both "  crontab         : $ct"
    if command -v ps >/dev/null; then
        both "  live processes  : $(ps -u "$u" --no-headers 2>/dev/null | wc -l)"
        ps -u "$u" --no-headers -o pid,comm 2>/dev/null | head -5 | sed 's/^/      /' | pb
    fi
    if command -v lastlog >/dev/null; then
        both "  last login      : $(lastlog -u "$u" 2>/dev/null | tail -1 | sed 's/  */ /g')"
    elif command -v last >/dev/null; then
        both "  last login      : $(last -n 1 -F "$u" 2>/dev/null | head -1 | sed 's/  */ /g' || echo 'n/a')"
    else
        both "  last login      : lastlog/last not installed"
    fi
done < /etc/passwd

#--------------- 4. groups ----------------------------------------------------
banner "4. GROUP INVENTORY (/etc/group)"
awk -F: '{printf "  %-16s gid=%-6s members=%s\n",$1,$3,$4}' /etc/group | sort -k2 | pb
both "total groups: $(wc -l < /etc/group)"

#--------------- 5. privileged group memberships ------------------------------
banner "5. PRIVILEGED GROUP MEMBERSHIPS (who can elevate)"
for g in sudo wheel adm disk lxd docker sudoers; do
    ent="$(getent group "$g" 2>/dev/null)" && [ -n "$ent" ] && both "  $ent"
done

#--------------- 6. sudo configuration ----------------------------------------
banner "6. SUDO CONFIGURATION"
[ -f /etc/sudoers ] && both "/etc/sudoers: present (perms $(stat -c '%a' /etc/sudoers))"
both "/etc/sudoers.d contents:"
ls -la /etc/sudoers.d 2>/dev/null | sed 's/^/  /' | pb
both ""
both "NOPASSWD grants anywhere in sudoers + sudoers.d (each line = passwordless sudo):"
( grep -rHn 'NOPASSWD' /etc/sudoers /etc/sudoers.d 2>/dev/null || echo "  none found" ) | sed 's/^/  /' | pb
both ""
both "Full 'ALL' command grants:"
( grep -rEn '^[^#].*ALL' /etc/sudoers /etc/sudoers.d 2>/dev/null || echo "  none found" ) | sed 's/^/  /' | pb
both ""
ww="$(find /etc/sudoers.d -xdev -type f -perm -0002 2>/dev/null)"
if [ -n "$ww" ]; then both "  !! CRITICAL: world-writable sudoers files: $ww"; else both "  OK: no world-writable files in /etc/sudoers.d"; fi

#--------------- 7. anomaly checks --------------------------------------------
banner "7. ANOMALY CHECKS"
both "a) accounts with uid 0 other than root:"
r0="$(awk -F: '$3==0 && $1!="root" {print "  !! " $1}' /etc/passwd)"
if [ -n "$r0" ]; then printf '%s\n' "$r0" | pb; else both "  OK: root only"; fi
both "b) accounts with EMPTY passwords (/etc/shadow field 2 empty):"
if [ -r /etc/shadow ]; then
    ep="$(awk -F: '$2=="" {print "  !! " $1}' /etc/shadow)"
    if [ -n "$ep" ]; then printf '%s\n' "$ep" | pb; else both "  OK: none"; fi
else
    both "  (shadow not readable)"
fi
both "c) duplicate UIDs:"
awk -F: '{c[$3]++; n[$3]=n[$3]" "$1} END{for (u in c) if (c[u]>1) print "  !! uid "u" shared by:"n[u]}' /etc/passwd | pb
both "d) duplicate usernames:"
awk -F: '{c[$1]++} END{for (n in c) if (c[n]>1) print "  !! "n" appears "c[n]" times"}' /etc/passwd | pb
both "e) login users whose home directory is missing:"
miss=0
while IFS=: read -r u _ uid _ _ home _; do
    if [ "$uid" -ge 1000 ] && [ ! -d "$home" ]; then both "  !! $u home $home missing"; miss=1; fi
done < /etc/passwd
[ "$miss" -eq 0 ] && both "  OK: all present"
both "f) login users whose home is group- or world-writable:"
warn=0
while IFS=: read -r u _ uid _ _ home _; do
    [ "$uid" -ge 1000 ] || continue
    [ -d "$home" ] || continue
    oct=$(stat -c '%a' "$home" 2>/dev/null)
    if gw_write "$oct" || ww_write "$oct"; then both "  !! $u home mode $oct (group/world writable)"; warn=1; fi
done < /etc/passwd
[ "$warn" -eq 0 ] && both "  OK: none"
both "(end anomaly checks)"

#--------------- 8. process summary per user -----------------------------------
banner "8. RUNNING PROCESSES BY USER (top 15 by count)"
command -v ps >/dev/null && \
    ps -eo user:32 --no-headers 2>/dev/null | sort | uniq -c | sort -rn | head -15 \
    | awk '{printf "  %-26s %s process(es)\n",$2,$1}' | pb

#--------------- 9. cron / scheduled work ---------------------------------------
banner "9. SCHEDULED WORK (cron)"
both "/etc/crontab:"
sed 's/^/  /' /etc/crontab 2>/dev/null | pb || both "  (not present)"
both ""
both "/etc/cron.d entries:"
for f in /etc/cron.d/*; do [ -f "$f" ] && both "  --- $f ($(stat -c '%U:%G %a' "$f")) ---" && sed 's/^/  /' "$f" | pb; done
both ""
both "per-user crontabs (/var/spool/cron/crontabs):"
found=0
for f in /var/spool/cron/crontabs/*; do
    [ -f "$f" ] || continue
    found=1
    both "  --- $f ($(stat -c '%U:%G %a' "$f")) ---"
    sed 's/^/  /' "$f" | pb
done
[ "$found" -eq 0 ] && both "  (no user crontabs)"

#--------------- 10. systemd ----------------------------------------------------
banner "10. SYSTEMD STATE"
if command -v systemctl >/dev/null 2>&1; then
    both "enabled unit files : $(systemctl list-unit-files --state=enabled --no-legend 2>/dev/null | wc -l)"
    fu="$(systemctl --failed --no-legend 2>/dev/null | head -10)"
    if [ -n "$fu" ]; then both "failed units:"; printf '%s\n' "$fu" | sed 's/^/  /' | pb; else both "  OK: no failed units"; fi
else
    both "systemctl not available"
fi
both "per-user unit files (~/.config/systemd/user):"
while IFS=: read -r u _ uid _ _ home _; do
    [ "$uid" -lt 1000 ] && continue
    if [ -d "$home/.config/systemd/user" ]; then
        both "  --- $u ---"
        find "$home/.config/systemd/user" \( -name '*.service' -o -name '*.timer' \) 2>/dev/null | sed 's/^/    /' | pb
    fi
done < /etc/passwd

#--------------- 11. login history ---------------------------------------------
banner "11. LOGIN HISTORY"
if command -v last >/dev/null 2>&1; then
    both "recent logins (last -a -n 25):"
    last -a -n 25 2>/dev/null | sed 's/^/  /' | pb || both "  (wtmp not readable)"
else
    both "last(1) not installed"
fi
if command -v lastb >/dev/null 2>&1; then
    both "failed login attempts (lastb -n 15):"
    lastb -n 15 2>/dev/null | sed 's/^/  /' | pb || true
else
    both "lastb not installed or not readable (failed-login audit skipped)"
fi

#--------------- 12. /etc writability -------------------------------------------
banner "12. WORLD-WRITABLE FILES UNDER /etc (first 20)"
find /etc -xdev -type f -perm -0002 2>/dev/null | head -20 | sed 's/^/  /' | pb
both "total world-writable files in /etc: $(find /etc -xdev -type f -perm -0002 2>/dev/null | wc -l)"

#--------------- finish: mirror, rotate, summary --------------------------------
both ""
both "=================================================================="
both "AUDIT COMPLETE — $(date '+%Y-%m-%d %H:%M:%S')"
both "Report written to: $OUT"

if [ -n "$MIRROR_DIR" ] && [ -d "$MIRROR_DIR" ]; then
    if cp "$OUT" "$MIRROR_DIR/audit-$TS.log" 2>/dev/null; then
        chmod 600 "$MIRROR_DIR/audit-$TS.log"
        [ -n "$MIRROR_OWNER" ] && chown "$MIRROR_OWNER" "$MIRROR_DIR/audit-$TS.log" 2>/dev/null
        say "mirror copy: $MIRROR_DIR/audit-$TS.log"
    fi
fi

if [ "$RETENTION_DAYS" -gt 0 ] 2>/dev/null; then
    find "$LOGDIR"  -maxdepth 1 -name 'audit-*.log' -type f -mtime "+$RETENTION_DAYS" -delete 2>/dev/null
    [ -n "$MIRROR_DIR" ] && [ -d "$MIRROR_DIR" ] && \
        find "$MIRROR_DIR" -maxdepth 1 -name 'audit-*.log' -type f -mtime "+$RETENTION_DAYS" -delete 2>/dev/null
fi

say "done."
exit 0
