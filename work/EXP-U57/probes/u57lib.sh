#!/bin/bash
set -u
D=/root/e2e/EXP-U57
L=$D/logs
A=e2e-exp-u57-a
B=e2e-exp-u57-b
PRE=1010101011001100
PAY=1001111000110111011110011011100101111111010010100111110000010101
PASSIVE=11010010110001011010
mkdir -p "$L"

meta() {
    {
        echo "label=$1"
        echo "date_utc=$(date -u +%FT%T.%NZ)"
        echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
        echo "ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
        echo "dom0_uptime=$(cut -d' ' -f1 /proc/uptime)"
        xl info | grep -E '^(xen_version|xen_extra|xen_changeset|xen_commandline|nr_cpus|threads_per_core)'
        xl dmesg | grep -E 'Xen settings|Support for (HVM|PV) VMs|Compiled-in|HWP:|LOCK_HARDEN|EAGER_FPU' | sort -u
        rpm -q xen-hypervisor qubes-core-dom0 kernel 2>/dev/null
        xl list
        xl vcpu-list
    } > "$L/$1.meta" 2>&1
}
