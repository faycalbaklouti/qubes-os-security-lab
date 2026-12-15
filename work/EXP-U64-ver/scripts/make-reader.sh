#!/bin/bash
# EXP-U64-ver PCR reader disk for aws4: GRUB (BIOS) + host kernel + busybox
# initramfs that prints the SHA-256 PCR bank and the TPM event log to COM1.
set -euo pipefail
LAB=/srv/lanes/EXP-U64-ver-lab
cd $LAB
KVER=$(uname -r)
sudo rm -rf initrd-root mnt
mkdir -p initrd-root/{bin,sbin,usr/bin,usr/sbin,proc,sys,dev} mnt
cp /usr/bin/busybox initrd-root/bin/busybox
cat > initrd-root/init <<'EOF'
#!/bin/busybox sh
/bin/busybox --install -s
mount -t devtmpfs devtmpfs /dev
exec >/dev/ttyS0 2>&1 </dev/null
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t securityfs securityfs /sys/kernel/security
i=0
while [ ! -e /sys/class/tpm/tpm0/pcr-sha256/0 ] && [ $i -lt 100 ]; do sleep 0.1; i=$((i+1)); done
echo "READER tpm_wait=$i tpm_version_major=$(cat /sys/class/tpm/tpm0/tpm_version_major 2>&1)"
echo PCRDUMP-BEGIN
for n in $(seq 0 23); do echo "PCR-sha256-$n=$(cat /sys/class/tpm/tpm0/pcr-sha256/$n 2>&1)"; done
echo PCRDUMP-END
L=/sys/kernel/security/tpm0/binary_bios_measurements
if [ -r $L ]; then
	echo EVLOG-BEGIN
	od -An -tx1 -v $L
	echo EVLOG-END
else
	echo EVLOG-ABSENT
fi
sync
poweroff -f
EOF
chmod 755 initrd-root/init
sudo mknod initrd-root/dev/console c 5 1
(cd initrd-root && sudo find . | sudo cpio -o -H newc 2>/dev/null) | gzip -9 > initrd.gz
dd if=/dev/zero of=reader.img bs=1M count=64 status=none
printf 'label: dos\nstart=2048, type=83, bootable\n' | sfdisk -q reader.img
LOOP=$(sudo losetup -fP --show reader.img)
cleanup() { sudo umount $LAB/mnt 2>/dev/null || true; sudo losetup -d $LOOP 2>/dev/null || true; }
trap cleanup EXIT
sudo mkfs.ext2 -q -L u64ver ${LOOP}p1
sudo mount ${LOOP}p1 mnt
sudo mkdir -p mnt/boot/grub
sudo cp /boot/vmlinuz-$KVER mnt/boot/vmlinuz
sudo cp initrd.gz mnt/boot/initrd.gz
sudo tee mnt/boot/grub/grub.cfg >/dev/null <<'EOF'
serial --unit=0 --speed=115200
terminal_input serial
terminal_output serial
set timeout=0
menuentry 'u64ver-pcr-reader' {
	linux /boot/vmlinuz console=ttyS0,115200 panic=-1 rdinit=/init
	initrd /boot/initrd.gz
}
EOF
sudo grub-install --target=i386-pc --boot-directory=$LAB/mnt/boot --modules="part_msdos ext2 biosdisk serial linux normal" $LOOP
sync
cleanup
trap - EXIT
sha256sum reader.img initrd.gz
echo "kernel=$KVER $(sudo sha256sum /boot/vmlinuz-$KVER | cut -d' ' -f1)"
echo READER_OK
