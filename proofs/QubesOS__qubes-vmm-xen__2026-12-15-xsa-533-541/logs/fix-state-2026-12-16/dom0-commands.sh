#!/bin/sh
# Read-only: the dom0 commands that the XSA-534, 537, 538 and 540 pages give.
echo "boot_id $(cat /proc/sys/kernel/random/boot_id)  KSM run=$(cat /sys/kernel/mm/ksm/run)"
date -u +'checked %Y-%m-%dT%H:%M:%SZ'
echo '$ rpm -q xen-hypervisor'
rpm -q xen-hypervisor
echo "\$ rpm -q --changelog xen-hypervisor | grep -m1 'XSA-537'"
rpm -q --changelog xen-hypervisor | grep -m1 'XSA-537' || echo '(no output)'
echo '$ xl info | grep build_id'
xl info | grep build_id
echo "\$ xl info | grep -E '^(virt_caps|total_memory)'"
xl info | grep -E '^(virt_caps|total_memory)'
echo '$ xl dmesg | grep XPTI'
xl dmesg | grep XPTI || echo '(no output)'
echo "\$ xl dmesg | grep -A60 'RAM map:' | grep usable | tail -1"
xl dmesg | grep -A60 'RAM map:' | grep usable | tail -1 || echo '(no output)'
echo '$ grep -m1 vendor_id /proc/cpuinfo'
grep -m1 vendor_id /proc/cpuinfo
echo '$ qvm-pci | head -4'
qvm-pci 2>&1 | head -4
