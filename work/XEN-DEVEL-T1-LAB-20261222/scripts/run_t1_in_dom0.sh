#!/bin/bash
set -u

MODE="${1:-cli-plain}"
RUN_LABEL="${2:-run}"
CHECK_IDLE="${3:-0}"

echo "============================================================"
echo "T1 VERIFICATION: $RUN_LABEL (mode=$MODE)"
echo "utc=$(date -u +%FT%TZ)"
echo "dom0_hostname=$(hostname)"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_uname=$(uname -a)"
echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo unavailable)"
echo "============================================================"

echo "--- [0] Baseline xenstored state ---"
PID_BEFORE=$(pgrep -x xenstored || true)
echo "PID_BEFORE=$PID_BEFORE"
ps -fp "$PID_BEFORE" 2>/dev/null || true
ls -la /var/run/xenstored/socket /var/run/xen/xenstored.pid 2>&1 || true
echo "pidfile=$(cat /var/run/xen/xenstored.pid 2>&1 || true)"
systemctl status xenstored --no-pager 2>&1 || true

echo ""
echo "--- [1] Normal-use control (valid perms n0 r1 + xenstore-ls) ---"
xenstore-write /t1-ctrl "control-ok"
echo "xenstore-write /t1-ctrl rc=$?"
xenstore-chmod /t1-ctrl n0 r1
echo "xenstore-chmod /t1-ctrl n0 r1 rc=$?"
xenstore-ls -p / | grep -E 't1-ctrl|tool =' || true
echo "xenstore-read /t1-ctrl -> $(xenstore-read /t1-ctrl)"
xenstore-rm /t1-ctrl
echo "xenstore-rm /t1-ctrl rc=$?"
PID_AFTER_CTRL=$(pgrep -x xenstored || true)
echo "PID_AFTER_CTRL=$PID_AFTER_CTRL (unchanged: $([ "$PID_BEFORE" = "$PID_AFTER_CTRL" ] && echo YES || echo NO))"

if [ "$CHECK_IDLE" = "1" ]; then
    echo ""
    echo "--- [1b] Control for DOMID_IDLE (32767 / 0x7fff != DOMID_ANY 32757 / 0x7ff5) ---"
    xenstore-write /t1-idle-ctrl "idle-ctrl"
    xenstore-chmod /t1-idle-ctrl n0 r32767
    echo "xenstore-chmod /t1-idle-ctrl n0 r32767 rc=$?"
    xenstore-ls -p / | grep 't1-idle-ctrl' || true
    xenstore-rm /t1-idle-ctrl
    PID_AFTER_IDLE=$(pgrep -x xenstored || true)
    echo "PID_AFTER_IDLE=$PID_AFTER_IDLE (unchanged: $([ "$PID_BEFORE" = "$PID_AFTER_IDLE" ] && echo YES || echo NO))"
fi

echo ""
echo "--- [2] Trigger: XS_SET_PERMS with DOMID_ANY (32757 / 0x7ff5) over local socket ---"
if [ "$MODE" = "cli-plain" ]; then
    xenstore-write /t1-domid-any "t1-probe"
    echo "xenstore-write /t1-domid-any rc=$?"
    xenstore-chmod /t1-domid-any n0 r32757 2>&1
    TRIG_RC=$?
    echo "TRIGGER_CMD=xenstore-chmod /t1-domid-any n0 r32757"
    echo "TRIGGER_EXIT_CODE=$TRIG_RC"
elif [ "$MODE" = "cli-strace" ]; then
    xenstore-write /t1-domid-any "t1-probe"
    echo "xenstore-write /t1-domid-any rc=$?"
    strace -e trace=connect,writev,read,readv -s 80 xenstore-chmod /t1-domid-any n0 r32757 2>&1
    TRIG_RC=$?
    echo "TRIGGER_CMD=strace xenstore-chmod /t1-domid-any n0 r32757"
    echo "TRIGGER_EXIT_CODE=$TRIG_RC"
elif [ "$MODE" = "libxenstore" ]; then
    gcc -Wall -Wextra -O2 /root/t1_domid_any_client.c -lxenstore -o /root/t1_domid_any_client
    echo "--- libxenstore control (n0 r1) ---"
    /root/t1_domid_any_client control
    echo "LIBXS_CTRL_RC=$?"
    echo "--- libxenstore domid_idle (n0 r32767 / 0x7fff) ---"
    /root/t1_domid_any_client domid_idle
    echo "LIBXS_IDLE_RC=$?"
    echo "--- libxenstore domid_any (n0 r32757 / 0x7ff5) with socket trace ---"
    strace -e trace=connect,writev,read,readv -s 80 /root/t1_domid_any_client domid_any 2>&1
    TRIG_RC=$?
    echo "TRIGGER_CMD=/root/t1_domid_any_client domid_any"
    echo "TRIGGER_EXIT_CODE=$TRIG_RC"
fi

sleep 1

echo ""
echo "--- [3] Post-trigger diagnostics ---"
PID_AFTER=$(pgrep -x xenstored || true)
echo "PID_BEFORE=$PID_BEFORE"
echo "PID_AFTER=${PID_AFTER:-NONE}"
if [ -n "$PID_BEFORE" ] && kill -0 "$PID_BEFORE" 2>/dev/null; then
    echo "OLD_PID_ALIVE=YES"
else
    echo "OLD_PID_ALIVE=NO"
fi
echo "--- pgrep -ax xenstored ---"
pgrep -ax xenstored 2>&1 || echo "(no xenstored process running)"

echo "--- systemctl status xenstored ---"
systemctl status xenstored --no-pager 2>&1 || true

echo "--- journalctl -u xenstored -b ---"
journalctl -u xenstored -b --no-pager 2>&1 || true

echo "--- journalctl -k -b (xenstored / segfault) ---"
journalctl -k -b --no-pager 2>&1 | grep -iE 'xenstored|segfault|trap' | tail -n 20 || true

echo "--- kernel dmesg (xenstored / segfault) ---"
dmesg | grep -iE 'xenstored|segfault|trap' | tail -n 20 || true

echo "--- post-trigger xenstore-ls / responsiveness check ---"
timeout 5 xenstore-ls / 2>&1
LS_RC=$?
echo "POST_TRIGGER_XENSTORE_LS_RC=$LS_RC"
