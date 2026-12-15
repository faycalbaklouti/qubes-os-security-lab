#!/bin/bash
# run02c.sh <tag> <control|attack>: who owns the xHCI next after sys-usb's MSI enable while MSI-X is in use.
# sys-usb (the attacker is root there) unbinds xhci_hcd and binds one MSI-X vector (entry 15); in attack mode
# it then sets and clears the MSI enable bit once. sys-usb shuts down, the administrator assigns the xHCI to
# the HVM qube next-owner with qvm-pci and starts it, and a USB tablet is plugged into the xHCI through L0 QMP.
# Control mode skips only the MSI enable toggle.
set -u
TAG=${1:?tag}; MODE=${2:?control or attack}
L=<lab>; D0=$L/d0; COM1=$L/vm/com1-boot.log; OUT=$L/logs/run02c-$TAG-$MODE.log
DEV=dom0:00_11.0
exec > >(tee -a "$OUT") 2>&1
qmp() { python3 $L/qmp_cmd.py "$1"; }
in_q() { timeout 120 $D0 "qvm-run --pass-io -u root $1 '$2'"; }
xen_msi() {
  echo "--- Xen state: $1 ---"
  timeout 120 $D0 'xl dmesg -c >/dev/null; xl debug-key M; xl debug-key Q; sleep 2; xl dmesg > /tmp/lab-m.txt; grep -E "0000:00:11.0" /tmp/lab-m.txt | head -3; irqs=$(grep -E "0000:00:11.0" /tmp/lab-m.txt | head -n 1 | sed -n "s/.*MSIs < \([0-9 ]*\)>.*/\1/p"); for q in $irqs; do grep -E "MSI(-X)? +$q vec" /tmp/lab-m.txt; done'
}
echo "=== run 02c ($TAG, $MODE): MSI enable while MSI-X is in use, then the xHCI goes to another qube ==="
echo "L0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
timeout 120 $D0 'echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; xl dmesg | grep -m1 "Xen version"; sha256sum /boot/xen-4.19.6.gz; xl info | grep -E "^xen_commandline"'
timeout 300 $D0 'qvm-check -q next-owner 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --property virt_mode=hvm --property netvm= --property memory=600 --property maxmem=600 next-owner; qvm-shutdown --wait --timeout 120 next-owner 2>/dev/null; qvm-check -q --running sys-usb || qvm-start sys-usb; xl list | grep -E "Domain-0|sys-usb|next-owner"; qvm-pci list | grep 00_11.0 | grep -v "any device"'
GBDF=$(in_q sys-usb "lspci -D -n -d 1033:0194 | cut -d\" \" -f1" | tr -d '\r\n')
echo "xHCI in sys-usb: $GBDF (MSI capability at 0x70, MSI-X capability at 0x90)"
timeout 120 $D0 'qvm-run --pass-io -u root sys-usb "cat > /root/msix-stale && chmod +x /root/msix-stale && sha256sum /root/msix-stale"' < $L/msix-stale
echo "=== 1. sys-usb unbinds xhci_hcd and binds one MSI-X vector (entry 15) ==="
in_q sys-usb "echo $GBDF > /sys/bus/pci/drivers/xhci_hcd/unbind && echo XHCI_UNBOUND; /root/msix-stale setup $GBDF 15"
xen_msi "sys-usb has MSI-X entry 15 bound"
START=$(stat -c %s "$COM1")
if [ "$MODE" = attack ]; then
  echo "=== 2. sys-usb sets the MSI enable bit while MSI-X is enabled, then clears it ==="
  in_q sys-usb "setpci -s ${GBDF#0000:} 72.w=0001:0001; lspci -vv -s ${GBDF#0000:} | grep -E \"MSI: |MSI-X: \""
  xen_msi "after the MSI enable"
  in_q sys-usb "setpci -s ${GBDF#0000:} 72.w=0000:0001; lspci -vv -s ${GBDF#0000:} | grep -E \"MSI: |MSI-X: \""
  xen_msi "after the MSI disable"
else
  echo "=== 2. (control) no MSI enable toggle ==="
fi
echo "=== 3. sys-usb shuts down; the administrator assigns the xHCI to next-owner and starts it ==="
timeout 600 $D0 "qvm-shutdown --wait --timeout 120 sys-usb; echo shutdown_rc=\$?; qvm-pci unassign --port sys-usb $DEV; echo unassign_rc=\$?; qvm-pci assign --required --port -o no-strict-reset=True next-owner $DEV; echo assign_rc=\$?; python3 /root/lab/assign.py"
xen_msi "nobody runs with the device"
ATT=$(stat -c %s "$COM1")
timeout 400 $D0 "qvm-start next-owner; echo start_rc=\$?; xl list | grep -E 'next-owner'"
sleep 20
NBDF=$(in_q next-owner "lspci -D -n -d 1033:0194 | cut -d\" \" -f1" | tr -d '\r\n')
echo "xHCI in next-owner: $NBDF"
in_q next-owner "lspci -k -s ${NBDF#0000:} | grep -E \"driver\"; grep -i xhci /proc/interrupts; lsusb"
xen_msi "next-owner owns the device"
echo "=== 4. a USB tablet is plugged into the xHCI (L0 QMP) ==="
N0=$(in_q next-owner "dmesg | grep -c \"Product: QEMU USB Tablet\"" | tr -d '\r\n')
qmp '{"execute":"device_add","arguments":{"driver":"usb-tablet","bus":"ptxhci.0","id":"tab02c"}}'
sleep 15
N1=$(in_q next-owner "dmesg | grep -c \"Product: QEMU USB Tablet\"" | tr -d '\r\n')
in_q next-owner "grep -i xhci /proc/interrupts; lsusb; dmesg | grep -i -E \"xhci|usb [0-9]-\" | tail -n 12"
echo "TABLET_SEEN_BY_NEXT_OWNER=$([ "${N1:-0}" -gt "${N0:-0}" ] && echo yes || echo no)"
qmp '{"execute":"device_del","arguments":{"id":"tab02c"}}'
sleep 3
echo "=== next-owner's device model (stub domain console), MSI-X lines ==="
timeout 60 $D0 'grep -a -i -E "msi|pirq|err" /var/log/xen/console/guest-next-owner-dm.log | tail -n 15'
echo "=== Xen console since sys-usb's MSI enable (attack) or since the shutdown (control) ==="
tail -c +$((START + 1)) "$COM1" | tr -cd '[:print:]\n' | grep -E "\(XEN\)" | grep -v -E "^\(XEN\)  (MSI|MSI-X|IOMMU) +[0-9]+ vec|^\(XEN\) 0000:00:(1f|04|02|01|00|03|10|12)|^\(XEN\) (MSI information|==== )" | head -40
echo "=== 5. restore: next-owner shuts down, the xHCI goes back to sys-usb ==="
timeout 600 $D0 "qvm-shutdown --wait --timeout 120 next-owner; qvm-pci unassign --port next-owner $DEV; qvm-pci assign --required --port -o no-strict-reset=True sys-usb $DEV; qvm-start sys-usb; echo restore_rc=\$?; python3 /root/lab/assign.py"
if [ "$(grep -c TABLET_SEEN_BY_NEXT_OWNER=yes "$OUT")" -gt 0 ]; then V=NEXT_OWNER_USB_WORKS; else V=NEXT_OWNER_USB_BROKEN; fi
echo "VERDICT: $V"
echo "RUN02C_DONE $(date -u +%FT%TZ)"
