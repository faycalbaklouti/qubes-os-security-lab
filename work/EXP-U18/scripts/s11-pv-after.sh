#!/bin/bash
# EXP-U18 S11 (after): fix installed on top of qubes-core-dom0 4.3.53; PV qube with two NICs, detach the second, then the first
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
F=/usr/lib/python3.13/site-packages/qubes/ext/pci.py
say "install the fix (backup + sha256)"
[ -f /root/u18/pci.py.rpm-orig ] || cp -p $F /root/u18/pci.py.rpm-orig
echo "rpm-shipped: $(sha256sum < /root/u18/pci.py.rpm-orig)"
patch --dry-run -p1 -d /usr/lib/python3.13/site-packages < /root/u18/pci-fix.diff && patch --no-backup-if-mismatch -p1 -d /usr/lib/python3.13/site-packages < /root/u18/pci-fix.diff
echo "installed: $(sha256sum < $F)"; rpm -V qubes-core-dom0 | grep 'ext/pci.py'
systemctl restart qubesd; sleep 4; systemctl is-active qubesd
VM=e2e-u18-pv
guest(){ qvm-run -p -u root $VM 'for d in /sys/bus/pci/devices/*; do b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null; }
say "reset $VM: restart with both NICs assigned"
qvm-shutdown --wait --force --timeout 180 $VM; echo "shutdown rc=$?"
qvm-device pci assign --port --required $VM dom0:00_06.0 -o no-strict-reset=True; echo "re-assign 06 rc=$?"
qvm-start $VM; echo "start rc=$?"; X=$(xl domid $VM)
echo "virt_mode=$(qvm-prefs $VM virt_mode) domid=$X"; xenstore-ls /local/domain/0/backend/pci/$X/0 | grep -E '^ *(dev-[0-9]|vdev-[0-9])'
say "guest before"; guest
say "detach dom0:00_06.0 = guest 0000:00:01.0 (eth1)"
qvm-device pci unassign --port $VM dom0:00_06.0; echo "unassign rc=$?"
T=$(date '+%F %T'); GT=$(qvm-run -p -u root $VM 'date "+%F %T"' </dev/null); sleep 1
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"
sleep 3
say "qubesd journal since the detach"; journalctl -u qubesd --since "$T" --no-pager -o cat | grep -v '^$' | tail -6
say "guest kernel since the detach"; qvm-run -p -u root $VM "journalctl -k --since '$GT' --no-pager -o short-iso | cut -c1-200 | tail -8" </dev/null
say "guest after"; guest
say "dom0 after"; xl pci-list $VM; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'; qvm-device pci list $VM
say "regression: detach the remaining single NIC dom0:00_05.0 (guest 0000:00:00.0)"
qvm-device pci unassign --port $VM dom0:00_05.0; echo "unassign rc=$?"
qvm-device pci detach $VM dom0:00_05.0; echo "detach rc=$?"; sleep 3
guest; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'; qvm-device pci list $VM | grep -c "$VM" | sed 's/^/devices still attached per qvm-device: /'
say "regression: re-assign both, restart the PV qube, both NICs back with drivers"
for d in 00_05.0 00_06.0; do qvm-device pci assign --port --required $VM dom0:$d -o no-strict-reset=True; done
qvm-shutdown --wait --force --timeout 180 $VM; qvm-start $VM; echo "restart rc=$?"; guest
