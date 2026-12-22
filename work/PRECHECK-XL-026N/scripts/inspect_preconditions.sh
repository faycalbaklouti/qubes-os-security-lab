#!/bin/bash
set -euo pipefail

echo "=== dom0 identity and KSM ==="
echo "hostname=$(hostname)"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run)"
date -u +"%Y-%m-%dT%H:%M:%SZ"

echo "=== xenconsoled and xenstored service configuration ==="
systemctl show xenconsoled.service -p Id,ActiveState,SubState,Type,Restart,ExecStart,MainPID --no-pager
systemctl show xenstored.service -p Id,ActiveState,SubState,Type,Restart,ExecStart,MainPID --no-pager
ps -ef | grep -E "xenconsoled|xenstored" | grep -v grep || true

echo "=== PV64 XenStore permissions (console and control) ==="
cd /opt/xtf
xl create -p tests/example/test-pv64-example.cfg
DOM_PV=$(xl domid test-pv64-example)
echo "PV64_DOMID=$DOM_PV"
xenstore-ls -fp "/local/domain/$DOM_PV/console"
xenstore-ls -fp "/local/domain/$DOM_PV/control"
xl unpause "$DOM_PV"
sleep 1

echo "=== HVM64 XenStore permissions (console and control) ==="
xl create -p tests/example/test-hvm64-example.cfg
DOM_HVM=$(xl domid test-hvm64-example)
echo "HVM64_DOMID=$DOM_HVM"
xenstore-ls -fp "/local/domain/$DOM_HVM/console"
xenstore-ls -fp "/local/domain/$DOM_HVM/control"
xl unpause "$DOM_HVM"
sleep 1

echo "=== Idle xenconsoled poll baseline (2 seconds) ==="
XCON_PID=$(pidof xenconsoled)
echo "xenconsoled_pid=$XCON_PID"
timeout -s INT 2 strace -c -e trace=poll,ppoll -p "$XCON_PID" 2>&1 || true
echo "wchan=$(cat /proc/$XCON_PID/wchan 2>/dev/null || true)"
