#!/usr/bin/env bash
#===============================================================================
# sec-diff.sh — Daily system change detection (diff vs baseline)
#-------------------------------------------------------------------------------
# WHAT THIS SCRIPT DOES:
#
#   It builds a "snapshot" of security-relevant system state, saves the first
#   one as a BASELINE, and on every later run diffs the current state against
#   that baseline. Anything that changed, appeared, or disappeared is written
#   to a timestamped report (log). It never blocks or reverts anything — it
#   only reports, so you can review each change and decide.
#
# MODES:
#   sec-diff.sh init        Create/refresh the DAILY baseline (critical set).
#                            Run this after any change YOU made on purpose,
#                            so future diffs start from a known-good state.
#   sec-diff.sh run          (default) Diff the critical set vs the baseline
#                            and log the result. Exit code 1 = changes found
#                            (so systemd/journald shows it as "failed" and
#                            you notice it).
#   sec-diff.sh full-init   Build the WEEKLY full-filesystem checksum
#                            database (large: every file on every local disk).
#   sec-diff.sh full        Weekly job: move the last full DB aside, build a
#                            new one, and diff old-vs-new (added / removed /
#                            content-changed files, with metadata). Then the
#                            new DB becomes the reference for next week.
#
# THE CRITICAL SET (what 'init' and 'run' cover — fast, < ~2 min):
#   - hashes of /etc/passwd, /etc/shadow, /etc/group, /etc/gshadow,
#     /etc/sudoers, /etc/subuid, /etc/subgid, /etc/fstab
#   - every file under /etc/sudoers.d/, /etc/cron.d/, /etc/systemd/system/
#     and /etc/apt/sources.list.d/ (recursive sha256)
#   - /etc/ssh/sshd_config + ssh host key PUBLIC halves + moduli
#   - every user's ~/.ssh/authorized_keys (root included): hash + key count
#   - /etc/crontab, /etc/apt/sources.list, /etc/fstab, /var/spool/cron/crontabs
#   - installed package list with versions (dpkg-query)
#   - enabled systemd unit list (systemctl list-unit-files --state=enabled)
#   - firewall state: ufw status verbose, or iptables-save if ufw absent
#   - SUID/SGID file inventory (find / -xdev -perm /6000) with hashes
#
# THE FULL SET (what 'full' covers — weekly, slow, big):
#   - every regular file on every local filesystem, with SHA-256, size,
#     owner:group and mode. Volatile dirs are skipped (/proc /sys /dev /run
#     /tmp /var/tmp /var/log /var/cache + the monitor's own dirs).
#
# LOGGING: same scheme as sec-audit.sh — $LOGDIR/diff-<ts>.log (root-owned,
# 0700) plus a mirror copy in $MIRROR_DIR. Baselines live in
# $STATE_DIR (/var/lib/sec-monitor, root-only).
#
# CONFIG: /etc/sec-monitor.conf (optional), same variables as sec-audit.sh.
#
# USAGE: sudo sec-diff.sh [init|run|full-init|full]
# Exit: 0 clean / 1 changes found / 2 environment error.
#===============================================================================

set -u
VERSION="1.0"

CONF="${SEC_MONITOR_CONF:-/etc/sec-monitor.conf}"
LOGDIR="/var/log/sec-monitor"
STATE_DIR="/var/lib/sec-monitor"
MIRROR_DIR=""
MIRROR_OWNER=""
RETENTION_DAYS="90"
[ -r "$CONF" ] && . "$CONF"

MODE="${1:-run}"
case "$MODE" in
    init|run|full-init|full) ;;
    *) echo "usage: $0 [init|run|full-init|full]" >&2; exit 2;;
esac

TS="$(date +%Y%m%d-%H%M%S)"
BLD="$STATE_DIR/baseline-critical"
FULLCUR="$STATE_DIR/fullfs-current.sha"
FULLPREV="$STATE_DIR/fullfs-previous.sha"
FULLNEW="$STATE_DIR/fullfs-new.sha"
METACUR="$STATE_DIR/fullfs-current.meta"
METAPREV="$STATE_DIR/fullfs-previous.meta"
METANEW="$STATE_DIR/fullfs-new.meta"

