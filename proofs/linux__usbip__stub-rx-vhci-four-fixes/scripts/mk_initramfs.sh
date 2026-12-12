#!/bin/bash
set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2
TAG="$1"  # unpatched or patched
KDIR="$LANE/kernels/$TAG"
KREL="$(cat "$KDIR/kernel.release")"
WORK="$LANE/initramfs-work-$TAG"

rm -rf "$WORK"
mkdir -p "$WORK"/{bin,sbin,usr/bin,usr/sbin,usr/local/bin,usr/share/hwdata,etc,proc,sys,dev,tmp,run,var,lib,lib64}
ln -sf /run "$WORK/var/run"

cp -a /usr/bin/busybox "$WORK/bin/busybox"
chmod +x "$WORK/bin/busybox"
for app in $("$WORK/bin/busybox" --list); do
  [ "$app" = "busybox" ] && continue
  ln -sf /bin/busybox "$WORK/bin/$app" 2>/dev/null || true
done

# Copy key host binaries + our freshly built c7e6e95444f8 usbip, usbipd, testusb, and static test helpers
cp -L /bin/bash "$WORK/bin/bash"
cp -L /bin/kmod "$WORK/bin/kmod"
for k in modprobe insmod rmmod lsmod depmod modinfo; do
  ln -sf /bin/kmod "$WORK/sbin/$k"
done
cp -L /usr/bin/taskset "$WORK/usr/bin/taskset"
cp -L /usr/bin/chrt "$WORK/usr/bin/chrt"

cp -a "$LANE/tools/usbip" "$WORK/usr/bin/usbip"
cp -a "$LANE/tools/usbipd" "$WORK/usr/sbin/usbipd"
ln -sf /usr/sbin/usbipd "$WORK/usr/bin/usbipd"
cp -a "$LANE/tools/testusb" "$WORK/usr/bin/testusb"
cp -a "$LANE/scripts/vport_agent" "$WORK/usr/local/bin/vport_agent"
cp -a "$LANE/scripts/e2e_usbip_tests" "$WORK/usr/local/bin/e2e_usbip_tests"

# Copy shared libraries required by non-static binaries
for bin in "$WORK/bin/bash" "$WORK/bin/kmod" "$WORK/usr/bin/taskset" "$WORK/usr/bin/chrt" \
           "$WORK/usr/bin/usbip" "$WORK/usr/sbin/usbipd" "$WORK/usr/bin/testusb"; do
  ldd "$bin" 2>/dev/null | awk '{for(i=1;i<=NF;i++) if ($i ~ /^\//) print $i}' | while read -r lib; do
    mkdir -p "$WORK$(dirname "$lib")"
    cp -L "$lib" "$WORK$lib"
  done
done

# Provide minimal usb.ids so usbip never warns about missing usb.ids
for ids in /var/lib/usbutils/usb.ids /usr/share/misc/usb.ids /usr/share/hwdata/usb.ids; do
  if [ -f "$ids" ]; then
    cp -L "$ids" "$WORK/usr/share/hwdata/usb.ids"
    mkdir -p "$WORK$(dirname "$ids")"
    cp -L "$ids" "$WORK$ids"
    break
  fi
done
if [ ! -f "$WORK/usr/share/hwdata/usb.ids" ]; then
  printf "0525  Netchip Technology, Inc.\n\ta4a0  Linux-USB \"Gadget Zero\"\n" > "$WORK/usr/share/hwdata/usb.ids"
fi

# Copy kernel modules (without build/source symlinks) and run depmod
mkdir -p "$WORK/lib/modules/$KREL"
cp -a "$KDIR/mods/lib/modules/$KREL/kernel" "$WORK/lib/modules/$KREL/"
cp -a "$KDIR/mods/lib/modules/$KREL"/modules.* "$WORK/lib/modules/$KREL/" 2>/dev/null || true
depmod -b "$WORK" "$KREL"

cat > "$WORK/init" << 'INITEOF'
#!/bin/sh
export PATH=/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
mkdir -p /dev/pts /dev/shm /sys/kernel/debug /sys/kernel/config /tmp /run
mount -t devpts devpts /dev/pts 2>/dev/null || true
mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null || true
mount -t configfs configfs /sys/kernel/config 2>/dev/null || true
mount -t tmpfs tmpfs /tmp
mount -t tmpfs tmpfs /run

echo "8 4 1 8" > /proc/sys/kernel/printk 2>/dev/null || true
echo 0 > /proc/sys/kernel/panic_on_oops 2>/dev/null || true
echo 0 > /proc/sys/kernel/panic_on_warn 2>/dev/null || true

ROLE="unknown"
for tok in $(cat /proc/cmdline); do
  case "$tok" in
    role=*) ROLE="${tok#role=}" ;;
  esac
done
hostname "usbip-$ROLE" 2>/dev/null || true

ip link set lo up
if ip link show eth0 >/dev/null 2>&1; then
  if [ "$ROLE" = "server" ]; then
    ip addr add 10.0.2.1/24 dev eth0
  elif [ "$ROLE" = "client" ]; then
    ip addr add 10.0.2.2/24 dev eth0
  fi
  ip link set eth0 up
fi

echo "=== VM_READY role=$ROLE kernel=$(uname -r) ===" > /dev/console
VPORT=$(ls /dev/vport*p1 2>/dev/null | head -n 1)
echo "Using vport: $VPORT" > /dev/console
exec /usr/local/bin/vport_agent "$VPORT"
INITEOF
chmod +x "$WORK/init"

(cd "$WORK" && find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -1 > "$KDIR/initramfs.cpio.gz")
rm -rf "$WORK"
ls -lh "$KDIR/initramfs.cpio.gz"
