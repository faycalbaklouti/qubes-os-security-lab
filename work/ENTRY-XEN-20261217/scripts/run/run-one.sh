#!/bin/sh
set -u
cd /root/e2e/ENTRY-XEN-20261217 || exit 1
name="$1"
log="$name-$(date -u +%Y%m%dT%H%M%SZ).log"
{
    echo "== $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
    echo "== $(rpm -q xen-hypervisor) ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
    echo "== $(xl info | grep -E '^xen_commandline')"
    xl create -p "$name.cfg" || exit 1
    timeout 120 xl console "$name" &
    cons=$!
    xl unpause "$name"
    i=0
    while xl list "$name" >/dev/null 2>&1 && [ $i -lt 110 ]; do
        i=$((i + 1))
        sleep 1
    done
    xl list "$name" >/dev/null 2>&1 && { echo "== still running after ${i}s, destroying"; xl destroy "$name"; }
    wait $cons
    echo "== $(date -u +%FT%TZ) done, domain present: $(xl list "$name" >/dev/null 2>&1 && echo yes || echo no)"
} > "$log" 2>&1
cat "$log"
