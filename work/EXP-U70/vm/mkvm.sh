#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
VM=$L/vm
H=$L/harness
KOUT=${KOUT:-$L/build/out-tip}
TAG=${TAG:-tip}
cd "$VM"
echo "mkvm start $(date -u +%FT%TZ) kernel=$KOUT tag=$TAG"
[ -f lab_key ] || ssh-keygen -q -t ed25519 -N '' -C exp-u70-lab -f lab_key
sudo -n podman run --rm -v "$L:$L:Z" localhost/exp-u70-kbuild bash -c "
set -e
cd $H
gcc -O2 -Wall -Wextra -o pvioreq pvioreq.c -lxendevicemodel -lxenforeignmemory -lxenevtchn
gcc -O2 -Wall -Wextra -pthread -o evtfd_stress evtfd_stress.c
gcc -O2 -Wall -Wextra -o gntshare gntshare.c
gcc -O2 -Wall -Wextra -static -pthread -o dmabuf_test dmabuf_test.c
make -s -C $KOUT M=$H modules
ldd /usr/sbin/busybox || true
"
sudo -n rm -rf rootfs
mkdir rootfs
cid=$(sudo -n podman create localhost/exp-u70-rootfs)
sudo -n podman export "$cid" | sudo -n tar -x -C rootfs
sudo -n podman rm "$cid" > /dev/null
sudo -n install -m 0755 dom0-init.sh rootfs/sbin/exp-init
sudo -n install -d -m 0700 rootfs/root/.ssh
sudo -n install -m 0600 lab_key.pub rootfs/root/.ssh/authorized_keys
sudo -n install -m 0644 "$KOUT/arch/x86/boot/bzImage" rootfs/root/bzImage
sudo -n install -m 0755 $H/pvioreq $H/evtfd_stress $H/gntshare rootfs/root/
sudo -n install -m 0644 $H/pvremap_probe.ko rootfs/root/
rm -rf initrd
mkdir -p initrd/bin initrd/proc initrd/sys initrd/dev
cp rootfs/usr/sbin/busybox initrd/bin/busybox
install -m 0755 guest-init.sh initrd/init
install -m 0755 $H/dmabuf_test initrd/dmabuf_test
(cd initrd && find . | cpio -o -H newc --quiet | gzip -9) > guest-initrd.cpio.gz
sudo -n install -m 0644 guest-initrd.cpio.gz rootfs/root/
for mode in idle mmio dmabuf; do
  printf 'name = "e2e-exp-u70-%s"\ntype = "pvh"\nkernel = "/root/bzImage"\nramdisk = "/root/guest-initrd.cpio.gz"\nextra = "console=hvc0 rdinit=/init loglevel=7 mode=%s"\nmemory = 256\nvcpus = 2\non_crash = "preserve"\n' "$mode" "$mode" | sudo -n tee rootfs/root/guest-$mode.cfg > /dev/null
done
gunzip -c rootfs/boot/xen-4.19.6.gz > xen-4.19.6-9.elf
cp "$KOUT/arch/x86/boot/bzImage" "dom0-bzImage-$TAG"
rm -f rootfs.img
sudo -n mkfs.ext4 -q -F -L exp-u70-root -d rootfs rootfs.img 4G
sudo -n chown "$(id -u):$(id -g)" rootfs.img
sha256sum xen-4.19.6-9.elf "dom0-bzImage-$TAG" guest-initrd.cpio.gz $H/pvremap_probe.ko $H/pvioreq
echo MKVM_DONE
