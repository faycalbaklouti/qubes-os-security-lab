#!/bin/bash
# dm-run.sh <tag> <03|04|05>: one device-model hypercall with bad arguments, issued by the probe in
# sys-net's stub domain against sys-net and its MSI-only AHCI (dom0 BDF 00:12.0, devfn 0x90)
set -u
TAG=${1:?tag}; T=${2:?test}
L=<lab>; D0=$L/d0; COM1=$L/vm/com1-boot.log; OUT=$L/logs/dm$T-$TAG.log
QUBE=sys-net; DEV=00:12.0
[ "$T" = 04u ] && { QUBE=sys-usb; DEV=00:11.0; }
exec > >(tee -a "$OUT") 2>&1
dm() { timeout 60 $D0 "bash /root/lab/dmcmd.sh $QUBE-dm $*"; }
echo "=== dm $T ($TAG): probe in $QUBE's stub domain, target $QUBE, device $DEV ==="
echo "L0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
timeout 120 $D0 'echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; xl dmesg | grep -m1 "Xen version"; sha256sum /boot/xen-4.19.6.gz /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs; xl info | grep -E "^xen_commandline"; xl list'
timeout 120 $D0 "qvm-pci list | grep -E '${DEV/:/_}' | grep -v 'any device'; lspci -vv -s $DEV | grep -E 'MSI|Interrupt:'"
TGT=$(timeout 30 $D0 "xl domid $QUBE" | tr -d '\r\n')
echo "target $QUBE = d$TGT, its device model = d$(timeout 30 $D0 "xl domid $QUBE-dm" | tr -d '\r\n')"
echo "--- probe check: an unmap of a pirq that does not exist ---"
dm "unmap $TGT 9999"
START=$(stat -c %s "$COM1")
case $T in
03)
  echo "--- 03: PHYSDEVOP_map_pirq MAP_PIRQ_TYPE_MULTI_MSI on 00:12.0 with explicit pirq 30 and a count of 0 ---"
  dm "map $TGT 4 30 0 0x90 0" ;;
04)
  GSI=$(timeout 30 $D0 'cat /sys/bus/pci/devices/0000:00:12.0/irq' | tr -d '\r\n')
  PIRQ=$(timeout 60 $D0 "xl dmesg -c >/dev/null; xl debug-key i; sleep 2; xl dmesg | grep -E 'IRQ: +$GSI ' | sed -n 's/.*d$TGT: *\([0-9]*\).*/\1/p' | head -n 1" | tr -d '\r\n')
  GDEV=$(timeout 60 $D0 "qvm-run --pass-io -u root sys-net 'lspci -n -d 8086:2922 | cut -c4-5'" | tr -d '\r\n')
  echo "--- 04: GSI $GSI is pirq $PIRQ of sys-net; the AHCI is in guest slot 0x$GDEV ---"
  dm "unbindpci $TGT $PIRQ 0 0x$GDEV 0"
  echo "--- 04: XEN_DOMCTL_bind_pt_irq PT_IRQ_TYPE_MSI, unmasked, on that GSI pirq ---"
  dm "bindmsi $TGT $PIRQ 0x30 0x10000 0" ;;
04u)
  GSI=$(timeout 30 $D0 'cat /sys/bus/pci/devices/0000:00:11.0/irq' | tr -d '\r\n')
  GBDF=$(timeout 60 $D0 "qvm-run --pass-io -u root sys-usb 'lspci -D -n -d 1033:0194 | cut -d\" \" -f1'" | tr -d '\r\n')
  GSLOT=$(( 16#$(cut -d: -f3 <<<"$GBDF" | cut -d. -f1) ))
  irq_line() { timeout 60 $D0 "xl dmesg -c >/dev/null; xl debug-key i; sleep 2; xl dmesg | grep -E 'IRQ: +$GSI '"; }
  echo "--- 04: the xHCI's INTx line is GSI $GSI, in sys-usb at $GBDF (slot $GSLOT); who has the line bound ---"
  irq_line
  echo "--- 04: the device's decode bits are cleared (written by sys-usb through its device model, which could write the same value itself); pciback then drops its shared handler ---"
  timeout 120 $D0 "qvm-run --pass-io -u root sys-usb 'echo $GBDF > /sys/bus/pci/drivers/xhci_hcd/unbind; setpci -s ${GBDF#0000:} COMMAND=0000; lspci -vv -s ${GBDF#0000:} | grep -E \"Control:\"'"
  irq_line
  echo "--- 04: the stub domain removes sys-usb's INTx binding of that pirq ---"
  dm "unbindpci $TGT $GSI 0 $GSLOT 0"
  irq_line
  echo "--- 04: XEN_DOMCTL_bind_pt_irq PT_IRQ_TYPE_MSI, unmasked, on sys-usb's pirq $GSI (libxl maps the GSI of an assigned device as the pirq of the same number) ---"
  START=$(stat -c %s "$COM1")
  dm "bindmsi $TGT $GSI 0x30 0x10000 0" ;;
05)
  echo "--- 05: map an MSI pirq on 00:12.0 (no MSI-X), then bind it as MSI with a table address ---"
  R=$(dm "map $TGT 0 -1 0 0x90 1"); echo "$R"
  Q=$(sed -n 's/.* pirq=\(-\{0,1\}[0-9]*\).*/\1/p' <<<"$R")
  dm "bindmsi $TGT $Q 0x30 0 0xf0000000" ;;
esac
sleep 15
NEW=$(tail -c +$((START + 1)) "$COM1" | tr -cd '[:print:]\n')
if grep -q -E "Panic on CPU|FATAL PAGE FAULT|GENERAL PROTECTION FAULT|Assertion .* failed" <<<"$NEW"; then VERDICT=CRASH_OBSERVED; else VERDICT=NO_CRASH; fi
echo "=== Xen console since the call ==="
grep -E "\(XEN\)" <<<"$NEW" | head -90
if [ $VERDICT = NO_CRASH ]; then
  echo "=== afterwards: host, sys-net and its stub domain still run ==="
  timeout 90 $D0 "xl list; qvm-run --pass-io -u root sys-net 'uptime; ip -br link' 2>&1 | tail -5"
fi
echo "VERDICT: $VERDICT"
