set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p 22881 root@127.0.0.1"

$SSH "bash -s" << 'DOM0EOF'
set -euo pipefail
KVER=$(uname -r)

GWORK=/tmp/ginitrd
rm -rf "$GWORK"
mkdir -p "$GWORK"/{bin,sbin,etc,proc,sys,dev,tmp,run,root,usr/bin,usr/sbin,lib,lib64,lib/x86_64-linux-gnu}
cp /usr/bin/busybox "$GWORK/bin/busybox"
for applet in sh ash cat echo ls mount umount mkdir sleep rm cp mv grep sed awk head tail dmesg insmod ip ping sha256sum dd wc cut tr uname date; do
  ln -sf busybox "$GWORK/bin/$applet"
done
cp -L /usr/bin/kmod "$GWORK/bin/kmod"
ln -sf /bin/kmod "$GWORK/sbin/modprobe"
ln -sf /bin/kmod "$GWORK/sbin/depmod"

for bin in /bin/kmod /usr/bin/busybox /usr/bin/xenstore /usr/bin/xenstore-read /usr/bin/xenstore-write /usr/bin/xenstore-rm /usr/bin/xenstore-ls \
           /usr/bin/vchan-socket-proxy /root/e2e/patched-tools/vchan-socket-proxy \
           /root/e2e/tests/mtrr_dump /root/e2e/tests/msix_guest_race; do
  if [ -e "$bin" ]; then
    mkdir -p "$GWORK$(dirname "$bin")"
    cp -aL "$bin" "$GWORK$bin"
    for lib in $(ldd "$bin" 2>/dev/null | awk '/=> \// {print $3} /^\t\// {print $1}'); do
      mkdir -p "$GWORK$(dirname "$lib")"
      cp -nL "$lib" "$GWORK$lib" 2>/dev/null || true
    done
  fi
done

mkdir -p "$GWORK/lib/modules/$KVER"
cp -a /lib/modules/$KVER/modules.* "$GWORK/lib/modules/$KVER/"
for mod in msr e1000e xenfs xen-evtchn xen-gntdev xen-gntalloc xen-privcmd; do
  for p in $(modprobe -S "$KVER" --show-depends "$mod" 2>/dev/null | awk '/^insmod / {print $2}'); do
    rel="${p#/lib/modules/$KVER/}"
    mkdir -p "$GWORK/lib/modules/$KVER/$(dirname "$rel")"
    cp -a "$p" "$GWORK/lib/modules/$KVER/$rel"
  done
done
depmod -b "$GWORK" "$KVER"

cat << 'INITEOF' > "$GWORK/init"
#!/bin/sh
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
mkdir -p /dev/pts /dev/cpu/0 /proc/xen /tmp /run
mount -t devpts devpts /dev/pts 2>/dev/null || true

modprobe msr 2>/dev/null || true
modprobe xenfs 2>/dev/null || true
mount -t xenfs xenfs /proc/xen 2>/dev/null || true
modprobe xen-privcmd 2>/dev/null || true
modprobe xen-evtchn 2>/dev/null || true
modprobe xen-gntdev 2>/dev/null || true
modprobe xen-gntalloc 2>/dev/null || true

exec >/dev/ttyS0 2>&1 </dev/ttyS0
echo "=== XKE2E_HVM_GUEST_READY uname=$(uname -r) cpus=$(grep -c '^processor' /proc/cpuinfo) ==="
/root/e2e/tests/mtrr_dump || true
echo "--- /proc/mtrr ---"
cat /proc/mtrr || true

xenstore-write data/guest_ready "1" 2>/dev/null || true

while true; do
  cmd=$(xenstore-read data/cmd 2>/dev/null || true)
  if [ -n "$cmd" ]; then
    xenstore-rm data/cmd 2>/dev/null || true
    echo "[guest-rpc] running: $cmd"
    ( eval "$cmd" ) >/tmp/rpc.out 2>&1
    rc=$?
    cat /tmp/rpc.out
    echo "EXIT_RC=$rc" >> /tmp/rpc.out
    xenstore-write data/out "$(cat /tmp/rpc.out)" 2>/dev/null || true
    xenstore-write data/done "1" 2>/dev/null || true
  fi
  sleep 0.2
done
INITEOF
chmod +x "$GWORK/init"

( cd "$GWORK" && find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -1 > /root/e2e/guest/guest-initrd.img )
rm -rf "$GWORK"
ls -lh /root/e2e/guest/guest-initrd.img

IMG=/root/e2e/guest/hvm-guest.img
rm -f "$IMG"
truncate -s 128M "$IMG"
parted -s "$IMG" mklabel msdos mkpart primary ext4 1MiB 100% set 1 boot on
LOOP=$(losetup --find --show --partscan "$IMG")
mkfs.ext4 -q -F "${LOOP}p1"
MNT=/tmp/gmnt
mkdir -p "$MNT"
mount "${LOOP}p1" "$MNT"
mkdir -p "$MNT/boot/grub"
cp "/boot/vmlinuz-$KVER" "$MNT/boot/vmlinuz"
cp /root/e2e/guest/guest-initrd.img "$MNT/boot/initrd.img"
grub-install --target=i386-pc --boot-directory="$MNT/boot" --modules="part_msdos ext2 normal linux" "$LOOP"
cat << 'GCFGEOF' > "$MNT/boot/grub/grub.cfg"
set timeout=0
set default=0
menuentry 'HVM Guest' {
    linux /boot/vmlinuz console=ttyS0,115200n8 earlyprintk=serial,ttyS0,115200 iomem=relaxed quiet
    initrd /boot/initrd.img
}
GCFGEOF
umount "$MNT"
losetup -d "$LOOP"
ls -lh "$IMG"

cp /boot/xen-builds/stock-debugn.gz /boot/xen.gz
echo 'set xen_extra=""' > /boot/xen_extra.cfg
BOOT_UUID=$(blkid -s UUID -o value /dev/vda16)
cp -n /boot/grub/grub.cfg /boot/grub/grub.cfg.orig || true
cat << GRUBEOF > /boot/grub/grub.cfg
serial --unit=0 --speed=115200
terminal_input serial console
terminal_output serial console
set timeout=0
set default=0

insmod part_gpt
insmod ext2
insmod gzio
insmod multiboot2
search --no-floppy --fs-uuid --set=root ${BOOT_UUID}
if [ -f /xen_extra.cfg ]; then
    source /xen_extra.cfg
fi

menuentry 'Xen 4.23-unstable Dom0' {
    multiboot2 /xen.gz dom0_mem=2048M,max:2048M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot \$xen_extra
    module2 /vmlinuz-$KVER root=LABEL=cloudimg-rootfs rw console=hvc0 earlyprintk=xen
    module2 --nounzip /initrd.img-$KVER
}
GRUBEOF
sync
echo "DOM0 GOLDEN PROVISIONING COMPLETE"
DOM0EOF

$SSH "nohup sh -c 'sleep 1; poweroff' >/dev/null 2>&1 &" || true
for i in $(seq 1 30); do
  if [ -f "$VM/qemu-prov.pid" ] && ! kill -0 $(cat "$VM/qemu-prov.pid") 2>/dev/null; then
    break
  fi
  sleep 1
done
rm -f "$VM/qemu-prov.pid"
echo "base-dom0.qcow2 SEALED AND READY"
