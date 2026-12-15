#!/bin/bash
set -uo pipefail
echo "### 04-setup $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49v-on-aws3 KSM=on-at-L0"
tail -12 /root/exp-u49-ver/logs/zfs-install.log
rpm -q zfs zfs-dkms zfs-dracut libzfs7 kernel qubes-core-dom0 qubes-core-dom0-linux qubes-utils systemd-udev lvm2 util-linux mdadm xen-hypervisor
sha256sum /usr/lib/udev/zvol_is_qubes_volume /usr/lib/udev/rules.d/11-qubes-ignore-zvol-devices.rules /usr/lib/udev/zvol_id
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"
echo "=== initramfs contents (stock) ==="
lsinitrd "/boot/initramfs-$(uname -r).img" 2>/dev/null | grep -i -E 'qubes-ignore|zvol|90zfs|zfs-import|zpool' || echo "(no zvol/zfs entries in initramfs)"
echo "=== modprobe zfs ==="
modprobe zfs && echo "zfs-kmod=$(cat /sys/module/zfs/version)"
for p in zvol_volmode zvol_inhibit_dev zvol_open_timeout_ms; do echo "$p=$(cat /sys/module/zfs/parameters/$p 2>/dev/null || echo absent)"; done
systemctl list-unit-files 'zfs*' --no-pager | grep -E 'import|mount|volume-wait|zed'
echo "=== host pool zp on /dev/sdb and Qubes pool zfs-pool ==="
lsblk -d -o NAME,SIZE,SERIAL /dev/sdb
zpool list zp >/dev/null 2>&1 || zpool create -f -o ashift=12 -o cachefile=/etc/zfs/zpool.cache -m none zp /dev/sdb
qvm-pool info zfs-pool >/dev/null 2>&1 || qvm-pool add zfs-pool zfs -o container=zp/qubes
qvm-pool ls
zfs get -H -o name,property,value,source mountpoint,volmode,snapdev,org.qubes-os:part-of-qvm-pool zp zp/qubes
ls -la /etc/zfs/zpool.cache
echo "=== throwaway qubes on zfs-pool ==="
for q in e2e-u49v-att1 e2e-u49v-att2; do
  qvm-check -q $q 2>/dev/null || qvm-create -P zfs-pool --template fedora-44-xfce --label red $q
  qvm-prefs $q netvm ''
  qvm-prefs $q memory 400
  qvm-prefs $q maxmem 600
  qvm-volume info $q:private | grep -E '^(pool|vid|size)'
done
echo "=== 200 stand-in qube volumes (Qubes layout container/vm/private), ext4 like a qube's private volume ==="
for i in $(seq -w 1 200); do
  zfs list -H zp/qubes/e2e-u49v-d$i >/dev/null 2>&1 || zfs create zp/qubes/e2e-u49v-d$i
  zfs list -H zp/qubes/e2e-u49v-d$i/private >/dev/null 2>&1 || zfs create -s -V 64M zp/qubes/e2e-u49v-d$i/private
done
udevadm settle --timeout=300
n=0
for i in $(seq -w 1 200); do
  dev=$(readlink -f /dev/zvol/zp/qubes/e2e-u49v-d$i/private)
  if [ -b "$dev" ]; then mkfs.ext4 -q -F -L u49v-d$i "$dev" && n=$((n+1)); fi
done
echo "formatted $n stand-in volumes"
udevadm settle --timeout=300
zfs list -H -t volume -o name | wc -l
echo "=== baseline: zvols ignored by udev after normal creation ==="
tot=0; zero=0
for d in /sys/class/block/zd*; do
  dn=/dev/$(basename $d); tot=$((tot+1))
  v=$(udevadm info --query=property --name=$dn 2>/dev/null | sed -n 's/^QUBES_IS_PART_OF_QVM_POOL=//p')
  [ "$v" = 0 ] && { zero=$((zero+1)); echo "flag=0: $dn"; }
done
echo "BASELINE zd devices=$tot flag0=$zero"
echo "qvm-block dom0:zd entries: $(qvm-block ls 2>/dev/null | grep -c '^dom0:zd')"
