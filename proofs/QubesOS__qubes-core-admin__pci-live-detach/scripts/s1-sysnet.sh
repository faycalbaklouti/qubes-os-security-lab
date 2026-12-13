#!/bin/bash
# EXP-U18 S1: qvm-pci detach on a running HVM qube (sys-net, stubdomain, 4 NICs with no-strict-reset)
VM=${VM:-sys-net}; DEV=${DEV:-00_06.0}; SBDF=0000:${DEV//_/:}
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
say "libxl view: xl pci-list for the qube and for its stubdomain"
echo "\$ xl pci-list $VM"; xl pci-list $VM; echo "(rc=$?)"
echo "\$ xl pci-list $VM-dm"; xl pci-list $VM-dm
X=$(xl domid $VM); S=$(xl domid $VM-dm); echo "domid $VM=$X $VM-dm=$S"
echo "\$ xenstore-ls /local/domain/0/backend/pci/$X"; xenstore-ls /local/domain/0/backend/pci/$X 2>&1 | head -3
echo "\$ xenstore-ls /local/domain/0/backend/pci/$S | grep -E 'dev-|vdevfn|num_devs'"; xenstore-ls /local/domain/0/backend/pci/$S | grep -E '^ *(dev-|vdevfn|num_devs)'
say "guest view: PCI devices inside $VM"
qvm-run -p -u root $VM 'lspci -nn | grep 10d3; ls -l /sys/class/net/ | grep -o "eth[0-9]* -> .*pci[^ ]*" ' </dev/null
say "libxl directly: xl pci-detach $VM $SBDF"
xl -v pci-detach $VM $SBDF; echo "xl pci-detach rc=$?"
say "qvm-device pci unassign + detach (the documented way to hot-unplug)"
qvm-device pci unassign --port $VM dom0:$DEV; echo "unassign rc=$?"
T=$(date '+%F %T'); sleep 1
qvm-device pci detach $VM dom0:$DEV; echo "detach rc=$?"
sleep 2
echo "-- qubesd journal since the detach:"; journalctl -u qubesd --since "$T" --no-pager -o cat | grep -v '^$' | tail -5
echo "-- libxl driver log lines since the detach:"; awk -v t="$T" '$0 >= t' /var/log/libvirt/libxl/libxl-driver.log | tail -3
virsh -c xen:/// dumpxml $VM | grep -c "<hostdev" | sed 's/^/hostdevs in live libvirt XML: /'
qvm-run -p -u root $VM "lspci -nn | grep -c 10d3" </dev/null | sed 's/^/e1000e functions visible in the qube: /'
qvm-device pci list $VM
say "restore the assignment"
qvm-device pci assign --port --required $VM dom0:$DEV -o no-strict-reset=True; echo "assign rc=$?"
qvm-device pci list $VM | grep $DEV
