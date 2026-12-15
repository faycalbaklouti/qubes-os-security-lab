#!/bin/bash
echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date_utc=$(date -u +%FT%TZ)"
xl dmesg | grep -E 'LazyFPU|Support for (HVM|PV) VMs|Xen settings|Compiled-in|Command line'
