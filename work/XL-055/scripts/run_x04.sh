#!/bin/bash
set -uo pipefail
NAME=$1; BUILD=$2; PORT=$3; PREFIX=$4; DO_NORM=${5:-0}
R=/srv/qubes-lab/runs/completion-20261212/XL-055
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
SSH="ssh -i $KEY -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=3 -o ServerAliveCountMax=2 -p $PORT <email>"
SCP="scp -i $KEY -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -P $PORT"
QMP="/tmp/xl055-vm/$NAME/qmp.sock"
OUT="$R/logs/${PREFIX}.log"
exec > >(tee "$OUT") 2>&1

cleanup() {
  cp "/tmp/xl055-vm/$NAME/serial.log" "$R/logs/${PREFIX}-serial.log" 2>/dev/null || true
  cp "/tmp/xl055-vm/$NAME/info" "$R/logs/${PREFIX}.info" 2>/dev/null || true
  /tmp/xl055-vm/stop.sh "$NAME" 2>/dev/null || true
}
trap cleanup EXIT

echo "=== X44-0147R-04 $PREFIX (build=$BUILD port=$PORT) utc=$(date -u +%FT%TZ) ==="
/tmp/xl055-vm/boot.sh "$NAME" "$BUILD" "$PORT" "iommu=force,verbose"
$SCP /tmp/xl055-vm/mmio32.c /tmp/xl055-vm/x04_ctl.py <email>:/root/

# Step 1: Prepare HVM guest with xhci_pci driver + nec-usb-xhci (00:05.0) inside dom0
$SSH bash -s <<'REMOTE_PREP'
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(release|xen_version|xen_commandline|virt_caps|cc_compiler|build_id)'
xl dmesg | grep -m1 'Xen version'
gcc -O2 -Wall -o /root/mmio32 /root/mmio32.c
chmod +x /root/x04_ctl.py

modprobe xen-pciback
xl pci-assignable-add 0000:00:05.0
bar0_hex=$(setpci -s 00:05.0 10.l)
bar0_hi=$(setpci -s 00:05.0 14.l)
bar0_base=$(python3 -c "print(hex(((int('$bar0_hi',16)<<32) | (int('$bar0_hex',16) & ~0xf))))")
echo "00:05.0 BAR0=$bar0_base (MSIX table @ +0x3000, entry0 vector_ctrl @ +0x300c)"
echo "$bar0_base" > /tmp/xhci_bar0

# Build tiny HVM initramfs with xhci_pci + usbhid modules
R=/tmp/xhciroot
rm -rf "$R"
mkdir -p "$R"/{bin,sbin,lib,lib64,usr/bin,usr/lib,proc,sys,dev,etc,modules}
cp -L /lib64/ld-linux-x86-64.so.2 "$R/lib64/ld-linux-x86-64.so.2"
copy_bin() {
  local b=$(command -v "$1")
  cp -L "$b" "$R/bin/$(basename "$b")"
  ldd "$b" | awk '/=> \//{print $3} /^\//{print $1}' | while read -r lib; do
    mkdir -p "$R$(dirname "$lib")"
    cp -Ln "$lib" "$R$lib" 2>/dev/null || true
  done
}
for b in dash ls cat sleep mount insmod grep lspci setpci tr; do
  copy_bin "$b"
done
ln -sf /bin/dash "$R/bin/sh"

# Copy xhci-pci + usbcore dependency chain in load order
MODLIST=""
for mod in usb-common usbcore xhci-hcd xhci-pci hid usbhid; do
  p=$(modinfo -n "$mod" 2>/dev/null || true)
  if [ -n "$p" ] && [ -f "$p" ]; then
    base=$(basename "$p" .xz)
    xzcat "$p" > "$R/modules/$base"
    MODLIST="$MODLIST $base"
  fi
done
echo "Guest USB modules: $MODLIST"

cat > "$R/init" <<INIT
#!/bin/sh
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
for m in $MODLIST; do
  insmod /modules/\$m 2>&1 || true
done
sleep 2
echo "=== HVM XHCI READY ==="
grep -i xhci /proc/interrupts || true
echo "XHCI_READY"
while true; do
  sleep 2
  echo "INT_POLL: \$(grep -i xhci /proc/interrupts | tr '\n' ';')"
done
INIT
chmod +x "$R/init"
(cd "$R" && find . | cpio -o -H newc --quiet | gzip -1 > /tmp/hvm04.cpio.gz)

