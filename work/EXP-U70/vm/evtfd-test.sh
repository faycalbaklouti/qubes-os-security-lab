#!/bin/bash
set -u
echo "=== evtchn eventfd test date=$(date -u +%FT%TZ)"
echo "dom0_kernel=$(uname -r) build=\"$(uname -v)\" boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q xen-hypervisor
before=$(/usr/lib/xen/bin/lsevtchn 0 2>/dev/null | wc -l)
dmesg_before=$(dmesg | wc -l)
echo "dom0 event channels open before: $before"
/root/evtfd_stress "${ITERS:-20000}"
sleep 2
after=$(/usr/lib/xen/bin/lsevtchn 0 2>/dev/null | wc -l)
echo "dom0 event channels open after: $after"
echo "--- new dom0 kernel messages during the test (warnings, lockdep, list or object debugging, KFENCE)"
dmesg | tail -n +"$((dmesg_before + 1))" | grep -E 'WARNING|BUG|Oops|KFENCE|corruption|ODEBUG|circular|inconsistent|refcount|evtchn' | head -30
echo "=== end evtchn eventfd test"
