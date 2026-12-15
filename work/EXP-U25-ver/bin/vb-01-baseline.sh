#!/bin/bash
set -u
echo "## TAG=VB-01-BASELINE date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
uname -r
xl info | grep -E '^(xen_version|total_memory|nr_cpus)'
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-utils lvm2 systemd-udev dracut util-linux
echo "## qvm-pool list"
qvm-pool list
echo "## qvm-ls"
qvm-ls
echo "## /etc/lvm/devices"
ls -la /etc/lvm/devices 2>&1 || true
echo "## lvmconfig"
lvmconfig --typeconfig full devices/use_devicesfile devices/scan_lvs devices/global_filter 2>&1
echo "## loop.max_part and /etc/blkid.conf"
cat /sys/module/loop/parameters/max_part 2>&1 || true
ls -la /etc/blkid.conf 2>&1 || true
cat /etc/blkid.conf 2>&1 || true
echo "## initial qvm-block list (fresh boot, no manual losetup)"
qvm-block list 2>&1
echo "## initial losetup -l"
losetup -l 2>&1
echo "## initial /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules sha256"
sha256sum /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
