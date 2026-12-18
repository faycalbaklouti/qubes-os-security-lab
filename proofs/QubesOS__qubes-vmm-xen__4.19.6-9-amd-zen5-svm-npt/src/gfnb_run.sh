#!/bin/bash
set -u
tag=${1:?tag}
G=<lab>/gfnb
O=$G/out/$tag
mkdir -p "$O"
{
    echo "tag=$tag date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
    rpm -q xen-hypervisor xen-runtime
    xl info | grep -E '^(xen_version|xen_commandline|virt_caps|build_id)'
    xl dmesg | grep -E 'CPU Vendor|Nested Page Tables|HVM: SVM|HAP'
    sha256sum $G/test-hvm64-gfn-bounds $G/test-hvm32-gfn-bounds
} > "$O/meta.txt" 2>&1
for env in hvm64 hvm32; do
    dom=gfnb-$env
    printf 'name = "%s"\ntype = "pvh"\nkernel = "%s/test-%s-gfn-bounds"\nmemory = 32\nvcpus = 1\non_crash = "preserve"\n' "$dom" "$G" "$env" > "$O/$env.cfg"
    log=/var/log/xen/console/guest-$dom.log
    rm -f "$log"
    xl create "$O/$env.cfg" > "$O/$env.create" 2>&1
    i=0
    while [ $i -lt 120 ]; do
        grep -q "Test result" "$log" 2>/dev/null && break
        xl list "$dom" > /dev/null 2>&1 || break
        sleep 0.5; i=$((i + 1))
    done
    xl list > "$O/$env.xl-list" 2>&1
    xl destroy "$dom" > /dev/null 2>&1
    cp "$log" "$O/$env.console"
    echo "== $env"; cat "$O/$env.console"
done
xl dmesg | tail -30 > "$O/xl-dmesg-tail.txt"
