#!/bin/bash
set -euo pipefail
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r)"
grep -q xenconsoled /usr/local/sbin/xke2e-boot-xenstored.sh || \
  echo 'pgrep -x xenconsoled >/dev/null || /usr/sbin/xenconsoled --log=none --pid-file=/run/xenconsoled.pid' >> /usr/local/sbin/xke2e-boot-xenstored.sh
/usr/local/sbin/xke2e-boot-xenstored.sh || true
pgrep -x xenconsoled >/dev/null || /usr/sbin/xenconsoled --log=none --pid-file=/run/xenconsoled.pid
xl info | grep -E "xen_version|xen_extra|virt_caps|xen_commandline"
ls -la /usr/share/seabios/bios-256k.bin /usr/lib/xen/boot/hvmloader /usr/lib/xen/bin/qemu-system-i386
for dev in 00:04.0 00:05.0 00:06.0; do
  echo "--- $dev ---"
  lspci -vvv -s "$dev" | grep -E "^00:|MSI|Region" || true
done

KVER=$(uname -r)
G=/tmp/ginit
rm -rf "$G" && mkdir -p "$G"/{bin,sbin,etc,proc,sys,dev,usr/bin,usr/sbin,tmp,lib/modules/flat}
cp /usr/bin/busybox "$G/bin/busybox"
for cmd in sh ls cat echo mount mkdir sleep grep awk sed cut tr head tail ip dmesg insmod poweroff sync wc seq ping; do
  ln -sf busybox "$G/bin/$cmd"
done
for bin in /usr/bin/lspci /usr/bin/setpci; do
  [ -x "$bin" ] || continue
  cp "$bin" "$G/usr/bin/"
  for lib in $(ldd "$bin" | awk '/=>/ {print $3} /^\t\// {print $1}'); do
    [ -f "$lib" ] || continue
    mkdir -p "$G$(dirname "$lib")"
    cp -n "$lib" "$G$lib" 2>/dev/null || true
  done
done
for m in pps_core ptp e1000e xen-pcifront xen-privcmd; do
  mp=$(modinfo -n "$m" 2>/dev/null || true)
  [ -n "$mp" ] && [ -f "$mp" ] || continue
  base=$(basename "$mp")
  case "$mp" in
    *.zst) zstd -dq -c "$mp" > "$G/lib/modules/flat/${base%.zst}" ;;
    *.xz)  xz -dc "$mp" > "$G/lib/modules/flat/${base%.xz}" ;;
    *)     cp "$mp" "$G/lib/modules/flat/$base" ;;
  esac
done
cat > "$G/init" <<'INIT'
#!/bin/sh
export PATH=/usr/bin:/usr/sbin:/bin:/sbin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev 2>/dev/null || true
echo "=== GUEST INIT OK (uname=$(uname -r)) ==="
for ko in xen-pcifront.ko xen-privcmd.ko pps_core.ko ptp.ko e1000e.ko; do
  [ -f "/lib/modules/flat/$ko" ] && insmod "/lib/modules/flat/$ko" 2>&1 || true
done
sleep 1
lspci -nn 2>/dev/null || ls /sys/bus/pci/devices/
if grep -q "u39_action=net_smoke" /proc/cmdline; then
  IFACE=$(ls /sys/class/net | grep -v "^lo$" | head -n 1)
  if [ -n "$IFACE" ]; then
    ip link set "$IFACE" up || true
    ip addr add 10.0.2.15/24 dev "$IFACE" || true
    sleep 1
    ping -c 3 -W 1 10.0.2.2 2>&1 || true
    grep -iE "$IFACE|e1000e|msi" /proc/interrupts 2>/dev/null || true
    echo "GUEST_NET_SMOKE_DONE iface=$IFACE"
  else
    echo "GUEST_NET_SMOKE_NO_IFACE"
  fi
  echo o > /proc/sysrq-trigger 2>/dev/null || poweroff -f
fi
while true; do sleep 60; done
INIT
chmod +x "$G/init"
mkdir -p /root/u39
(cd "$G" && find . | cpio -o -H newc 2>/dev/null | gzip -1 > /root/u39/guest-initrd.gz)
rm -rf "$G"
ls -la /root/u39/guest-initrd.gz

modprobe xen-pciback || true
xl pci-assignable-add 0000:00:04.0 || true
cat > /tmp/hvm-linux.cfg <<'CFG'
name = "prep-hvm-linux"
type = "hvm"
vcpus = 2
memory = 512
bios_path_override = "/usr/share/seabios/bios-256k.bin"
kernel = "/boot/vmlinuz"
ramdisk = "/root/u39/guest-initrd.gz"
cmdline = "console=ttyS0 rdinit=/init u39_action=net_smoke"
pci = [ "0000:00:04.0" ]
serial = "pty"
on_crash = "destroy"
CFG
timeout 90 xl create -c /tmp/hvm-linux.cfg </dev/null 2>&1 | grep -aE "GUEST|packets|e1000e|eth|PCI-MSI|Parsing|error|fail" | tail -n 20 || echo "hvm-linux rc=$?"
xl destroy prep-hvm-linux 2>/dev/null || true
xl pci-assignable-remove -r 0000:00:04.0 2>/dev/null || true
xl list
echo PREP_DOM0_DONE
