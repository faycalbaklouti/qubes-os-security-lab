#!/bin/bash
# EXP-U18 S14: would a libxl-side fix be enough? Send QMP device_del straight to the stubdomain QEMU of a running HVM qube
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
guest(){ for i in $(seq 1 30); do n=$(qvm-run -p -u root $1 'ls /sys/bus/pci/devices | wc -l' </dev/null); [ "${n:-0}" -gt 0 ] && break; sleep 1; done
  qvm-run -p -u root $1 'for d in /sys/bus/pci/devices/*; do [ -e "$d" ] || continue; b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null; }
say "move dom0:00_06.0 from e2e-u18-pv to the throwaway HVM qube e2e-u18-hvm"
qvm-shutdown --wait --force --timeout 180 e2e-u18-pv; echo "shutdown pv rc=$?"
qvm-device pci unassign --port e2e-u18-pv dom0:00_06.0; echo "unassign from pv rc=$?"
qvm-device pci assign --port --required e2e-u18-hvm dom0:00_06.0 -o no-strict-reset=True; echo "assign to hvm rc=$?"
qvm-start e2e-u18-hvm; echo "start hvm rc=$?"; H=$(xl domid e2e-u18-hvm); echo "domid=$H virt_mode=$(qvm-prefs e2e-u18-hvm virt_mode) stubdom=$(xl domid e2e-u18-hvm-dm)"
say "guest before"; guest e2e-u18-hvm
say "QEMU view (HMP through libxl's QMP connection to the stubdomain): info pci"
xl qemu-monitor-command e2e-u18-hvm "info pci" 2>&1 | grep -iE 'Bus|id "|10d3|Ethernet' | head -20
say "device_del pci-pt-00_06.0 (what libxl would send if do_pci_remove got past its list check)"
GT=$(qvm-run -p -u root e2e-u18-hvm 'date "+%F %T"' </dev/null)
xl qemu-monitor-command e2e-u18-hvm "device_del pci-pt-00_06.0" 2>&1; echo "device_del rc=$?"
for i in $(seq 1 20); do xl qemu-monitor-command e2e-u18-hvm "info pci" 2>/dev/null | grep -q 'pci-pt-00_06.0' || { echo "gone from QEMU after ${i}s"; break; }; sleep 1; done
xl qemu-monitor-command e2e-u18-hvm "info pci" 2>&1 | grep -c 'pci-pt-00_06.0' | sed 's/^/pci-pt-00_06.0 entries left in QEMU: /'
say "guest kernel since device_del (ACPI eject handling)"
qvm-run -p -u root e2e-u18-hvm "journalctl -k --since '$GT' --no-pager -o short-iso | cut -c1-200 | tail -12" </dev/null
say "guest after"; guest e2e-u18-hvm
say "dom0 view after (libxl/libvirt still think it is attached; expected, since only QEMU was told)"
xl pci-list e2e-u18-hvm-dm; virsh -c xen:/// dumpxml e2e-u18-hvm | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'
say "clean up: shut the HVM qube down (libxl tears the device down with the domain), give 06 back to the PV qube"
qvm-shutdown --wait --force --timeout 180 e2e-u18-hvm; echo "shutdown hvm rc=$?"
qvm-device pci unassign --port e2e-u18-hvm dom0:00_06.0; qvm-device pci assign --port --required e2e-u18-pv dom0:00_06.0 -o no-strict-reset=True; echo "06 back to pv rc=$?"
xl pci-assignable-list | grep -c '0000:00:06.0' | sed 's/^/06 assignable again (1 = free): /'
