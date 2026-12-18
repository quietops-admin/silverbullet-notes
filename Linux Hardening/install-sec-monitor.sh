#!/usr/bin/env bash
#===============================================================================
# install-sec-monitor.sh — one-time installer for the security monitor bundle
#-------------------------------------------------------------------------------
# WHAT THIS SCRIPT DOES:
#   1. Requires root; figures out the invoking admin user (SUDO_USER) whose
#      home will receive the mirrored (readable-by-you) copy of all logs.
#   2. Creates the root-only directories:
#        /var/log/sec-monitor   (mode 700, root:root)  — report + diff logs
#        /var/lib/sec-monitor   (mode 700, root:root)  — baselines + full-DBs
#   3. Writes /etc/sec-monitor.conf (LOGDIR, STATE_DIR, MIRROR_DIR,
#      MIRROR_OWNER, RETENTION_DAYS=90) that sec-audit.sh and sec-diff.sh read.
#   4. Installs sec-audit.sh and sec-diff.sh into /usr/local/sbin (755 root).
#   5. Creates the FIRST critical-set baseline (sec-diff.sh init).
#   6. Scheduling — default systemd timers:
#        sec-audit.timer        daily 06:30   -> runs sec-audit.sh --quiet
#        sec-diff.timer         daily 06:45   -> runs sec-diff.sh run
#        sec-diff-full.timer    weekly Sun 07:00 -> sec-diff.sh full
#      Units are written to /etc/systemd/system, enabled, and started.
#      ALSO writes /etc/cron.d/sec-monitor with the same three jobs, with the
#      lines COMMENTED OUT (a ready cron fallback — uncomment if you prefer
#      cron, or pass --scheduler=cron to install cron INSTEAD of systemd,
#      or --scheduler=both to run both at once; running both just duplicates
#      reports).
#   7. Runs one audit immediately so you can see the first report.
#
# USAGE:  sudo ./install-sec-monitor.sh [--scheduler=systemd|cron|both]
#         (systemd is the default; cron.d template is always provided)
#===============================================================================

set -u
HERE="$(cd "$(dirname "$0")" && pwd)"

SCHED="systemd"
if [ $# -gt 0 ]; then
    for a in "$@"; do
        case "$a" in
            --scheduler=systemd|--scheduler=cron|--scheduler=both) SCHED="${a#--scheduler=}";;
            *) echo "unknown option: $a" >&2; exit 2;;
        esac
    done
fi

die() { printf '%s\n' "ERROR: $*" >&2; exit 2; }
step() { printf '\n== %s\n' "$*"; }

#--------------- 1. root + admin user -----------------------------------------
[ "$(id -u)" -eq 0 ] || die "run with sudo: sudo $0"
ADMIN="${SUDO_USER:-}"
[ -z "$ADMIN" ] && ADMIN="root"
ADMIN_HOME="$(getent passwd "$ADMIN" | cut -d: -f6)"
[ -z "$ADMIN_HOME" ] && ADMIN_HOME="/root"
MIRROR="$ADMIN_HOME/sec-monitor-logs"
step "admin user for the log mirror: $ADMIN (home $ADMIN_HOME)"

#--------------- 2. directories -------------------------------------------------
step "creating root-only directories"
install -d -m 700 -o root -g root /var/log/sec-monitor
install -d -m 700 -o root -g root /var/lib/sec-monitor

#--------------- 3. config file -------------------------------------------------
step "writing /etc/sec-monitor.conf"
cat > /etc/sec-monitor.conf <<EOF
# sec-monitor configuration (read by sec-audit.sh and sec-diff.sh)
LOGDIR=/var/log/sec-monitor
STATE_DIR=/var/lib/sec-monitor
# mirror: a second copy of every report, owned by the admin user
MIRROR_DIR=$MIRROR
MIRROR_OWNER=$ADMIN
# delete report files older than this many days (0 = keep forever)
RETENTION_DAYS=90
EOF
chmod 644 /etc/sec-monitor.conf

#--------------- 4. mirror dir ---------------------------------------------------
step "creating the admin mirror $MIRROR (mode 700, owned by $ADMIN)"
install -d -m 700 "$MIRROR"
chown "$ADMIN" "$MIRROR"

#--------------- 5. install the two worker scripts ------------------------------
step "installing sec-audit.sh + sec-diff.sh to /usr/local/sbin"
[ -f "$HERE/sec-audit.sh" ] || die "sec-audit.sh not found next to this installer ($HERE)"
[ -f "$HERE/sec-diff.sh" ] || die "sec-diff.sh not found next to this installer ($HERE)"
install -m 755 -o root -g root "$HERE/sec-audit.sh" /usr/local/sbin/sec-audit.sh
install -m 755 -o root -g root "$HERE/sec-diff.sh"    /usr/local/sbin/sec-diff.sh