die() { printf '%s\n' "ERROR: $*" >&2; exit 2; }
say()  { printf '%s\n' "$*"; }
both() { printf '%s\n' "$*" >>"$OUT"; }

[ "$(id -u)" -eq 0 ] || die "must run as root (sudo $0)"
mkdir -p "$LOGDIR" "$STATE_DIR" 2>/dev/null || die "cannot create dirs"
chown root:root "$LOGDIR" "$STATE_DIR"
chmod 700 "$LOGDIR" "$STATE_DIR"
OUT="$LOGDIR/diff-$TS-$MODE.log"
: >"$OUT" || die "cannot write $OUT"
chmod 600 "$OUT"

both "CHANGE DETECTION — mode: $MODE — $(date '+%Y-%m-%d %H:%M:%S')"
both "host: $(hostname)  script: sec-diff.sh v$VERSION"

#///////////////////////////////////////////////////////////////////////////////
# build_critical <outfile> — enumerates the critical set, sorted for diffing
#///////////////////////////////////////////////////////////////////////////////
build_critical() {
    local o="$1"
    : >"$o"
    local f
    # -- single config files: hash + label -------------------------------
    for f in /etc/passwd /etc/shadow /etc/group /etc/gshadow /etc/sudoers \
             /etc/subuid /etc/subgid /etc/fstab /etc/crontab \
             /etc/apt/sources.list /etc/ssh/sshd_config /etc/ssh/moduli; do
        [ -f "$f" ] && printf 'FILE %s %s\n' "$(sha256sum "$f" | cut -d' ' -f1)" "$f" >>"$o"
    done
    # -- ssh host public keys (never hash private keys into a log) -------
    for f in /etc/ssh/ssh_host_*_key.pub; do
        [ -f "$f" ] && printf 'SSHHOSTKEY %s %s\n' "$(sha256sum "$f" | cut -d' ' -f1)" "$f" >>"$o"
    done
    # -- recursive directories -------------------------------------------
    for d in /etc/sudoers.d /etc/cron.d /etc/systemd/system /etc/apt/sources.list.d /etc/apt/trusted.gpg.d /var/spool/cron/crontabs; do
        [ -d "$d" ] && find "$d" -type f -print0 2>/dev/null | sort -z \
            | xargs -0 -r sha256sum 2>/dev/null \
            | awk -v d="$d" '{printf "TREE %s %s\n",$1,$2}' >>"$o"
    done
    # -- authorized_keys of every real user (incl. root) ------------------
    local u home
    while IFS=: read -r u _ uid _ _ home _; do
        [ "$uid" -lt 1000 ] && [ "$u" != "root" ] && continue
        [ -f "$home/.ssh/authorized_keys" ] || continue
        printf 'AUTHKEY %s %s keys=%d\n' \
            "$(sha256sum "$home/.ssh/authorized_keys" | cut -d' ' -f1)" \
            "$home/.ssh/authorized_keys" \
            "$(grep -cE '(ssh|ecdsa|sk)-' "$home/.ssh/authorized_keys" 2>/dev/null || echo 0)" >>"$o"
    done < /etc/passwd
    # -- package inventory -------------------------------------------------
    command -v dpkg-query >/dev/null && dpkg-query -W -f='PKG ${Package} ${Version}\n' 2>/dev/null >>"$o"
    # -- enabled units ------------------------------------------------------
    command -v systemctl >/dev/null && systemctl list-unit-files --state=enabled --no-legend 2>/dev/null \
        | awk '{printf "UNIT %s %s\n",$1,$2}' >>"$o"
    # -- firewall ------------------------------------------------------------
    if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q 'Status'; then
        ufw status verbose 2>/dev/null | sed 's/^/FW /' >>"$o"
    elif command -v iptables-save >/dev/null; then
        iptables-save 2>/dev/null | grep -v '^#' | sort | sed 's/^/FW /' >>"$o"
    fi
    # -- SUID/SGID inventory (slow part of the critical set) ----------------
    find / -xdev -type f -perm /6000 2>/dev/null | sort \
        | while read -r f; do
            printf 'SUID %s %s %s\n' "$(sha256sum "$f" 2>/dev/null | cut -d' ' -f1)" "$(stat -c '%U:%G %a' "$f" 2>/dev/null)" "$f"
        done >>"$o"
    sort -o "$o" "$o"
}

