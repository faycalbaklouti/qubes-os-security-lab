#!/bin/bash
set -e
echo "=== HOSTNAME & BOOT_ID ==="
hostname
cat /proc/sys/kernel/random/boot_id
uname -a
echo "=== DOM0 KSM ==="
cat /sys/kernel/mm/ksm/run
echo "=== RPM CHECK ==="
command -v rpm >/dev/null && rpm -q xen-hypervisor || echo "rpm: not installed (Debian 13 xenlab dom0)"
echo "=== XL INFO ==="
xl info
echo "=== RELEVANT KCONFIG (/usr/src/xenlab/qubes-xen.config) ==="
grep -E '^(CONFIG_PV|CONFIG_HVM|CONFIG_XSM|CONFIG_DEBUG|CONFIG_MEM_SHARING)|CONFIG_PV_LINEAR_PT|CONFIG_XSM ' /usr/src/xenlab/qubes-xen.config || true
grep -E 'CONFIG_PV_LINEAR_PT|CONFIG_XSM|CONFIG_MEM_SHARING' /usr/src/xenlab/qubes-xen.config || true
echo "=== XL DMESG (BOOT & CPU CAPS) ==="
xl dmesg | head -n 90
echo "=== NORMAL-USE CHECK: test-pv64-example & test-hvm64-example ==="
/opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
echo "=== XL LIST ==="
xl list
