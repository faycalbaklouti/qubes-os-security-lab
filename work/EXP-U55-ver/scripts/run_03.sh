#!/bin/bash
# EXP-U55-ver run 03: does the stale entry survive when sys-usb unbinds its only vector before the detach?
set -u
L=/srv/e2e/u55v; D0=$L/d0; OUT=$L/logs/run03.log
DEV=0000:00:11.0; GBDF=0000:00:06.0; STALE=15
exec > >(tee -a "$OUT") 2>&1

qmp() { python3 $L/qmp_cmd.py "$1"; }
in_usb() { timeout 120 $D0 "qvm-run --pass-io -u root sys-usb '$1'"; }
dom0_usb_log() {
  timeout 60 $D0 "echo \"dom0 xhci interrupts: \$(grep -E 'xhci' /proc/interrupts | tr -s ' ' | cut -c1-160)\"; dmesg | grep -E 'usb [0-9]+-[0-9]+: Product|USB disconnect' | tail -n ${1:-3}"
}
xen_state() {
  echo "--- Xen state: $1 ---"
  timeout 120 $D0 'xl dmesg -c >/dev/null; xl debug-key Q; xl debug-key M; xl debug-key i; sleep 2; xl dmesg > /tmp/u55v-keys.txt
    line=$(grep -E "0000:00:11.0" /tmp/u55v-keys.txt | head -n 1); echo "$line"
    irqs=$(echo "$line" | sed -n "s/.*MSIs < \([0-9 ]*\)>.*/\1/p")
    for q in $irqs; do grep -E "MSI-X +$q vec" /tmp/u55v-keys.txt; grep -E "IRQ: *$q vec" /tmp/u55v-keys.txt | cut -c1-170; done'
}

echo "=== EXP-U55-ver run 03: sys-usb binds one vector, unbinds it itself, then detach; new owner dom0 ==="
echo "L0 host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"

echo "=== 0. reset: shut down sys-usb, return the xHCI from dom0 to pciback, start a fresh sys-usb ==="
timeout 300 $D0 "echo \"dom0_boot_id=\$(cat /proc/sys/kernel/random/boot_id)\"; qvm-shutdown --wait --timeout 120 sys-usb; echo $DEV > /sys/bus/pci/drivers/xhci_hcd/unbind; xl pci-assignable-add $DEV; echo assignable_add_rc=\$?; xl pci-assignable-list; qvm-start sys-usb; echo start_rc=\$?; xl list | grep -E 'sys-usb'"
timeout 120 $D0 'qvm-run --pass-io -u root sys-usb "cat > /root/u55v-stale && chmod +x /root/u55v-stale && sha256sum /root/u55v-stale"' < $L/u55v-stale
xen_state "fresh sys-usb owns the device (its xhci_hcd driver active)"

echo "=== 1. sys-usb: unbind xhci_hcd, bind one vector (entry $STALE), then disable MSI-X itself ==="
in_usb "echo $GBDF > /sys/bus/pci/drivers/xhci_hcd/unbind && echo XHCI_UNBOUND_IN_SYS_USB; /root/u55v-stale setup $GBDF $STALE"
xen_state "sys-usb has entry $STALE bound"
in_usb "setpci -s ${GBDF#0000:} 92.w=0000:8000 && echo MSIX_DISABLED_BY_GUEST; lspci -vv -s ${GBDF#0000:} | grep -E \"MSI-X\""
xen_state "sys-usb disabled MSI-X: no vector of sys-usb is bound any more"

echo "=== 2. dom0 admin: detach the device from sys-usb (-f needed on Qubes: libxl finds no HVM pci backend) ==="
timeout 180 $D0 "xl pci-detach -f sys-usb $DEV; echo pci_detach_rc=\$?; xl list | grep -E 'sys-usb'"
xen_state "after detach"

echo "=== 3. dom0 takes the device back and binds xhci_hcd ==="
timeout 180 $D0 "xl pci-assignable-remove $DEV; echo assignable_remove_rc=\$?; echo $DEV > /sys/bus/pci/drivers/xhci_hcd/bind; echo bind_rc=\$?; sleep 5; lspci -k -s 00:11.0 | grep -E 'driver'"
xen_state "dom0 owns and uses the device"

echo "=== 4. sys-usb reads and then masks entries 0-2 through its old table address ==="
in_usb "/root/u55v-stale read $GBDF 0 0x3000 0 3"
in_usb "/root/u55v-stale write $GBDF 0 0x3000 0 3 1"
xen_state "after sys-usb's stale mask write"
qmp '{"execute":"device_add","arguments":{"driver":"usb-tablet","bus":"ptxhci.0","id":"u55vtab3"}}'
sleep 10; dom0_usb_log 3

echo "=== 5. sys-usb unmasks entries 0-2 ==="
in_usb "/root/u55v-stale write $GBDF 0 0x3000 0 3 0"
sleep 6; dom0_usb_log 3
xen_state "after sys-usb's stale unmask write"
qmp '{"execute":"device_del","arguments":{"id":"u55vtab3"}}'
sleep 3
echo "RUN03_DONE $(date -u +%FT%TZ)"
