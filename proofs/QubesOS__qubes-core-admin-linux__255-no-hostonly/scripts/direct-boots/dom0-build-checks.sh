#!/bin/bash
# Run in the Qubes OS 4.3.2 dom0 after dom0-build-images.sh. Three checks on the images, then one
# unified Xen image per no-hostonly initramfs, built as the qubes-vmm-xen-unified spec builds it
# (an empty [global] config, uki-generate; no signature, there is no Qubes key here).
#   dom0-build-checks.sh <workdir>
set -eu
D=${1:?workdir}
KVER=$(uname -r)
cd "$D"
echo "## dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) kver=$KVER"

echo "== 1. the hostonly image against the one that the pull request's current head 696df560 builds"
rm -rf dracut-prhead
cp -a /usr/lib/dracut dracut-prhead
cp module-setup-696df560.sh dracut-prhead/modules.d/90qubes-udev/module-setup.sh
sha256sum dracut-prhead/modules.d/90qubes-udev/*
dracutbasedir="$D/dracut-prhead" nice -n 19 dracut --kver "$KVER" "$D/initramfs-hostonly-prhead.img" 2>&1 | tail -3
sha256sum initramfs-hostonly-prhead.img initramfs-hostonly-patched.img
cmp initramfs-hostonly-prhead.img initramfs-hostonly-patched.img && echo "byte-identical: this commit builds the same hostonly image as 696df560"
rm -rf dracut-prhead initramfs-hostonly-prhead.img

echo "== 2. a dom0 without a devices file: the patched module with a path that doesn't exist"
rm -rf dracut-nofile
cp -a dracut-patched dracut-nofile
sed -i 's|/etc/lvm/devices/system.devices|/etc/lvm/devices/no-such-file|' dracut-nofile/modules.d/90qubes-udev/module-setup.sh
grep -n 'inst_multiple' dracut-nofile/modules.d/90qubes-udev/module-setup.sh
dracutbasedir="$D/dracut-nofile" nice -n 19 dracut --kver "$KVER" "$D/initramfs-hostonly-nofile.img" > nofile-build.out 2>&1; echo "dracut exit status: $?"
echo "dracut output lines: $(grep -c '' nofile-build.out)"; cat nofile-build.out
sha256sum initramfs-hostonly-nofile.img initramfs-hostonly-stock.img
cmp initramfs-hostonly-nofile.img initramfs-hostonly-stock.img && echo "byte-identical: without the file the hostonly image is the stock one"
rm -rf dracut-nofile initramfs-hostonly-nofile.img nofile-build.out

echo "== 3. unified images"
rpm -qf /usr/lib/qubes/uki-generate /usr/lib64/efi/xen-*.efi "/boot/vmlinuz-$KVER"
sha256sum /boot/efi/EFI/qubes/xen.efi /usr/lib64/efi/xen-*.efi "/boot/vmlinuz-$KVER"
printf '[global]\n' > uki-config
for set in stock patched reverted; do
    echo "-- unified image from initramfs-noho-$set.img"
    rm -f "uki-$set.efi" "ramdisk-$set.bin"
    /usr/lib/qubes/uki-generate /boot/efi/EFI/qubes/xen.efi uki-config "/boot/vmlinuz-$KVER" "initramfs-noho-$set.img" "uki-$set.efi"
    objdump -h "uki-$set.efi" | grep -E ' \.(config|kernel|ramdisk) '
    objcopy -O binary --only-section=.ramdisk "uki-$set.efi" "ramdisk-$set.bin"
    size=$(stat -c %s "initramfs-noho-$set.img")
    cmp -n "$size" "ramdisk-$set.bin" "initramfs-noho-$set.img" && echo "the first $size bytes of the .ramdisk section ($(stat -c %s "ramdisk-$set.bin") bytes) equal initramfs-noho-$set.img"
    rm -f "ramdisk-$set.bin"
    sha256sum "uki-$set.efi" "initramfs-noho-$set.img"
done
rm -f uki-config
echo "== installed packages untouched"; rpm -V qubes-core-dom0-linux dracut && echo "rpm -V qubes-core-dom0-linux dracut: clean"
echo BUILD_CHECKS_DONE
