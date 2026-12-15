#!/bin/bash
set -eux
WORK=${WORK:-/srv/qubes-lab/runs/EXP-U42}
B=$WORK/build
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(lvm version | head -1)"
cd "$B"
rm -f td.raw testdisk-qubes_dom0.qcow2
truncate -s 1G td.raw
LOOP=$(sudo losetup -f --show td.raw)
trap 'sudo vgchange --devices "$LOOP" -an qubes_dom0 2>/dev/null || true; sudo losetup -d "$LOOP" 2>/dev/null || true; rm -f "$B/td.raw"' EXIT
sudo pvcreate --devices "$LOOP" -y "$LOOP"
sudo vgcreate --devices "$LOOP" qubes_dom0 "$LOOP"
sudo lvcreate --devices "$LOOP" -y -L 128M -n root qubes_dom0
sudo lvcreate --devices "$LOOP" -y -L 32M -n swap qubes_dom0
sudo mkfs.ext4 -q -L u42testroot /dev/qubes_dom0/root
sudo mkswap -L u42testswap /dev/qubes_dom0/swap >/dev/null
M=$(mktemp -d)
sudo mount /dev/qubes_dom0/root "$M"
sudo mkdir -p "$M/sbin" "$M/proc" "$M/dev" "$M/sys" "$M/run" "$M/etc" "$M/usr/lib"
sudo install -m 0755 "$B/u42-test-init" "$M/sbin/init"
printf 'NAME="u42 test root"\nID=u42test\nPRETTY_NAME="EXP-U42 planted test root on second disk"\n' | sudo tee "$M/usr/lib/os-release" >/dev/null
sudo ln -s ../usr/lib/os-release "$M/etc/os-release"
sudo umount "$M"
rmdir "$M"
sudo pvs --devices "$LOOP" -o pv_name,pv_uuid,vg_name,vg_uuid
sudo lvs --devices "$LOOP" -o lv_name,vg_name,lv_size qubes_dom0
sudo vgchange --devices "$LOOP" -an qubes_dom0
sudo losetup -d "$LOOP"
trap - EXIT
sudo rm -f /etc/lvm/backup/qubes_dom0 /etc/lvm/archive/qubes_dom0_*.vg
qemu-img convert -f raw -O qcow2 td.raw testdisk-qubes_dom0.qcow2
rm -f td.raw
sha256sum testdisk-qubes_dom0.qcow2 u42-test-init
echo TESTDISK_DONE
