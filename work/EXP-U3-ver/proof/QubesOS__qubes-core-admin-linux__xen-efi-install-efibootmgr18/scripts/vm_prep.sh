#!/bin/bash
# runs inside the throwaway Fedora 41 OVMF VM as root
set -ex
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /proc/cmdline; uname -r; findmnt /boot/efi
dnf -y -q install dosfstools gdisk cpio libjcat openssl python3 xz >/dev/null
# real ESP on the second disk
sgdisk -Z /dev/vdb >/dev/null
sgdisk -n1:2048:0 -t1:ef00 -c1:"EFI System" /dev/vdb
partprobe /dev/vdb || true; sleep 1
mkfs.vfat -F32 -n ESP /dev/vdb1
umount /boot/efi
sed -i 's|^\(UUID=[^ ]*[[:space:]]\+/boot/efi\)|#orig \1|' /etc/fstab
echo "UUID=$(blkid -s UUID -o value /dev/vdb1) /boot/efi vfat umask=0077,shortname=winnt 0 2" >> /etc/fstab
systemctl daemon-reload; mount /boot/efi; findmnt /boot/efi
mkdir -p /boot/efi/EFI/qubes /root/rpms
cd /root/rpms
rpm2cpio xen-hypervisor-4.19.6-5.fc41.x86_64.rpm | cpio -idm --quiet
find . -name '*.efi' | head
cp "$(find . -name 'xen-4.19.6*.efi' -o -name 'xen.efi' | head -1)" /boot/efi/EFI/qubes/xen.efi
rpm2cpio qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm | cpio -idm --quiet
find . -path '*install.d*' -type f
KV=$(uname -r)
cp /boot/vmlinuz-$KV /boot/initramfs-$KV.img /boot/efi/EFI/qubes/
ARGS=$(sed -e 's/^BOOT_IMAGE=[^ ]* //' -e 's/console=[^ ]*//g' /proc/cmdline)
cat > /boot/efi/EFI/qubes/xen.cfg <<C
[global]
default=$KV

[$KV]
options=loglvl=all dom0_mem=min:1024M dom0_mem=max:2048M console=com1 com1=115200,8n1 noreboot=0
kernel=vmlinuz-$KV $ARGS console=hvc0
ramdisk=initramfs-$KV.img
C
cat /boot/efi/EFI/qubes/xen.cfg
efibootmgr -c -d /dev/vdb -p 1 -L "Qubes OS" -l '\EFI\qubes\xen.efi'
efibootmgr -v | grep -v '^ ' 
ls -la /boot/efi/EFI/qubes
