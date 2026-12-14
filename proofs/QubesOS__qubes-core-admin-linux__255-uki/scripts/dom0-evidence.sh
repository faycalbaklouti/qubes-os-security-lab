#!/bin/bash
# evidence.sh: what this dom0 boot used and which root it mounted
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) $(rpm -q qubes-core-dom0-linux)"
echo "== /proc/cmdline"; cat /proc/cmdline
echo "== xen"; xl info | grep -E '^(xen_version|xen_commandline)'
echo "== root"; findmnt -n -o SOURCE,MAJ:MIN,FSTYPE /
echo "== device-mapper"; dmsetup ls --tree 2>/dev/null | sed -n '1,14p'
echo "== test disk and pool disk"; lsblk -o NAME,TYPE,FSTYPE,SERIAL,MOUNTPOINT /dev/sdb /dev/sdc 2>&1
echo "== initramfs messages about LVM"
journalctl -b -o short-monotonic --no-pager | grep -E 'rd.qubes.lvm_device|Volume group|qubes_dom0|lvm.conf filter|Cannot process|Switching root|Found device.*qubes_dom0' | grep -v -E 'audit|kernel: Command line' | head -30
