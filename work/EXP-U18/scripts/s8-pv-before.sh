#!/bin/bash
# EXP-U18 S8 (before, stock qubes-core-dom0 4.3.53): qvm-pci detach on a running PV qube with two PCI NICs
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
VM=e2e-u18-pv
say "free 00_05.0 and 00_06.0: sys-net halted (the lab's openQA stub re-assigns all NICs at every sys-net start)"
qvm-shutdown --wait --force --timeout 180 sys-net; echo "shutdown sys-net rc=$?"
for d in 00_05.0 00_06.0; do qvm-device pci unassign --port sys-net dom0:$d >/dev/null; echo "unassign $d rc=$?"; done
for d in 00_05.0 00_06.0; do qvm-device pci assign --port --required $VM dom0:$d -o no-strict-reset=True; echo "assign $d to $VM rc=$?"; done
qvm-start $VM; echo "start $VM rc=$?"
X=$(xl domid $VM); echo "domid $VM=$X virt_mode=$(qvm-prefs $VM virt_mode)"
say "xl pci-list $VM (what qubesd parses)"; xl pci-list $VM
say "pciback's own record: backend/pci/$X/0 dev-N / vdev-N"
xenstore-ls /local/domain/0/backend/pci/$X/0 | grep -E '^ *(num_devs|dev-[0-9]|vdev-[0-9])'
say "guest view before the detach (lspci -k, interfaces)"
qvm-run -p -u root $VM 'for d in /sys/bus/pci/devices/*; do b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null
say "detach dom0:00_06.0 (the second NIC): unassign + qvm-device pci detach"
qvm-device pci unassign --port $VM dom0:00_06.0; echo "unassign rc=$?"
T=$(date '+%F %T'); sleep 1
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"
sleep 3
say "qubesd journal since the detach"; journalctl -u qubesd --since "$T" --no-pager -o cat | grep -v '^$' | tail -8
say "guest: what qubes.DetachPciDevice received and did"
qvm-run -p -u root $VM "journalctl --since '-2min' --no-pager -o short-iso | grep -iE 'DetachPciDevice|e1000e|pcifront' | tail -12" </dev/null
say "guest view after the detach"
qvm-run -p -u root $VM 'for d in /sys/bus/pci/devices/*; do b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null
say "dom0 after: xl pci-list, libvirt hostdevs, qubesd attached list"
xl pci-list $VM; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'
qvm-device pci list $VM