#///////////////////////////////////////////////////////////////////////////////
# mode: init — build the daily baseline
#///////////////////////////////////////////////////////////////////////////////
if [ "$MODE" = "init" ]; then
    say "building critical-set baseline -> $BLD ..."
    build_critical "$BLD.new"
    mv -f "$BLD.new" "$BLD"
    chmod 600 "$BLD"
    both "BASELINE CREATED: $BLD ($(wc -l <"$BLD") entries) at $(date '+%F %T')"
    say "baseline entries: $(wc -l <"$BLD")"
    say "next: run 'sec-diff.sh run' daily (timer does this for you)."
fi

#///////////////////////////////////////////////////////////////////////////////
# mode: run — diff critical set vs baseline
#///////////////////////////////////////////////////////////////////////////////
if [ "$MODE" = "run" ]; then
    if [ ! -f "$BLD" ]; then
        both "no baseline found — creating it now."
        build_critical "$BLD"; chmod 600 "$BLD"
        both "BASELINE CREATED (first run): $(wc -l <"$BLD") entries. Tomorrow's run will diff against it."
        say "first run: baseline created; run again tomorrow to start diffing."
    else
        CUR="$STATE_DIR/critical-current"
        build_critical "$CUR"
        both "comparing current state vs baseline ..."
        if diff -u "$BLD" "$CUR" >"$STATE_DIR/last-diff.txt"; then
            both "RESULT: NO CHANGES in the critical set."
            say "clean: no changes."
        else
            both "RESULT: CHANGES DETECTED (see below). Review each one:"
            sed 's/^/  /' "$STATE_DIR/last-diff.txt" >>"$OUT"
            say "CHANGES FOUND — see $OUT"
        fi
        rm -f "$CUR"
    fi
fi

#///////////////////////////////////////////////////////////////////////////////
# full filesystem helpers
#///////////////////////////////////////////////////////////////////////////////
local_fstypes='^(ext2|ext3|ext4|btrfs|xfs|zfs|f2fs|jfs|reiserfs|overlay)$'
list_local_mounts() {
    findmnt -rn -o TARGET,FSTYPE 2>/dev/null | awk -v t="$local_fstypes" '$2 ~ t {print $1}' | sort -u
}
build_fullfs() { # $1 = sha file, $2 = meta file
    local shaout="$1" metaout="$2"
    : >"$shaout"; : >"$metaout"
    local m
    while read -r m; do
        find "$m" -xdev \( -path /proc -o -path /sys -o -path /dev -o -path /run \
              -o -path /tmp -o -path /var/tmp -o -path /var/log -o -path /var/cache \
              -o -path "$STATE_DIR" -o -path "$LOGDIR" \) -prune -o \
              -type f -print0 2>/dev/null | sort -z | xargs -0 -r sha256sum >>"$shaout" 2>/dev/null
        find "$m" -xdev \( -path /proc -o -path /sys -o -path /dev -o -path /run \
              -o -path /tmp -o -path /var/tmp -o -path /var/log -o -path /var/cache \
              -o -path "$STATE_DIR" -o -path "$LOGDIR" \) -prune -o \
              -type f -printf '%p|%s|%u|%g|%m\n' 2>/dev/null >>"$metaout"
    done < <(list_local_mounts)
    sort -o "$shaout" "$shaout" 2>/dev/null
    sort -o "$metaout" "$metaout" 2>/dev/null
}

#///////////////////////////////////////////////////////////////////////////////
# mode: full-init — first full-filesystem database
#///////////////////////////////////////////////////////////////////////////////
if [ "$MODE" = "full-init" ]; then
    say "building full-filesystem checksum DB (this can take a while) ..."
    build_fullfs "$FULLCUR" "$METACUR"
    chmod 600 "$FULLCUR" "$METACUR"
    both "FULL-FS BASELINE CREATED: $(wc -l <"$FULLCUR") files at $(date '+%F %T')"
    say "full DB entries: $(wc -l <"$FULLCUR")"
