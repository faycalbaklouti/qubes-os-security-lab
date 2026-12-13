#!/bin/bash
# EXP-U18 S10 (before, stock qubes-core-dom0 4.3.53): qvm-pci detach of the SECOND NIC from a running PV qube with two NICs
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
VM=e2e-u18-pv; X=$(xl domid $VM)
guest(){ qvm-run -p -u root $VM 'for d in /sys/bus/pci/devices/*; do b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null; }
say "virt_mode=$(qvm-prefs $VM virt_mode) domid=$X; xl pci-list and pciback record"
xl pci-list $VM; xenstore-ls /local/domain/0/backend/pci/$X/0 | grep -E '^ *(dev-[0-9]|vdev-[0-9])'
say "guest before"; guest
say "detach dom0:00_06.0 = guest 0000:00:01.0 (eth1): unassign + qvm-device pci detach"
qvm-device pci unassign --port $VM dom0:00_06.0; echo "unassign rc=$?"
T=$(date '+%F %T'); GT=$(qvm-run -p -u root $VM 'date "+%F %T"' </dev/null); sleep 1
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"
sleep 3
say "qubesd journal since the detach"; journalctl -u qubesd --since "$T" --no-pager -o cat | grep -v '^$' | tail -8
say "guest journal since the detach (qrexec service call + kernel)"
qvm-run -p -u root $VM "journalctl --since '$GT' --no-pager -o short-iso | grep -iE 'DetachPciDevice|qrexec|e1000e|pcifront|unbind|remov' | cut -c1-220 | tail -15" </dev/null
say "guest after"; guest
say "dom0 after"; xl pci-list $VM; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'; qvm-device pci list $VM
