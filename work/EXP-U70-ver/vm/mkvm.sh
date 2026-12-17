#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver
VM=$L/vm
H=$L/harness
cd "$VM"
[ -f lab_key ] || ssh-keygen -q -t ed25519 -N '' -C exp-u70-ver -f lab_key
sudo -n podman run --rm -v "$L:$L:Z" localhost/exp-u70-ver-kbuild bash -c "
set -euo pipefail
cd $H
gcc -O2 -Wall -Wextra -o ver_ioreq ver_ioreq.c -lxendevicemodel -lxenforeignmemory -lxenevtchn
gcc -O2 -Wall -Wextra -o ver_alloc ver_alloc.c
gcc -O2 -Wall -Wextra -o ver_immap ver_immap.c -lxendevicemodel -lxenforeignmemory
gcc -O2 -Wall -Wextra -o ver_gntdev_shift ver_gntdev_shift.c
rm -rf mod-stock mod-fixed
mkdir mod-stock mod-fixed
cp ver_probe.c Kbuild mod-stock/
cp ver_probe.c Kbuild mod-fixed/
make -s -C $L/build/out-stock M=$H/mod-stock modules
make -s -C $L/build/out-fixed M=$H/mod-fixed modules
"
sudo -n rm -rf rootfs
mkdir rootfs
cid=$(sudo -n podman create localhost/exp-u70-ver-rootfs)
sudo -n podman export "$cid" | sudo -n tar -x -C rootfs
sudo -n podman rm "$cid" > /dev/null
sudo -n install -m 0755 dom0-init.sh rootfs/sbin/ver-init
sudo -n install -d -m 0700 rootfs/root/.ssh
sudo -n install -m 0600 lab_key.pub rootfs/root/.ssh/authorized_keys
sudo -n install -m 0644 "$L/build/out-stock/arch/x86/boot/bzImage" rootfs/root/bzImage-guest
sudo -n install -m 0755 $H/ver_ioreq $H/ver_alloc $H/ver_immap $H/ver_gntdev_shift rootfs/root/
sudo -n install -m 0644 $H/mod-stock/ver_probe.ko rootfs/root/ver_probe-stock.ko
sudo -n install -m 0644 $H/mod-fixed/ver_probe.ko rootfs/root/ver_probe-fixed.ko
rm -rf initrd
mkdir -p initrd/bin initrd/proc initrd/sys initrd/dev
cp rootfs/usr/sbin/busybox initrd/bin/busybox
install -m 0755 guest-init.sh initrd/init
(cd initrd && find . | cpio -o -H newc --quiet | gzip -9) > guest-initrd.cpio.gz
sudo -n install -m 0644 guest-initrd.cpio.gz rootfs/root/
for mode in idle mmio; do
  printf 'name = "e2e-ver-%s"\ntype = "pvh"\nkernel = "/root/bzImage-guest"\nramdisk = "/root/guest-initrd.cpio.gz"\nextra = "console=hvc0 rdinit=/init loglevel=7 mode=%s"\nmemory = 256\nvcpus = 2\non_crash = "preserve"\n' "$mode" "$mode" | sudo -n tee rootfs/root/guest-$mode.cfg > /dev/null
done
gunzip -c rootfs/boot/xen-4.19.6.gz > xen-4.19.6-9.elf
cp "$L/build/out-stock/arch/x86/boot/bzImage" dom0-bzImage-stock
cp "$L/build/out-fixed/arch/x86/boot/bzImage" dom0-bzImage-fixed
rm -f rootfs.img
sudo -n mkfs.ext4 -q -F -L exp-u70-ver -d rootfs rootfs.img 4G
sudo -n chown "$(id -u):$(id -g)" rootfs.img
sha256sum xen-4.19.6-9.elf dom0-bzImage-stock dom0-bzImage-fixed guest-initrd.cpio.gz $H/mod-stock/ver_probe.ko $H/mod-fixed/ver_probe.ko
echo MKVM_VER_DONE
