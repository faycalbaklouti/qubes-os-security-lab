#!/bin/bash
set -euo pipefail
W=/srv/e2e/EXP-U69
LB=$W/lab2
K=$W/build/linux
O=$W/build/out
cd $LB
echo "mkvm start $(date -u +%FT%TZ)"
[ -f lab_key ] || ssh-keygen -q -t ed25519 -N '' -C exp-u69-lab -f lab_key
rm -rf nbsrc && mkdir -p nbsrc
for v in widen fixwiden fix fix05; do cp -a $W/nb/$v nbsrc/$v; done
sudo -n podman run --rm -v $W:$W:Z localhost/exp-u69-kbuild bash -c "
set -e
cd $LB/harness
gcc -O2 -Wall -Wextra -static -o udpburst udpburst.c
for v in widen fixwiden fix fix05; do make -s -C $K O=$O M=$LB/nbsrc/\$v modules; done
make -s -C $K O=$W/build/out-guest M=$LB/harness/nf_badtx modules
"
sudo -n rm -rf rootfs
mkdir rootfs
cid=$(sudo -n podman create localhost/exp-u69-rootfs)
sudo -n podman export "$cid" | sudo -n tar -x -C rootfs
sudo -n podman rm "$cid" > /dev/null
sudo -n install -m 0755 dom0-init.sh rootfs/sbin/exp-init
sudo -n install -m 0755 vif-u69 rootfs/etc/xen/scripts/vif-u69
sudo -n install -d -m 0700 rootfs/root/.ssh
sudo -n install -m 0600 lab_key.pub rootfs/root/.ssh/authorized_keys
sudo -n install -m 0644 $O/arch/x86/boot/bzImage rootfs/root/bzImage
sudo -n install -m 0644 $W/build/out-guest/arch/x86/boot/bzImage rootfs/root/bzImage-guest
sudo -n install -d rootfs/root/nb rootfs/root/logs
sudo -n install -m 0644 $O/drivers/net/xen-netback/xen-netback.ko rootfs/root/nb/stock.ko
for v in widen fixwiden fix fix05; do sudo -n install -m 0644 nbsrc/$v/xen-netback.ko rootfs/root/nb/$v.ko; done
sudo -n install -m 0755 zc-race.sh rootfs/root/zc-race.sh
sudo -n install -m 0755 badtx-test.sh rootfs/root/badtx-test.sh
sudo -n install -m 0644 udpflood.py rootfs/root/udpflood.py
sudo -n cp -a $W/build/staging/lib/modules rootfs/usr/lib/
ls -la rootfs/lib rootfs/usr/lib/modules
rm -rf initrd && mkdir -p initrd/bin initrd/proc initrd/sys initrd/dev
cp rootfs/usr/sbin/busybox initrd/bin/busybox
install -m 0755 guest-init.sh initrd/init
install -m 0755 harness/udpburst initrd/udpburst
install -m 0644 harness/nf_badtx/nf_badtx.ko initrd/nf_badtx.ko
(cd initrd && find . | cpio -o -H newc --quiet | gzip -9) > guest-initrd.cpio.gz
sudo -n install -m 0644 guest-initrd.cpio.gz rootfs/root/
gunzip -c rootfs/boot/xen-4.19.6.gz > xen-4.19.6-9.elf
cp $O/arch/x86/boot/bzImage dom0-bzImage
rm -f rootfs.img
sudo -n mkfs.ext4 -q -F -L exp-u69-root -d rootfs rootfs.img 6G
sudo -n chown "$(id -u):$(id -g)" rootfs.img
sha256sum xen-4.19.6-9.elf dom0-bzImage $W/build/out-guest/arch/x86/boot/bzImage guest-initrd.cpio.gz harness/udpburst harness/nf_badtx/nf_badtx.ko
modinfo -F vermagic harness/nf_badtx/nf_badtx.ko
sudo -n sh -c 'sha256sum rootfs/root/nb/*.ko; modinfo -F vermagic rootfs/root/nb/*.ko'
echo MKVM_DONE
