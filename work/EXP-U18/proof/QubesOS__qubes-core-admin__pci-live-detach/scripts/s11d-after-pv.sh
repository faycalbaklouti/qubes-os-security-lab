#!/bin/bash
# EXP-U18 S11d (AFTER, corrected fix, guest with working pcifront): PV qube with two NICs
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
guest(){ for i in $(seq 1 30); do n=$(qvm-run -p -u root $1 'ls /sys/bus/pci/devices | wc -l' </dev/null); [ "${n:-0}" -gt 0 ] && break; sleep 1; done
  qvm-run -p -u root $1 'for d in /sys/bus/pci/devices/*; do [ -e "$d" ] || continue; b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null; }
F=/usr/lib/python3.13/site-packages/qubes/ext/pci.py
echo "rpm-shipped pci.py: $(sha256sum < /root/u18/pci.py.rpm-orig)"; echo "installed pci.py:   $(sha256sum < $F)"
say "HVM regression check left over from 11-after-fix-pv-and-hvm.txt: sys-net after its restart with 00_03.0 and 00_04.0"
qvm-device pci list sys-net; guest sys-net | grep -E "10d3|eth"
VM=e2e-u18-pv
n=$(qvm-run -p -u root $VM 'ls /sys/bus/pci/devices | wc -l' </dev/null)
if [ "${n:-0}" -lt 2 ]; then echo "guest sees ${n:-0} PCI devices, restarting it once"; qvm-shutdown --wait --force --timeout 180 $VM; qvm-start $VM; fi
X=$(xl domid $VM); echo "$VM virt_mode=$(qvm-prefs $VM virt_mode) domid=$X"; xenstore-ls /local/domain/0/backend/pci/$X/0 | grep -E '^ *(dev-[0-9]|vdev-[0-9])'
say "PV guest before"; guest $VM
say "PV: detach dom0:00_06.0 = guest 0000:00:01.0 (eth1)"
qvm-device pci unassign --port $VM dom0:00_06.0; echo "unassign rc=$?"
T=$(date '+%F %T'); GT=$(qvm-run -p -u root $VM 'date "+%F %T"' </dev/null); sleep 1
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"
sleep 3
say "qubesd journal since the detach"; journalctl -u qubesd --since "$T" --no-pager -o cat | grep -v '^$' | tail -6; echo "(end of journal)"
say "guest kernel since the detach"; qvm-run -p -u root $VM "journalctl -k --since '$GT' --no-pager -o short-iso | cut -c1-200 | tail -8" </dev/null
say "PV guest after"; guest $VM
say "dom0 after"; xl pci-list $VM; xenstore-ls /local/domain/0/backend/pci/$X/0 | grep -E '^ *(num_devs|dev-[0-9]|vdev-[0-9])'; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'; qvm-device pci list $VM
say "PV: detach the remaining single NIC dom0:00_05.0 (guest 0000:00:00.0)"
qvm-device pci unassign --port $VM dom0:00_05.0; echo "unassign rc=$?"
qvm-device pci detach $VM dom0:00_05.0; echo "detach rc=$?"; sleep 3
qvm-run -p -u root $VM 'echo "pci devices in guest: $(ls /sys/bus/pci/devices | wc -l)"; ip -br link | grep -v "^lo"' </dev/null
virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'; echo "devices attached per qvm-device: $(qvm-device pci list $VM | grep -c $VM)"
say "regression: re-assign both, restart the PV qube"
for d in 00_05.0 00_06.0; do qvm-device pci assign --port --required $VM dom0:$d -o no-strict-reset=True; echo "assign $d rc=$?"; done
qvm-shutdown --wait --force --timeout 180 $VM; qvm-start $VM; echo "restart rc=$?"; guest $VM
