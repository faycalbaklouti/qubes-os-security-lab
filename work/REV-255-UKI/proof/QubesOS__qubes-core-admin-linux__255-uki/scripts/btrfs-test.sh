#!/bin/bash
# btrfs-test.sh A|B, run in the r255b dom0 (fresh R4.3.2 Btrfs install). A: stock state, then install the patched
# build and rebuild the hostonly initramfs. B (next boot, from that initramfs): check the boot.
set -u
F=/root/r255files
K=$(uname -r)
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$K date=$(date -u +%FT%TZ)"
rpm -q qubes-core-dom0-linux dracut lvm2 xen-hypervisor kernel btrfs-progs | sort
echo "== root and block devices"; findmnt -n -o SOURCE,FSTYPE,OPTIONS /; lsblk -o NAME,TYPE,FSTYPE,MOUNTPOINT | head -12
echo "devices file: $(ls -la /etc/lvm/devices/system.devices 2>&1)"
case $1 in
A)
  echo "== dracut --print-cmdline (stock)"; dracut --print-cmdline 2>&1
  if ! rpm -Uvh --oldpackage $F/qubes-core-dom0-linux-4.3.26-1.1.r255.fc41.x86_64.rpm $F/qubes-core-dom0-linux-kernel-install-4.3.26-1.1.r255.fc41.x86_64.rpm 2>&1 | tail -4; then :; fi
  if ! rpm -q qubes-core-dom0-linux | grep -q r255; then
    echo "== dependencies of the 4.3.26 build are newer than this ISO install; installing with --nodeps for this test"
    rpm -Uvh --oldpackage --nodeps $F/qubes-core-dom0-linux-4.3.26-1.1.r255.fc41.x86_64.rpm $F/qubes-core-dom0-linux-kernel-install-4.3.26-1.1.r255.fc41.x86_64.rpm 2>&1 | tail -3
  fi
  rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "rpm -V: clean"
  dracut -f /boot/initramfs-$K.img $K && echo "DRACUT_HOSTONLY_OK"
  echo "== initramfs: qubes hook present, no devices file"; lsinitrd /boot/initramfs-$K.img | grep -E "qubes-lvm-devices|etc/lvm|lvm_scan" || echo "(none of these)"
  echo "== dracut --print-cmdline (patched)"; dracut --print-cmdline 2>&1
  ;;
B)
  echo "== /proc/cmdline"; cat /proc/cmdline
  echo "== this boot's initramfs: dracut messages, hook messages"; journalctl -b -o short-monotonic --no-pager | grep -E "rd.qubes.lvm_device|Bogus|qubes-lvm|dracut-cmdline|dracut-initqueue" | head -12; echo "(end)"
  echo "== failed units"; systemctl --failed --no-legend | head
  ;;
esac
