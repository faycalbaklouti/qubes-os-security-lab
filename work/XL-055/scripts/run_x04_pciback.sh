#!/bin/bash
set -uo pipefail
NAME=${1:-x04-pciback}; PORT=${2:-22553}
R=/srv/qubes-lab/runs/completion-20261212/XL-055
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
SSH="ssh -i $KEY -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=3 -o ServerAliveCountMax=2 -p $PORT <email>"
OUT="$R/logs/x04-pciback-reach.log"
exec > >(tee "$OUT") 2>&1

cleanup() {
  cp "/tmp/xl055-vm/$NAME/serial.log" "$R/logs/x04-pciback-reach-serial.log" 2>/dev/null || true
  cp "/tmp/xl055-vm/$NAME/info" "$R/logs/x04-pciback-reach.info" 2>/dev/null || true
  /tmp/xl055-vm/stop.sh "$NAME" 2>/dev/null || true
}
trap cleanup EXIT

echo "=== X44-0147R-04 xen-pciback reachability check (xen44 release) utc=$(date -u +%FT%TZ) ==="
/tmp/xl055-vm/boot.sh "$NAME" release "$PORT" "iommu=force,verbose"

$SSH bash -s <<'REMOTE'
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(release|xen_version|xen_commandline|virt_caps|build_id)'
xl dmesg | grep -m1 'Xen version'

modprobe xen-pciback
for bdf in 0000:00:04.0 0000:00:05.0 0000:00:06.0; do
  xl pci-assignable-add "$bdf"
  echo "$bdf" > /sys/bus/pci/drivers/pciback/allow_interrupt_control
done

echo "=== Device PM / FLR / MSI / MSI-X capabilities ==="
for bdf in 00:04.0 00:05.0 00:06.0; do
  echo "--- $bdf ---"
  lspci -vv -s "$bdf" | grep -E 'Power Management|Status: D0|MSI:|MSI-X:|FLReset'
done

P=/tmp/pvpb
rm -rf "$P"
mkdir -p "$P"/{bin,sbin,lib,lib64,usr/bin,usr/lib,proc,sys,dev,etc,modules}
cp -L /lib64/ld-linux-x86-64.so.2 "$P/lib64/ld-linux-x86-64.so.2"
copy_bin() {
  local b=$(command -v "$1")
  cp -L "$b" "$P/bin/$(basename "$b")"
  ldd "$b" | awk '/=> \//{print $3} /^\//{print $1}' | while read -r lib; do
    mkdir -p "$P$(dirname "$lib")"
    cp -Ln "$lib" "$P$lib" 2>/dev/null || true
  done
}
for b in dash ls cat sleep mount insmod setpci lspci; do
  copy_bin "$b"
done
ln -sf /bin/dash "$P/bin/sh"
xzcat /lib/modules/$(uname -r)/kernel/drivers/pci/xen-pcifront.ko.xz > "$P/modules/xen-pcifront.ko"

cat > "$P/init" <<'INIT'
#!/bin/sh
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
insmod /modules/xen-pcifront.ko 2>&1 || true
sleep 2
echo "=== PV64 pcifront devices ==="
lspci -nn

echo "=== CASE 1 (permissive=0, allow_interrupt_control=1): PCI_COMMAND=0000 ==="
for d in 0000:00:00.0 0000:00:01.0 0000:00:02.0; do
  setpci -s "$d" 04.w=0007
  setpci -s "$d" 04.w=0000
  echo "guest after 04.w=0000 on $d -> reads $(setpci -s $d 04.w)"
done
echo "M_CMD0"
sleep 3

echo "=== CASE 2 (permissive=0, allow_interrupt_control=1): MSI-X MASKALL set & clear ==="
for d in 0000:00:00.0 0000:00:01.0 0000:00:02.0; do setpci -s "$d" 04.w=0007; done
setpci -s 0000:00:00.0 a2.w=4004
setpci -s 0000:00:01.0 92.w=400f
setpci -s 0000:00:02.0 72.w=4009
echo "M_MASKALL1"
sleep 2
setpci -s 0000:00:00.0 a2.w=0004
setpci -s 0000:00:01.0 92.w=000f
setpci -s 0000:00:02.0 72.w=0009
echo "M_MASKALL0"
sleep 2