cat > /tmp/hvm04.cfg <<'CFG'
name = "hvm04"
type = "hvm"
vcpus = 2
memory = 512
kernel = "/boot/vmlinuz-6.12.122+deb13-amd64"
ramdisk = "/tmp/hvm04.cpio.gz"
cmdline = "console=ttyS0,115200n8 rdinit=/init quiet"
serial = "file:/tmp/hvm04-serial.log"
pci = [ "0000:00:05.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
REMOTE_PREP

# Helper to start hvm04 and wait until XHCI_READY + extract domid/irq/pirq
start_hvm04() {
  $SSH bash -s <<'REMOTE_START'
set -euo pipefail
xl destroy hvm04 2>/dev/null || true
rm -f /tmp/hvm04-serial.log
setpci -s 00:05.0 04.w=0006
xl create /tmp/hvm04.cfg
for i in $(seq 1 25); do
  grep -q "XHCI_READY" /tmp/hvm04-serial.log 2>/dev/null && break
  sleep 1
done
domid=$(xl domid hvm04)
echo "hvm04 domid=$domid"
grep -E "XHCI READY|xhci" /tmp/hvm04-serial.log | head -n 6
xl dmesg -c >/dev/null
xl debug-key Q; xl debug-key M; xl debug-key i; sleep 1
xl dmesg > /tmp/dmesg_init.txt
grep -E "0000:00:05\.0" /tmp/dmesg_init.txt | head -n 3
irqs=$(grep -E "0000:00:05\.0" /tmp/dmesg_init.txt | head -n 1 | sed -n 's/.*MSIs < \([0-9 ]*\)>.*/\1/p')
echo "00:05.0 IRQs: $irqs"
irq0=$(echo "$irqs" | awk '{print $1}')
grep -E "MSI-X +${irq0} " /tmp/dmesg_init.txt || true
grep -E "IRQ: *${irq0} " /tmp/dmesg_init.txt || true
pirq0=$(grep -E "IRQ: *${irq0} " /tmp/dmesg_init.txt | sed -n "s/.*d${domid}: *\([0-9]*\).*/\1/p" | head -n 1)
echo "PARSED domid=$domid irq0=$irq0 pirq0=$pirq0"
echo "$domid $irq0 $pirq0" > /tmp/x04_ids
REMOTE_START
}

if [ "$DO_NORM" = "1" ]; then
  echo "================================================================"
  echo "=== NORMAL-USE CHECK 1: xHCI MSI-X interrupt delivery via QMP ==="
  echo "================================================================"
  start_hvm04
  echo ">>> Hotplugging usb-tablet via QMP (expect normal MSI-X interrupts in guest)..."
  python3 /tmp/xl055-vm/qmp_cmd.py "$QMP" '{"execute":"device_add","arguments":{"driver":"usb-tablet","bus":"ptxhci.0","id":"tabnorm"}}'
  sleep 3
  $SSH "tail -n 3 /tmp/hvm04-serial.log"
  python3 /tmp/xl055-vm/qmp_cmd.py "$QMP" '{"execute":"device_del","arguments":{"id":"tabnorm"}}'
  sleep 2
  $SSH bash -s <<'REMOTE_N1'
set -euo pipefail
read domid irq0 pirq0 < /tmp/x04_ids
bar0=$(cat /tmp/xhci_bar0)
vctrl_addr=$(python3 -c "print(hex(int('$bar0',16) + 0x300c))")
echo "Before normal unmap (decode ON): CMD=$(setpci -s 00:05.0 04.w) MSIX=$(setpci -s 00:05.0 92.w) $(/root/mmio32 $vctrl_addr)"
xl dmesg -c >/dev/null
/root/x04_ctl.py unmap "$domid" "$pirq0"
echo "After normal unmap (decode ON): CMD=$(setpci -s 00:05.0 04.w) MSIX=$(setpci -s 00:05.0 92.w) $(/root/mmio32 $vctrl_addr)"
xl destroy hvm04
REMOTE_N1

  echo "================================================================"
  echo "=== NORMAL-USE CHECK 2: XSA-237 baseline (decode OFF, MASKALL=0) ==="
  echo "================================================================"
  start_hvm04
  $SSH bash -s <<'REMOTE_N2'
set -euo pipefail
read domid irq0 pirq0 < /tmp/x04_ids
bar0=$(cat /tmp/xhci_bar0)
vctrl_addr=$(python3 -c "print(hex(int('$bar0',16) + 0x300c))")
echo "Baseline before (MASKALL=0): CMD=$(setpci -s 00:05.0 04.w) MSIX=$(setpci -s 00:05.0 92.w) $(/root/mmio32 $vctrl_addr)"
setpci -s 00:05.0 04.w=0004
echo "Decode OFF: CMD=$(setpci -s 00:05.0 04.w)"
xl dmesg -c >/dev/null
/root/x04_ctl.py unmap "$domid" "$pirq0"
echo "--- xl dmesg (expect cannot mask/disable IRQ ... masking MSI-X) ---"
xl dmesg | grep -iE "cannot (mask|disable) IRQ|masking MSI-X" || true
setpci -s 00:05.0 04.w=0006
setpci -s 00:05.0 92.w=800f
echo "After trying to clear MASKALL (write 0x800f): readback MSIX=$(setpci -s 00:05.0 92.w) (0xc00f = host_maskall enforced!)"
xl destroy hvm04
# Reset MSIX control for next test (note: host_maskall is now latched in Xen for 00:05.0, so we must NOT use 00:05.0 after latching host_maskall!)
REMOTE_N2
  echo "NOTE: Normal-use check 2 ran on 00:05.0 and latched host_maskall=1 on 00:05.0; restarting clean VM for defect run!"
  exit 0
fi

echo "================================================================"
echo "=== X44-0147R-04 DEFECT TEST: MASKALL=1 (guest_maskall) + decode OFF ==="
echo "================================================================"
start_hvm04
$SSH bash -s <<'REMOTE_DEFECT'
set -euo pipefail
read domid irq0 pirq0 < /tmp/x04_ids
bar0=$(cat /tmp/xhci_bar0)
vctrl_addr=$(python3 -c "print(hex(int('$bar0',16) + 0x300c))")
echo "Step 1 initial: CMD=$(setpci -s 00:05.0 04.w) MSIX=$(setpci -s 00:05.0 92.w) $(/root/mmio32 $vctrl_addr)"

echo "Step 2: Set PCI_MSIX_FLAGS_MASKALL (0x4000 -> 0xc00f) so guest_maskall=1, host_maskall=0"
setpci -s 00:05.0 92.w=c00f
echo "After setting MASKALL: MSIX=$(setpci -s 00:05.0 92.w)"

echo "Step 3: Clear PCI_COMMAND_MEMORY (0x0004, memory_decoded=false)"
setpci -s 00:05.0 04.w=0004
echo "After clearing MEM decode: CMD=$(setpci -s 00:05.0 04.w)"

echo "Step 4: Unmap pirq=$pirq0 (exercises BOTH msi_set_mask_bit msi.c:363 via shutdown_msi_irq AND __pci_disable_msix msi.c:1142)"
xl dmesg -c >/dev/null
/root/x04_ctl.py unmap "$domid" "$pirq0"
echo "--- xl dmesg warnings after unmap (expect NONE!) ---"
W=$(xl dmesg | grep -iE "cannot (mask|disable) IRQ|masking MSI-X" || true)
echo "WARNINGS_COUNT=$(echo -n "$W" | grep -c . || true)"
[ -n "$W" ] && echo "$W"

echo "Step 5: Re-enable PCI_COMMAND_MEMORY (0x0006) and clear MASKALL (write 0x800f)"
setpci -s 00:05.0 04.w=0006
setpci -s 00:05.0 92.w=800f
MSIX_AFTER=$(setpci -s 00:05.0 92.w)
VCTRL_AFTER=$(/root/mmio32 "$vctrl_addr")
echo "After clearing MASKALL: CMD=$(setpci -s 00:05.0 04.w) MSIX=$MSIX_AFTER $VCTRL_AFTER"

xl dmesg -c >/dev/null
REMOTE_DEFECT

echo "Step 6: Trigger real hardware interrupt on freed MSI-X vector 0 via QMP device_add usb-tablet..."
python3 /tmp/xl055-vm/qmp_cmd.py "$QMP" '{"execute":"device_add","arguments":{"driver":"usb-tablet","bus":"ptxhci.0","id":"tab04"}}'
sleep 3
$SSH bash -s <<'REMOTE_AFTER'
set -euo pipefail
echo "--- xl dmesg after QMP usb-tablet hotplug (expect VT-d INTR-REMAP fault!) ---"
xl dmesg | grep -iE "VT-D|DMAR|INTR-REMAP|fault|0000:00:05|IRQ|spurious" | tail -n 30
xl debug-key M; sleep 1
xl dmesg | grep -E "0000:00:05\.0|MSI-X" | tail -n 20
xl destroy hvm04
REMOTE_AFTER
python3 /tmp/xl055-vm/qmp_cmd.py "$QMP" '{"execute":"device_del","arguments":{"id":"tab04"}}' >/dev/null 2>&1 || true
echo "X04_DEFECT_RUN_DONE"
