#!/bin/bash
set -euo pipefail
echo "### 06-setup-zpool $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

echo "=== zfs install tail ==="
tail -25 /root/exp-u49/logs/zfs-install.log
rpm -q zfs zfs-dkms libzfs7 libzpool7 libnvpair3 libuutil3 dkms qubes-core-dom0 qubes-core-dom0-linux systemd-udev lvm2 util-linux

echo "=== stop sys-firewall and sys-net to free RAM ==="
qvm-shutdown --wait --timeout 90 sys-firewall sys-net 2>&1 || true
qvm-kill sys-firewall 2>/dev/null || true
qvm-kill sys-net 2>/dev/null || true
xl info | grep -E "total_memory|free_memory|xen_version"
xl list

echo "=== modprobe zfs and check module params & units ==="
modprobe zfs
echo "zfs-kmod=$(cat /sys/module/zfs/version)"
for p in zvol_volmode zvol_inhibit_dev zvol_open_timeout_ms; do
  [ -r "/sys/module/zfs/parameters/$p" ] && echo "$p=$(cat /sys/module/zfs/parameters/$p)" || echo "$p=absent"
done
systemctl list-unit-files 'zfs*' --no-pager
ls -la /usr/lib/udev/rules.d/*zfs* /usr/lib/udev/rules.d/*zvol* /usr/lib/udev/rules.d/*vdev* 2>&1
ls -la /etc/zfs/ 2>&1
systemctl start zfs-zed.service 2>&1 || true
systemctl is-active zfs-zed.service || true

echo "=== create zpool zp on /dev/sdb ==="
lsblk -d -o NAME,SIZE,SERIAL,TYPE /dev/sdb
if ! zpool list zp >/dev/null 2>&1; then
  zpool create -f -o ashift=12 -o cachefile=/etc/zfs/zpool.cache -m none zp /dev/sdb
fi
zpool list -o name,guid,size,alloc,free,health,cachefile
ls -la /etc/zfs/zpool.cache
zpool get -H cachefile,altroot,bootfs,multihost zp

echo "=== register Qubes ZFS pool zfs-pool ==="
if ! qvm-pool info zfs-pool >/dev/null 2>&1; then
  qvm-pool add zfs-pool zfs -o container=zp/qubes
fi
qvm-pool ls
qvm-pool info zfs-pool
zfs get -H -o name,property,value,source mountpoint,volmode,snapdev,org.qubes-os:part-of-qvm-pool zp zp/qubes

echo "=== check fedora-44-xfce root usage ==="
lvs -o lv_name,lv_size,data_percent qubes_dom0/vm-fedora-44-xfce-root 2>&1 || true
qvm-volume info fedora-44-xfce:root | grep -E '^(pool|vid|size|usage)'

echo "=== build clean exported guest ZFS pool blobs (off-pool, cachefile=none) ==="
mkdir -p /root/exp-u49/blobs /tmp/u49-mkz-mnt
ZP_GUID=$(zpool list -H -o guid zp)
echo "dom0 zp guid=$ZP_GUID"

rm -f /root/exp-u49/blobs/zpool-other.img /root/exp-u49/blobs/zpool-same-diffguid.img /root/exp-u49/blobs/zpool-same-guid.img
truncate -s 128M /root/exp-u49/blobs/zpool-other.img
L1=$(losetup -f --show /root/exp-u49/blobs/zpool-other.img)
zpool create -f -o cachefile=none -R /tmp/u49-mkz-mnt u49guestpool "$L1"
zfs create -o mountpoint=/tmp/u49-guest-mounted u49guestpool/pwn
echo "MARKER_FROM_GUEST_ZPOOL" > /tmp/u49-mkz-mnt/tmp/u49-guest-mounted/marker.txt
zpool export u49guestpool
losetup -d "$L1"
echo "--- zdb -l zpool-other.img (label 0 summary) ---"
zdb -l /root/exp-u49/blobs/zpool-other.img | grep -E 'LABEL|name:|pool_guid:|txg:|state:' | head -12

truncate -s 128M /root/exp-u49/blobs/zpool-same-diffguid.img
L2=$(losetup -f --show /root/exp-u49/blobs/zpool-same-diffguid.img)
zpool create -f -o cachefile=none -R /tmp/u49-mkz-mnt zz "$L2"
zfs create -o mountpoint=/tmp/u49-same-mounted zz/pwn
echo "MARKER_FROM_SAME_NAME_ZPOOL" > /tmp/u49-mkz-mnt/tmp/u49-same-mounted/marker.txt
ZZ_GUID=$(zpool list -H -o guid zz)
zpool export zz
losetup -d "$L2"
cp /root/exp-u49/blobs/zpool-same-diffguid.img /root/exp-u49/blobs/zpool-same-guid.img
python3 /root/exp-u49/bin/patch-zfs-label.py /root/exp-u49/blobs/zpool-same-diffguid.img "$ZZ_GUID" "$ZZ_GUID" zz zp
python3 /root/exp-u49/bin/patch-zfs-label.py /root/exp-u49/blobs/zpool-same-guid.img "$ZZ_GUID" "$ZP_GUID" zz zp
echo "--- zdb -l zpool-same-diffguid.img ---"
zdb -l /root/exp-u49/blobs/zpool-same-diffguid.img | grep -E 'LABEL|name:|pool_guid:|txg:|state:|failed|error' | head -16
echo "--- zdb -l zpool-same-guid.img ---"
zdb -l /root/exp-u49/blobs/zpool-same-guid.img | grep -E 'LABEL|name:|pool_guid:|txg:|state:|failed|error' | head -16
rmdir /tmp/u49-mkz-mnt || true
zpool list -o name,guid,size,health,cachefile
ls -la /root/exp-u49/blobs/