echo "=== CASE 3 (permissive=0): PMCSR D3hot (0003) -> D0 (0000) ==="
setpci -s 0000:00:02.0 44.w=0003
echo "M_PM_D3"
sleep 2
setpci -s 0000:00:02.0 44.w=0000
echo "M_PM_D0"
sleep 2

echo "=== CASE 4 (permissive=0): PCIe FLR (a8.w=8000) on igb ==="
setpci -s 0000:00:02.0 a8.w=8000
echo "M_FLR_NOP"
sleep 2

echo "=== CASE 5 (permissive=1): PCIe FLR (a8.w=8000) on igb ==="
echo "M_WAIT_PERM"
sleep 3
setpci -s 0000:00:02.0 a8.w=8000
echo "M_FLR_PERM"
sleep 2
echo "PB_DONE"
sleep 20
INIT
chmod +x "$P/init"
(cd "$P" && find . | cpio -o -H newc --quiet | gzip -1 > /tmp/pvpb.cpio.gz)

cat > /tmp/pvpb.cfg <<'CFG'
name = "pvpb"
type = "pv"
vcpus = 2
memory = 256
kernel = "/boot/vmlinuz-6.12.122+deb13-amd64"
ramdisk = "/tmp/pvpb.cpio.gz"
cmdline = "console=hvc0 rdinit=/init quiet"
pci = [ "0000:00:04.0,permissive=0", "0000:00:05.0,permissive=0", "0000:00:06.0,permissive=0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG

for bdf in 00:04.0 00:05.0 00:06.0; do setpci -s "$bdf" 04.w=0006; done
rm -f /var/log/xen/console/guest-pvpb.log
xl create /tmp/pvpb.cfg
for bdf in 0000:00:04.0 0000:00:05.0 0000:00:06.0; do
  echo "$bdf" > /sys/bus/pci/drivers/pciback/allow_interrupt_control 2>/dev/null || true
done
echo "dom0 allow_interrupt_control=$(cat /sys/bus/pci/drivers/pciback/allow_interrupt_control | tr '\n' ' ') permissive=$(cat /sys/bus/pci/drivers/pciback/permissive | tr '\n' ' ')"

LOG=/var/log/xen/console/guest-pvpb.log
seen() { grep -q "$1" "$LOG" 2>/dev/null; }
wait_m() { for _ in $(seq 1 25); do seen "$1" && return 0; sleep 0.5; done; return 1; }
snap() {
  echo "[$1] HW: 04(CMD=$(setpci -s 00:04.0 04.w) MSIX=$(setpci -s 00:04.0 a2.w)) 05(CMD=$(setpci -s 00:05.0 04.w) MSIX=$(setpci -s 00:05.0 92.w)) 06(CMD=$(setpci -s 00:06.0 04.w) PM=$(setpci -s 00:06.0 44.w) MSIX=$(setpci -s 00:06.0 72.w))"
}

wait_m M_CMD0; sleep 0.5; snap "after CMD=0000 (permissive=0)"
wait_m M_MASKALL1; sleep 0.5; snap "after MASKALL=1 (permissive=0, allow_interrupt_control=1)"
wait_m M_MASKALL0; sleep 0.5; snap "after MASKALL=0 (permissive=0, allow_interrupt_control=1)"
wait_m M_PM_D3; sleep 0.5; snap "after PMCSR=D3hot (permissive=0)"
wait_m M_PM_D0; sleep 0.5; snap "after PMCSR=D0 (permissive=0)"
wait_m M_FLR_NOP; sleep 0.5; snap "after FLR a8=8000 (permissive=0)"
wait_m M_WAIT_PERM
echo "0000:00:06.0" > /sys/bus/pci/drivers/pciback/permissive
echo ">>> dom0 enabled permissive=1 on 0000:00:06.0"
wait_m M_FLR_PERM; sleep 0.5; snap "after FLR a8=8000 (permissive=1)"
wait_m PB_DONE

echo "=== guest console ==="
cat "$LOG"
echo "=== dom0 dmesg pciback ==="
dmesg | grep -i pciback | tail -n 20
xl destroy pvpb
echo "X04_PCIBACK_DONE"
REMOTE
