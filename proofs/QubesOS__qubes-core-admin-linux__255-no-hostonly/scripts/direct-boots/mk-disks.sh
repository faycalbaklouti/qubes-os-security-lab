#!/bin/bash
# Build the test disks on the KVM host, one at a time, with LVM limited to the
# one loop or LUKS device it works on (--devices). Each root LV holds a test
# init and a /marker that names the disk. The two encrypted main disks have the
# default install's layout: a thin root LV in root-pool, and a linear swap LV.
#   mk-disks.sh <workdir>
set -eu
W=${1:?workdir}
D=$W/disks
INIT=$W/bin/test-init
PASS=$W/disks/passphrase.txt
LAB_LUKS_UUID=40b2c296-9944-486c-b67c-261fef8c126e
LAB_PVID=s6wpbX-BH5x-KBB0-uo2Z-0kza-VPuA-IKTcIL
echo "## kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "## $(sudo lvm version | head -1 | sed 's/  */ /g'); $(cryptsetup --version)"
printf '%s' 'test-passphrase' > "$PASS"

fill_root() { # <device> <marker text>
    local dev=$1 marker=$2 m
    sudo mkfs.ext4 -q -F "$dev"
    m=$(mktemp -d)
    sudo mount "$dev" "$m"
    sudo mkdir -p "$m/sbin" "$m/proc" "$m/dev" "$m/sys" "$m/run" "$m/etc" "$m/usr/lib"
    sudo install -m 0755 "$INIT" "$m/sbin/init"
    printf '%s\n' "$marker" | sudo tee "$m/marker" > /dev/null
    printf 'NAME="test root"\nID=testroot\nPRETTY_NAME="%s"\n' "$marker" | sudo tee "$m/usr/lib/os-release" > /dev/null
    sudo ln -s ../usr/lib/os-release "$m/etc/os-release"
    sudo umount "$m"
    rmdir "$m"
}

make_vg() { # <pv device> <vg name> <marker> [pv uuid] [thin]
    local pv=$1 vg=$2 marker=$3 pvid=${4:-} thin=${5:-}
    if [ -n "$pvid" ]; then
        sudo pvcreate --devices "$pv" -ff -y --uuid "$pvid" --norestorefile "$pv"
    else
        sudo pvcreate --devices "$pv" -ff -y "$pv"
    fi
    sudo vgcreate --devices "$pv" "$vg" "$pv"
    if [ "$thin" = thin ]; then
        sudo lvcreate --devices "$pv" -y -L 144M -T "$vg/root-pool"
        sudo lvcreate --devices "$pv" -y -V 96M -T "$vg/root-pool" -n root
    else
        sudo lvcreate --devices "$pv" -y -L 96M -n root "$vg"
    fi
    sudo lvcreate --devices "$pv" -y -L 32M -n swap "$vg"
    sudo udevadm settle
    fill_root "/dev/$vg/root" "$marker"
    sudo mkswap -q "/dev/$vg/swap"
    sudo pvs --devices "$pv" --noheadings -o pv_name,pv_uuid,vg_name,vg_uuid
    sudo lvs --devices "$pv" --noheadings -o lv_name,vg_name,lv_size,pool_lv "$vg"
    sudo udevadm settle
    sudo vgchange --devices "$pv" -an "$vg"
    sudo udevadm settle
}

luks_disk() { # <image> <luks type> <luks uuid or ''> <mapping> <vg> <marker> [pv uuid] [thin]
    local img=$1 type=$2 uuid=$3 map=$4 vg=$5 marker=$6 pvid=${7:-} thin=${8:-} loop
    echo "=== $img: $type container, VG $vg inside"
    rm -f "$D/$img.raw"; truncate -s 256M "$D/$img.raw"
    loop=$(sudo losetup -f --show "$D/$img.raw")
    if [ "$type" = luks2 ]; then
        sudo cryptsetup luksFormat -q --type luks2 --pbkdf argon2id --pbkdf-memory 65536 --iter-time 300 ${uuid:+--uuid "$uuid"} --key-file "$PASS" "$loop"
    else
        sudo cryptsetup luksFormat -q --type luks1 --iter-time 300 ${uuid:+--uuid "$uuid"} --key-file "$PASS" "$loop"
    fi
    sudo cryptsetup luksDump "$loop" | grep -E '^(Version|UUID)'
    sudo cryptsetup luksUUID "$loop" > "$D/$img.uuid"
    sudo cryptsetup open --key-file "$PASS" "$loop" "$map"
    echo "device-mapper UUID of the opened container: $(sudo dmsetup info -c --noheadings -o uuid "$map")"
    make_vg "/dev/mapper/$map" "$vg" "$marker" "$pvid" "$thin"
    sudo cryptsetup close "$map"
    sudo losetup -d "$loop"
    qemu-img convert -f raw -O qcow2 "$D/$img.raw" "$D/$img.qcow2"; rm -f "$D/$img.raw"
}

plain_disk() { # <image> <vg> <marker>
    local img=$1 vg=$2 marker=$3 loop
    echo "=== $img: unencrypted VG $vg"
    rm -f "$D/$img.raw"; truncate -s 256M "$D/$img.raw"
    loop=$(sudo losetup -f --show "$D/$img.raw")
    make_vg "$loop" "$vg" "$marker"
    sudo losetup -d "$loop"
    qemu-img convert -f raw -O qcow2 "$D/$img.raw" "$D/$img.qcow2"; rm -f "$D/$img.raw"
}

