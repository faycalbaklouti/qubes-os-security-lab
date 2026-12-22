#!/bin/bash
set -euo pipefail

R=/srv/qubes-lab/runs/completion-20261212/XL-035

for stale in XL-035-r43-r2 XL-035-r43-r3 XL-035-r43-r4; do
    if xenlab list --running | grep -q "^${stale} "; then
        xenlab stop "$stale"
    fi
done
if [ ! -f "$R/logs/run2-serial.log" ] && [ -f /srv/qubes-lab/xenlab/run/XL-035-r43-r2/serial.log ]; then
    cp /srv/qubes-lab/xenlab/run/XL-035-r43-r2/serial.log "$R/logs/run2-serial.log"
fi

run_one() {
    local name=$1
    local logf=$2
    local serf=$3
    local extra_args=$4
    local peer_kind=$5

    sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8
    if [ -n "$extra_args" ]; then
        XEN_ARGS="$extra_args" xenlab start "$name" xen43 release
    else
        xenlab start "$name" xen43 release
    fi

    xenlab copy "$name" "$R/scripts/xtf/xenoprof-share" /opt/xtf/tests/
    xenlab copy "$name" "$R/scripts/xtf/xenoprof-peer" /opt/xtf/tests/
    xenlab copy "$name" "$R/scripts/run_dom0_check.sh" /root/run_dom0_check.sh
    xenlab ssh "$name" "chmod +x /root/run_dom0_check.sh && make -C /opt/xtf -j4 >/dev/null" < /dev/null

    {
        echo "=== $name START $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
        cat "/srv/qubes-lab/xenlab/run/$name/info"
        echo "host_ksm=$(cat /sys/kernel/mm/ksm/run)"
        xenlab ssh "$name" 'echo dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id); echo dom0_ksm=$(cat /sys/kernel/mm/ksm/run); xl info | grep -E "xen_version|xen_commandline|build_id|virt_caps|cc_compiler"' < /dev/null
        echo "cmd: /root/run_dom0_check.sh 1 1 10000 $peer_kind"
        timeout 20 xenlab ssh "$name" "/root/run_dom0_check.sh 1 1 10000 $peer_kind" < /dev/null > "/tmp/${name}.ssh.out" 2>&1 &
        local spid=$!
        local crashed=0
        local i=0
        for i in $(seq 1 40); do
            if grep -q "Manual reset required" "/srv/qubes-lab/xenlab/run/$name/serial.log"; then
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
        cat "/tmp/${name}.ssh.out" || true
        rm -f "/tmp/${name}.ssh.out"
        echo "=== serial crash excerpt ==="
        awk '/----\[ Xen-4\.19\.6/{flag=1} flag{print}' "/srv/qubes-lab/xenlab/run/$name/serial.log"
    } > "$logf" 2>&1

    cp "/srv/qubes-lab/xenlab/run/$name/serial.log" "$serf"
    xenlab stop "$name"
    echo "=== SUMMARY $name ==="
    grep -E "START|DETECTED_PANIC|RIP:|CONTEXT:|cr2:|_rspin_lock|free_domheap_pages|unmap_common_complete|Panic on CPU|FATAL PAGE FAULT|Faulting linear|Manual reset|Completed|Test result" "$logf" | head -n 30
}

run_one XL-035-r43-r3 "$R/logs/run3-tidx1-hvm64.log" "$R/logs/run3-serial.log" "guest_loglvl=none/warning" hvm64
run_one XL-035-r43-r4 "$R/logs/run4-defaultargs-pv64.log" "$R/logs/run4-serial.log" "" pv64

echo "=== XENLAB LIST RUNNING ==="
xenlab list --running
