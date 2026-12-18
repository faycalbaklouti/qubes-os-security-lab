#!/bin/bash
set -u
D=<lab>/recheck
. "$D/lib.sh"
t=${1:?boot-tag}
{
    echo "tag=$t boot_id=$(cat /proc/sys/kernel/random/boot_id) uptime_s=$(cut -d' ' -f1 /proc/uptime) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
    xl info | grep -E '^(xen_commandline|build_id)'
    xl dmesg | grep -E 'Support for (HVM|PV) VMs|Xen settings'
    sha256sum -c <lab>/boot-files-before.sha256
    grub2-editenv list
    ls /boot/grub2/custom.cfg 2>&1
} > "$L/$t-boot.txt" 2>&1
cat "$L/$t-boot.txt"
qvm-start --skip-if-running "$A" "$B"
qvm-run -p "$A" true
qvm-run -p "$B" true
bash "$D/xin_set.sh" "$t" > "$L/$t-xin_set.out" 2>&1
bash "$D/cost_set.sh" "$t"
