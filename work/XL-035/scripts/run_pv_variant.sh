#!/bin/bash
set -euo pipefail

R=/srv/qubes-lab/runs/completion-20261212/XL-035
NAME=XL-035-r43-pv
LOGF="$R/logs/run5-tidx1-pv64.log"
SERF="$R/logs/run5-serial.log"

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8
XEN_ARGS="guest_loglvl=none/warning" xenlab start "$NAME" xen43 release

xenlab copy "$NAME" "$R/scripts/xtf/xenoprof-share" /opt/xtf/tests/
xenlab copy "$NAME" "$R/scripts/xtf/xenoprof-peer" /opt/xtf/tests/
xenlab copy "$NAME" "$R/scripts/run_dom0_check.sh" /root/run_dom0_check.sh
xenlab ssh "$NAME" "chmod +x /root/run_dom0_check.sh && make -C /opt/xtf -j4 >/dev/null" < /dev/null

{
    echo "=== $NAME START $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
    cat "/srv/qubes-lab/xenlab/run/$NAME/info"
    echo "host_ksm=$(cat /sys/kernel/mm/ksm/run)"
    xenlab ssh "$NAME" 'echo dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id); echo dom0_ksm=$(cat /sys/kernel/mm/ksm/run); xl info | grep -E "xen_version|xen_commandline|build_id|virt_caps|cc_compiler"' < /dev/null
    echo "cmd: /root/run_dom0_check.sh 1 1 10000 pv64"
    timeout 20 xenlab ssh "$NAME" "/root/run_dom0_check.sh 1 1 10000 pv64" < /dev/null > "/tmp/${NAME}.ssh.out" 2>&1 &
    spid=$!
    crashed=0
    i=0
    for i in $(seq 1 40); do
        if grep -q "Manual reset required" "/srv/qubes-lab/xenlab/run/$NAME/serial.log"; then
            crashed=1
            break
        fi
        if ! kill -0 "$spid" 2>/dev/null; then
            break
        fi
        sleep 0.5
    done
    if [ "$crashed" = "1" ]; then
        echo "DETECTED_PANIC=1 after ${i} half-seconds"
        kill -9 "$spid" 2>/dev/null || true
        wait "$spid" 2>/dev/null || true
    else
        wait "$spid" || true
        echo "DETECTED_PANIC=0"
    fi
    cat "/tmp/${NAME}.ssh.out" || true
    rm -f "/tmp/${NAME}.ssh.out"
    echo "=== serial crash excerpt ==="
    awk '/----\[ Xen-4\.19\.6/{flag=1} flag{print}' "/srv/qubes-lab/xenlab/run/$NAME/serial.log"
} > "$LOGF" 2>&1

cp "/srv/qubes-lab/xenlab/run/$NAME/serial.log" "$SERF"
xenlab stop "$NAME"
grep -E "START|DETECTED_PANIC|RIP:|CONTEXT:|cr2:|_rspin_lock|free_domheap_pages|unmap_common_complete|pv_hypercall|Panic on CPU|FATAL PAGE FAULT|Faulting linear|Manual reset|Completed|Test result" "$LOGF" | head -n 30
echo "=== XENLAB LIST RUNNING ==="
xenlab list --running
