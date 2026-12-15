#!/bin/bash
# EXP-U34: which Xen build runs in the R4.4 lab, and does its package changelog name the fixes for XSA-524, 525, 535
# and 543 (EXP-U16 finding 01)? The SRPM patch-list check is in xsa-srpm-check.log (check-xsa-gap.sh from EXP-U16).
K=/root/completion-20261212/EXP-U34
exec > >(tee $K/logs/xsa-running-hypervisor.log) 2>&1
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) (nested lab u34, KSM on at L0)"
echo "### running hypervisor"
xl info | grep -E '^(xen_major|xen_minor|xen_extra|xen_version|xen_changeset|build_id|xen_commandline|cc_compile_date)'
xl dmesg | grep -m3 -E 'Xen version|Latest ChangeSet|build-id'
echo "### hypervisor file booted by grub"
X=$(readlink -f /boot/xen-4.22.gz); ls -l /boot/xen-4.22.gz "$X"
rpm -qf "$X"; rpm -V xen-hypervisor && echo "rpm -V xen-hypervisor: clean"
zcat "$X" > /tmp/xen-u34.elf && readelf -n /tmp/xen-u34.elf 2>/dev/null | grep -E 'Build ID'; rm -f /tmp/xen-u34.elf
echo "### package"
rpm -qi xen-hypervisor | grep -E '^(Name|Version|Release|Signature|Build Date|Source RPM)'
echo "### changelog lines that name an XSA"
rpm -q --changelog xen-hypervisor | grep -iE 'xsa' 
echo "changelog lines naming XSA-524/525/535/543: $(rpm -q --changelog xen-hypervisor | grep -ciE 'xsa-?(524|525|535|543)')"
echo "### top changelog entries (source commits of qubes-vmm-xen)"
rpm -q --changelog xen-hypervisor | grep -E '^\*' | head -4
echo "== done"
