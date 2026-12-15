set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p 22881 root@127.0.0.1"

echo "1. Installing stock staging tools into dom0..."
tar -C "$LANE/builds/dest-tools-stock" -cf - . | $SSH "tar -C / -xf - && ldconfig"

echo "2. Copying all 20 xen.gz builds, patched-tools, helper binaries, and XTF tests..."
$SSH "mkdir -p /boot/xen-builds /root/e2e/patched-tools /root/e2e/tests /root/e2e/xtf /root/e2e/guest"

for d in "$LANE"/builds/*-debug*; do
  bn=$(basename "$d")
  cat "$d/xen.gz" | $SSH "cat > /boot/xen-builds/${bn}.gz"
done

tar -C "$LANE/builds/patched-tools" -cf - . | $SSH "tar -C /root/e2e/patched-tools -xf -"
tar -C "$LANE/scripts/tests" -cf - . | $SSH "tar -C /root/e2e/tests -xf -"
tar -C "$LANE/xtf" --exclude='*.o' --exclude='*.d' -cf - \
  xtf-runner config tests/selftest tests/msr tests/cpuid \
  tests/xke2e-gnttab-eperm tests/xke2e-vpic-race tests/xke2e-vcpu-time-race | $SSH "tar -C /root/e2e/xtf -xf -"

echo "3. Building HVM guest bootable disk (/root/e2e/guest/hvm-guest.img) + systemd dom0 init + GRUB config inside VM..."
$SSH "bash -s" << 'DOM0EOF'
set -euo pipefail

KVER=$(uname -r)

# Create xke2e-dom0.service so Xen daemons + modules start automatically on every Xen boot
cat << 'SVCEOF' > /usr/local/sbin/xke2e-dom0-init.sh
#!/bin/bash
set -e
if [ ! -d /proc/xen ]; then
  exit 0
fi
mountpoint -q /proc/xen || mount -t xenfs xenfs /proc/xen || true
for m in xen-privcmd xen-evtchn xen-gntdev xen-gntalloc xen-pciback xen-netback; do
  modprobe "$m" 2>/dev/null || true
done
mkdir -p /var/run/xen /var/run/xenstored /var/log/xen /var/lib/xen/xenstore /run/xen /run/xenstored
rm -f /var/lib/xen/xenstore/tdb* /run/xenstored/* /var/run/xenstored/* 2>/dev/null || true
if ! pgrep -x xenstored >/dev/null 2>&1; then
  /usr/sbin/xenstored --pid-file /var/run/xenstored.pid
  sleep 0.5
fi
if [ -x /usr/lib/xen/bin/xen-init-dom0 ]; then
  /usr/lib/xen/bin/xen-init-dom0 || true
fi
xenstore-write /local/domain/0/name "Domain-0" 2>/dev/null || true
if ! pgrep -x xenconsoled >/dev/null 2>&1; then
  /usr/sbin/xenconsoled --pid-file /var/run/xenconsoled.pid
fi
SVCEOF
chmod +x /usr/local/sbin/xke2e-dom0-init.sh

cat << 'UNITEOF' > /etc/systemd/system/xke2e-dom0.service
[Unit]
Description=XK-e2e Xen Dom0 Initialization
After=local-fs.target systemd-modules-load.service
Before=ssh.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/xke2e-dom0-init.sh

[Install]
WantedBy=multi-user.target
UNITEOF

# Disable conflicting upstream xen units so ours runs cleanly and deterministically
systemctl disable xenstored.service xenconsoled.service xen-init-dom0.service xendomains.service xen-qemu-dom0-disk-backend.service 2>/dev/null || true
systemctl enable xke2e-dom0.service
# Also enable serial getty on hvc0 just in case
systemctl enable serial-getty@hvc0.service 2>/dev/null || true

# Build fast HVM Linux guest initramfs (/root/e2e/guest/guest-initrd.img)
GWORK=/tmp/ginitrd
rm -rf "$GWORK"
mkdir -p "$GWORK"/{bin,sbin,etc,proc,sys,dev,tmp,run,root,usr/bin,usr/sbin,lib,lib64,lib/x86_64-linux-gnu}
cp /usr/bin/busybox "$GWORK/bin/busybox"
for applet in sh ash cat echo ls mount umount mkdir sleep rm cp mv grep sed awk head tail dmesg insmod ip ping sha256sum dd wc cut tr uname; do
  ln -sf busybox "$GWORK/bin/$applet"
done
# Copy dynamic loader and required shared libs + binaries
cp -a /sbin/modprobe /bin/kmod "$GWORK/sbin/" 2>/dev/null || cp -L /usr/bin/kmod "$GWORK/bin/kmod"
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

# Copy kernel modules needed inside HVM guest (msr, e1000e + ptp/pps_core, xenfs, xen-evtchn, xen-gntdev, xen-gntalloc, xen-privcmd)
mkdir -p "$GWORK/lib/modules/$KVER"
cp -a /lib/modules/$KVER/modules.* "$GWORK/lib/modules/$KVER/"
for mod in msr e1000e ptp pps_core xenfs xen-evtchn xen-gntdev xen-gntalloc xen-privcmd; do
  for p in $(modprobe -S "$KVER" --show-depends "$mod" 2>/dev/null | awk '{print $2}'); do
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

# XenStore command daemon (survives xl save / xl restore!)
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
    xenstore-write data/seq "$(date +%s 2>/dev/null || echo done)" 2>/dev/null || true
  fi
  sleep 0.2
done
INITEOF
chmod +x "$GWORK/init"

( cd "$GWORK" && find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -1 > /root/e2e/guest/guest-initrd.img )
rm -rf "$GWORK"
ls -lh /root/e2e/guest/guest-initrd.img

# Build 128 MiB bootable MBR disk /root/e2e/guest/hvm-guest.img with GRUB2 i386-pc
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

# Configure dom0 /boot/xen.gz + /boot/xen_extra.cfg + /boot/grub/grub.cfg
cp /boot/xen-builds/stock-debugn.gz /boot/xen.gz
echo 'set xen_extra=""' > /boot/xen_extra.cfg
BOOT_UUID=$(blkid -s UUID -o value /dev/vda16)
cp /boot/grub/grub.cfg /boot/grub/grub.cfg.orig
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

echo "4. Shutting down provisioning VM cleanly to seal base-dom0.qcow2..."
$SSH "nohup sh -c 'sleep 1; poweroff' >/dev/null 2>&1 &" || true
for i in $(seq 1 30); do
  if [ -f "$VM/qemu-prov.pid" ] && ! kill -0 $(cat "$VM/qemu-prov.pid") 2>/dev/null; then
    break
  fi
  sleep 1
done
rm -f "$VM/qemu-prov.pid"
echo "base-dom0.qcow2 SEALED AND READY"