#--------------- 6. first baseline ----------------------------------------------
step "creating the first critical-set baseline"
/usr/local/sbin/sec-diff.sh init || die "baseline creation failed"

#--------------- 7. scheduling — systemd timers ----------------------------------
SYSTEMD_AVAILABLE=0
if command -v systemctl >/dev/null 2>&1 && systemctl list-units >/dev/null 2>&1; then
    SYSTEMD_AVAILABLE=1
fi

if [ "$SCHED" = "systemd" ] || [ "$SCHED" = "both" ]; then
    if [ "$SYSTEMD_AVAILABLE" -eq 1 ]; then
        step "installing systemd service + timer units"
        for unit in sec-audit sec-diff sec-diff-full; do
            case $unit in
                sec-audit)     DESC="Daily users/groups security audit";  EXEC="/usr/local/sbin/sec-audit.sh --quiet" ;;
                sec-diff)      DESC="Daily critical-set change detection"; EXEC="/usr/local/sbin/sec-diff.sh run" ;;
                sec-diff-full) DESC="Weekly full-filesystem change detection"; EXEC="/usr/local/sbin/sec-diff.sh full" ;;
            esac
            cat > "/etc/systemd/system/$unit.service" <<EOF
[Unit]
Description=sec-monitor: $DESC

[Service]
Type=oneshot
ExecStart=$EXEC
EOF
            case $unit in
                sec-audit|sec-diff)
                    cat > "/etc/systemd/system/$unit.timer" <<EOF
[Unit]
Description=Run $unit daily

[Timer]
OnCalendar=*-*-* 06:$([ $unit = sec-audit ] && echo 30 || echo 45):00
Persistent=true
RandomizedDelaySec=10m

[Install]
WantedBy=timers.target
EOF
                    ;;
                sec-diff-full)
                    cat > "/etc/systemd/system/$unit.timer" <<EOF
[Unit]
Description=Run $unit weekly

[Timer]
OnCalendar=Sun *-*-* 07:00:00
Persistent=true
RandomizedDelaySec=30m

[Install]
WantedBy=timers.target
EOF
                    ;;
            esac
        done
        systemctl daemon-reload
        systemctl enable --now sec-audit.timer sec-diff.timer sec-diff-full.timer
        step "timers enabled — verify with:"
        echo "    systemctl list-timers 'sec-*'"
    else
        echo "systemd not available here — falling back to cron scheduling."
        [ "$SCHED" = "systemd" ] && SCHED="cron"
    fi
fi

#--------------- 8. cron alternative (always written; active if chosen) -------
step "writing /etc/cron.d/sec-monitor"
if [ "$SCHED" = "cron" ] || [ "$SCHED" = "both" ]; then
    CRON_PREFIX=""
    ACTIVE_NOTE="ACTIVE (cron was chosen)"
else
    CRON_PREFIX="# "
    ACTIVE_NOTE="inactive template (systemd timers are the default)"
fi
cat > /etc/cron.d/sec-monitor <<EOF
# sec-monitor scheduling (cron alternative to the systemd timers).
# These lines are ${ACTIVE_NOTE}.
# To switch to cron: comment the systemd timers
#   sudo systemctl disable --now sec-audit.timer sec-diff.timer sec-diff-full.timer
# and remove the leading '# ' from the lines below.
${CRON_PREFIX}30 6 * * *  root  /usr/local/sbin/sec-audit.sh --quiet
${CRON_PREFIX}45 6 * * *  root  /usr/local/sbin/sec-diff.sh run
${CRON_PREFIX}0  7 * * 0  root  /usr/local/sbin/sec-diff.sh full
EOF
chmod 644 /etc/cron.d/sec-monitor
[ "$SCHED" = "cron" ] && echo "cron jobs ACTIVE in /etc/cron.d/sec-monitor"

#--------------- 9. first audit run --------------------------------------------
step "running the first audit now (this takes ~1-3 minutes)"
/usr/local/sbin/sec-audit.sh --quiet
firstlog=$(ls -1t /var/log/sec-monitor/audit-*.log 2>/dev/null | head -1)
step "DONE"
cat <<EOF

 Report locations (both mode 700):
   root copy : /var/log/sec-monitor/            (read with: sudo less $firstlog)
   your copy : $MIRROR/

 Daily routine from now on:
   sudo less $MIRROR/diff-*.log        # yesterday's change report (newest last)
   sudo less $MIRROR/audit-*.log       # full users/groups audit

 After YOU make an intended change (new user, new package, sudoers edit),
 refresh the baseline so diffs start clean again:
   sudo sec-diff.sh init
EOF
exit 0