luks_disk main-luks2 luks2 "$LAB_LUKS_UUID" build-main2 qubes_dom0 "the encrypted disk (LUKS2)" "$LAB_PVID" thin
luks_disk main-luks1 luks1 "" build-main1 qubes_dom0 "the encrypted disk (LUKS1)" "" thin
plain_disk second-plain qubes_dom0 "the second disk (unencrypted qubes_dom0 VG)"
plain_disk main-plain qubes_dom0 "the unencrypted main disk"

echo "=== root VG on two LUKS2 devices"
rm -f "$D/two-a.raw" "$D/two-b.raw"; truncate -s 128M "$D/two-a.raw" "$D/two-b.raw"
LA=$(sudo losetup -f --show "$D/two-a.raw"); LB=$(sudo losetup -f --show "$D/two-b.raw")
for l in "$LA" "$LB"; do
    sudo cryptsetup luksFormat -q --type luks2 --pbkdf argon2id --pbkdf-memory 65536 --iter-time 300 --key-file "$PASS" "$l"
done
sudo cryptsetup open --key-file "$PASS" "$LA" build-two-a
sudo cryptsetup open --key-file "$PASS" "$LB" build-two-b
sudo pvcreate --devices /dev/mapper/build-two-a --devices /dev/mapper/build-two-b -ff -y /dev/mapper/build-two-a /dev/mapper/build-two-b
sudo vgcreate --devices /dev/mapper/build-two-a --devices /dev/mapper/build-two-b qubes_dom0 /dev/mapper/build-two-a /dev/mapper/build-two-b
sudo lvcreate --devices /dev/mapper/build-two-a --devices /dev/mapper/build-two-b -y -L 160M -n root qubes_dom0
sudo lvcreate --devices /dev/mapper/build-two-a --devices /dev/mapper/build-two-b -y -L 32M -n swap qubes_dom0
sudo udevadm settle
fill_root /dev/qubes_dom0/root "the root VG on two encrypted disks"
sudo mkswap -q /dev/qubes_dom0/swap
sudo lvs --devices /dev/mapper/build-two-a --devices /dev/mapper/build-two-b --noheadings -o lv_name,vg_name,lv_size,devices qubes_dom0
sudo udevadm settle
sudo vgchange --devices /dev/mapper/build-two-a --devices /dev/mapper/build-two-b -an qubes_dom0
echo "two-a LUKS UUID: $(sudo cryptsetup luksUUID "$LA")"; echo "two-b LUKS UUID: $(sudo cryptsetup luksUUID "$LB")"
sudo cryptsetup luksUUID "$LA" > "$D/two-a.uuid"; sudo cryptsetup luksUUID "$LB" > "$D/two-b.uuid"
sudo cryptsetup close build-two-a; sudo cryptsetup close build-two-b
sudo losetup -d "$LA"; sudo losetup -d "$LB"
for i in two-a two-b; do qemu-img convert -f raw -O qcow2 "$D/$i.raw" "$D/$i.qcow2"; rm -f "$D/$i.raw"; done

echo "=== root LV on an unencrypted PV, next to a LUKS2 device named on the command line (the limitation)"
rm -f "$D/mixed-luks.raw" "$D/mixed-plain.raw"; truncate -s 128M "$D/mixed-luks.raw"; truncate -s 256M "$D/mixed-plain.raw"
LA=$(sudo losetup -f --show "$D/mixed-luks.raw"); LB=$(sudo losetup -f --show "$D/mixed-plain.raw")
sudo cryptsetup luksFormat -q --type luks2 --pbkdf argon2id --pbkdf-memory 65536 --iter-time 300 --key-file "$PASS" "$LA"
sudo cryptsetup open --key-file "$PASS" "$LA" build-mixed
sudo pvcreate --devices /dev/mapper/build-mixed --devices "$LB" -ff -y /dev/mapper/build-mixed "$LB"
sudo vgcreate --devices /dev/mapper/build-mixed --devices "$LB" qubes_dom0 /dev/mapper/build-mixed "$LB"
sudo lvcreate --devices /dev/mapper/build-mixed --devices "$LB" -y -L 96M -n root qubes_dom0 "$LB"
sudo lvcreate --devices /dev/mapper/build-mixed --devices "$LB" -y -L 32M -n swap qubes_dom0 /dev/mapper/build-mixed
sudo udevadm settle
fill_root /dev/qubes_dom0/root "a root LV on an unencrypted PV of a mixed VG"
sudo mkswap -q /dev/qubes_dom0/swap
sudo lvs --devices /dev/mapper/build-mixed --devices "$LB" --noheadings -o lv_name,vg_name,lv_size,devices qubes_dom0
sudo udevadm settle
sudo vgchange --devices /dev/mapper/build-mixed --devices "$LB" -an qubes_dom0
sudo cryptsetup luksUUID "$LA" > "$D/mixed-luks.uuid"; echo "mixed-luks LUKS UUID: $(cat "$D/mixed-luks.uuid")"
sudo cryptsetup close build-mixed
sudo losetup -d "$LA"; sudo losetup -d "$LB"
for i in mixed-luks mixed-plain; do qemu-img convert -f raw -O qcow2 "$D/$i.raw" "$D/$i.qcow2"; rm -f "$D/$i.raw"; done

sudo rm -f /run/lvm/vgs_online/qubes_dom0
echo "=== leftovers on the host (must be empty)"
sudo dmsetup ls 2>/dev/null | grep -E 'build-|qubes_dom0' || echo "no device-mapper leftovers"
sudo losetup -a | grep "$D" || echo "no loop leftovers"
ls -la "$D"
sha256sum "$D"/*.qcow2
echo MK_DISKS_DONE