fi

#///////////////////////////////////////////////////////////////////////////////
# mode: full — weekly rebuild + diff
#///////////////////////////////////////////////////////////////////////////////
if [ "$MODE" = "full" ]; then
    if [ ! -s "$FULLCUR" ]; then
        both "no full-DB found — creating it now (first weekly run)."
        build_fullfs "$FULLCUR" "$METACUR"; chmod 600 "$FULLCUR" "$METACUR"
        both "FULL-FS BASELINE CREATED: $(wc -l <"$FULLCUR") files."
        say "first full baseline created; next week's 'full' run will diff."
    else
        say "building new full-filesystem snapshot ..."
        build_fullfs "$FULLNEW" "$METANEW"
        both "comparing full-filesystem snapshots ..."
        # content changes / added / removed files
        both "--- files ADDED (new sha entries not in previous DB): ---"
        comm -13 <(awk '{print $1" "$2}' "$FULLCUR" | sort -u) \
                 <(awk '{print $1" "$2}' "$FULLNEW" | sort -u) | head -400 | sed 's/^/  /' >>"$OUT"
        both "--- files REMOVED ---"
        comm -23 <(awk '{print $1" "$2}' "$FULLCUR" | sort -u) \
                 <(awk '{print $1" "$2}' "$FULLNEW" | sort -u) | head -400 | sed 's/^/  /' >>"$OUT"
        both "--- files CHANGED (same path, different hash) ---"
        join <(awk '{print $2" "$1}' "$FULLCUR"  | sort -k1,1) \
             <(awk '{print $2" "$1}' "$FULLNEW" | sort -k1,1) \
            | awk '$2 != $3 {print "  "$1"  old="$2"  new="$3}' | head -400 >>"$OUT"
        # metadata changes (owner/mode/size) with same hash
        both "--- permissions/owner CHANGED (content may be identical) ---"
        join <(awk -F'|' '{print $1" "$2" "$3":"$4" "$5}' "$METACUR"  | sort -k1,1) \
             <(awk -F'|' '{print $1" "$2" "$3":"$4" "$5}' "$METANEW" | sort -k1,1) \
            | awk '$2!=$5 || $3!=$6 || $4!=$7 {print "  "$1"  was="$2" "$3" "$4"  now="$5" "$6" "$7}' | head -400 >>"$OUT"
        # rotate: new becomes reference
        mv -f "$FULLCUR" "$FULLPREV"; mv -f "$METACUR" "$METAPREV"
        mv -f "$FULLNEW" "$FULLCUR";   mv -f "$METANEW" "$METACUR"
        chmod 600 "$FULLPREV" "$METAPREV" "$FULLCUR" "$METACUR"
        both "full-DB rotated: new snapshot is now the reference."
    fi
fi

#///////////////////////////////////////////////////////////////////////////////
# wrap up: header summary, mirror copy, retention
#///////////////////////////////////////////////////////////////////////////////
CHANGED=0
grep -qE 'CHANGES DETECTED|files (ADDED|REMOVED|CHANGED)|permissions/owner CHANGED' "$OUT" && CHANGED=1
both ""
both "=================================================================="
both "diff run complete — $(date '+%Y-%m-%d %H:%M:%S') — result: $([ "$CHANGED" -eq 1 ] && echo CHANGES || echo CLEAN)"

if [ -n "$MIRROR_DIR" ] && [ -d "$MIRROR_DIR" ]; then
    if cp "$OUT" "$MIRROR_DIR/$(basename "$OUT")" 2>/dev/null; then
        chmod 600 "$MIRROR_DIR/$(basename "$OUT")"
        [ -n "$MIRROR_OWNER" ] && chown "$MIRROR_OWNER" "$MIRROR_DIR/$(basename "$OUT")" 2>/dev/null
    fi
fi
if [ "$RETENTION_DAYS" -gt 0 ] 2>/dev/null; then
    find "$LOGDIR" -maxdepth 1 -name 'diff-*.log' -type f -mtime "+$RETENTION_DAYS" -delete 2>/dev/null
fi

exit "$CHANGED"
