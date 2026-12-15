#!/bin/bash
# evidence.sh: what this dom0 boot used and which root it mounted
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) $(rpm -q qubes-core-dom0-linux)"
echo "== /proc/cmdline"; cat /proc/cmdline
echo "== xen"; xl info | grep -E '^(xen_version|xen_commandline)'
echo "== root"; findmnt -n -o SOURCE,MAJ:MIN,FSTYPE /
echo "== device-mapper"; dmsetup ls --tree 2>/dev/null | sed -n '1,14p'
echo "== disks"; lsblk -d -o NAME,SIZE,SERIAL 2>&1
echo "== initramfs journal lines about LVM"
journalctl -b -o short-monotonic --no-pager | grep -E 'Limiting LVM|Volume group|lvm.conf filter|Cannot process|has PVID|Switching root' | grep -v -E 'audit|kernel: Command line' | head -30
echo "== failed units"; systemctl --failed --no-legend | head -5; echo "(end of failed units)"
