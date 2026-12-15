#!/bin/bash
# Build one more test disk on the KVM host: a LUKS2 container with a Btrfs root filesystem (subvolume
# "root") and no LVM, as a Qubes OS Btrfs install has it. The root holds the same test init.
#   mk-btrfs-disk.sh <workdir>
set -eu
W=${1:?workdir}
D=$W/disks
PASS=$D/passphrase.txt
echo "## kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "## $(mkfs.btrfs --version | head -1); $(cryptsetup --version)"
rm -f "$D/main-btrfs.raw"; truncate -s 384M "$D/main-btrfs.raw"
loop=$(sudo losetup -f --show "$D/main-btrfs.raw")
sudo cryptsetup luksFormat -q --type luks2 --pbkdf argon2id --pbkdf-memory 65536 --iter-time 300 --key-file "$PASS" "$loop"
sudo cryptsetup luksUUID "$loop" > "$D/main-btrfs.uuid"
sudo cryptsetup open --key-file "$PASS" "$loop" build-btrfs
sudo mkfs.btrfs -q -f /dev/mapper/build-btrfs
sudo blkid -s UUID -o value /dev/mapper/build-btrfs > "$D/main-btrfs.fsuuid"
m=$(mktemp -d)
sudo mount /dev/mapper/build-btrfs "$m"
sudo btrfs subvolume create "$m/root" > /dev/null
sudo mkdir -p "$m/root/sbin" "$m/root/proc" "$m/root/dev" "$m/root/sys" "$m/root/run" "$m/root/etc" "$m/root/usr/lib"
sudo install -m 0755 "$W/bin/test-init" "$m/root/sbin/init"
printf '%s\n' "the encrypted Btrfs disk" | sudo tee "$m/root/marker" > /dev/null
printf 'NAME="test root"\nID=testroot\nPRETTY_NAME="the encrypted Btrfs disk"\n' | sudo tee "$m/root/usr/lib/os-release" > /dev/null
sudo ln -s ../usr/lib/os-release "$m/root/etc/os-release"
sudo btrfs subvolume list "$m"
sudo umount "$m"; rmdir "$m"
sudo cryptsetup close build-btrfs
sudo losetup -d "$loop"
qemu-img convert -f raw -O qcow2 "$D/main-btrfs.raw" "$D/main-btrfs.qcow2"; rm -f "$D/main-btrfs.raw"
echo "LUKS UUID: $(cat "$D/main-btrfs.uuid")  Btrfs UUID: $(cat "$D/main-btrfs.fsuuid")"
sudo dmsetup ls 2>/dev/null | grep build- || echo "no device-mapper leftovers"
sudo losetup -a | grep "$D" || echo "no loop leftovers"
sha256sum "$D/main-btrfs.qcow2"
echo MK_BTRFS_DISK_DONE
