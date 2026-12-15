#!/bin/bash
# Runs in a privileged Fedora 41 container: builds a volume group on a loop device and keeps its first 2 MiB
# (PV header and metadata area), once per name given. Nothing is activated and no LVM backup file is written.
set -eu
dnf -q -y install lvm2 util-linux >/dev/null 2>&1
rpm -q lvm2
C=(--config 'devices/use_devicesfile=0 activation/udev_sync=0 activation/udev_rules=0 backup/archive=0 backup/backup=0 global/use_lvmlockd=0')
for vg in "$@"; do
    f=/tmp/$vg.full; rm -f "$f"; truncate -s 64M "$f"
    L=$(losetup -f --show "$f")
    pvcreate "${C[@]}" -ff -y "$L" >/dev/null
    vgcreate "${C[@]}" "$vg" "$L" >/dev/null
    lvcreate "${C[@]}" -an -Zn -Wn -n data -L 8M "$vg" >/dev/null
    vgs "${C[@]}" --noheadings -o vg_name,vg_uuid,pv_count,lv_count "$vg"
    pvs "${C[@]}" --noheadings -o pv_name,pv_uuid,vg_name "$L"
    vgchange "${C[@]}" -an "$vg" >/dev/null
    losetup -d "$L"
    head -c 2097152 "$f" > "/out/vg-$vg.img"; rm -f "$f"
done
sha256sum /out/vg-*.img
