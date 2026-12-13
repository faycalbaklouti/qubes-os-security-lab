#!/bin/bash
# EXP-U18 S11c (AFTER, corrected fix): fix installed on top of qubes-core-dom0 4.3.53
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
F=/usr/lib/python3.13/site-packages/qubes/ext/pci.py
say "install the fixed pci.py (rpm-shipped copy kept in /root/u18/pci.py.rpm-orig)"
echo "rpm-shipped: $(sha256sum < /root/u18/pci.py.rpm-orig)"
cp /root/u18/pci.py.4.3.53-fixed $F && echo "installed:   $(sha256sum < $F)"
systemctl restart qubesd; sleep 4; echo "qubesd $(systemctl is-active qubesd)"
VM=e2e-u18-pv
guest(){ for i in $(seq 1 30); do n=$(qvm-run -p -u root $1 'ls /sys/bus/pci/devices | wc -l' </dev/null); [ "${n:-0}" -gt 0 ] && break; sleep 1; done
  qvm-run -p -u root $1 'for d in /sys/bus/pci/devices/*; do b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null; }
X=$(xl domid $VM); echo "$VM virt_mode=$(qvm-prefs $VM virt_mode) domid=$X"; xenstore-ls /local/domain/0/backend/pci/$X/0 | grep -E '^ *(dev-[0-9]|vdev-[0-9])'
say "PV guest before (left from the previous restart; was empty right after start)"; guest $VM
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
qvm-run -p -u root $VM 'ls /sys/bus/pci/devices; ip -br link | grep -v "^lo"' </dev/null
virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'; echo "devices attached per qvm-device: $(qvm-device pci list $VM | grep -c $VM)"
say "regression: re-assign both, restart the PV qube (wait up to 30 s for pcifront)"
for d in 00_05.0 00_06.0; do qvm-device pci assign --port --required $VM dom0:$d -o no-strict-reset=True; echo "assign $d rc=$?"; done
qvm-shutdown --wait --force --timeout 180 $VM; qvm-start $VM; echo "restart rc=$?"; guest $VM
say "HVM (sys-net): unassign + detach dom0:00_04.0 from running sys-net"
qvm-device pci list sys-net
qvm-device pci unassign --port sys-net dom0:00_04.0; echo "unassign rc=$?"
qvm-device pci detach sys-net dom0:00_04.0; echo "detach rc=$?"
qvm-device pci list sys-net; qvm-run -p -u root sys-net 'lspci -nn | grep -c 10d3' </dev/null | sed 's/^/e1000e functions in sys-net: /'
say "regression: re-assign 00_04.0, restart sys-net"
qvm-device pci assign --port --required sys-net dom0:00_04.0 -o no-strict-reset=True; echo "assign rc=$?"
qvm-shutdown --wait --force --timeout 180 sys-net; qvm-start sys-net; echo "restart sys-net rc=$?"; qvm-start sys-firewall 2>/dev/null
qvm-device pci list sys-net; guest sys-net | grep -E '10d3|eth'
