#!/bin/bash
# EXP-U18 S9a: after the no-op detach, can another qube get the NIC that is still inside the first qube?
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
say "00_06.0 is unassigned from e2e-u18-pv (HVM) but still attached to it after the no-op detach"
qvm-device pci list e2e-u18-pv
say "assign 00_06.0 to another qube (e2e-u18-hvm) and start it"
qvm-device pci assign --port --required e2e-u18-hvm dom0:00_06.0 -o no-strict-reset=True; echo "assign rc=$?"
qvm-start e2e-u18-hvm; echo "start e2e-u18-hvm rc=$?"
qvm-check --running e2e-u18-hvm; echo "e2e-u18-hvm running? rc=$? (1 = not running)"
journalctl -u qubesd --since '-3min' --no-pager -o cat | grep -iE 'e2e-u18-hvm|pci|assign' | tail -6
tail -5 /var/log/libvirt/libxl/libxl-driver.log | cut -c1-300
qvm-device pci unassign --port e2e-u18-hvm dom0:00_06.0; echo "cleanup unassign rc=$?"
say "S9b: disable the lab's openQA stub (forces HVM for qubes with PCI devices), run a real PV qube with two NICs"
qvm-shutdown --wait --force --timeout 180 e2e-u18-pv; echo "shutdown e2e-u18-pv rc=$?"
EP=/usr/local/lib/python3.13/site-packages/qubesteststub-1.0-py3.13.egg-info/entry_points.txt
[ -f $EP.u18-orig ] || cp -p $EP $EP.u18-orig
grep -v '^qubestestdefaultpv' $EP.u18-orig > $EP; cat $EP
systemctl restart qubesd; sleep 5; systemctl is-active qubesd
python3 -c "import importlib.metadata as m; print('stub loaded:', any(e.name=='qubestestdefaultpv' for e in m.entry_points(group='qubes.ext')))"
qvm-prefs e2e-u18-pv virt_mode pv; echo "virt_mode=$(qvm-prefs e2e-u18-pv virt_mode)"
qvm-device pci assign --port --required e2e-u18-pv dom0:00_06.0 -o no-strict-reset=True; echo "assign 06 rc=$?"
qvm-device pci list --assignments e2e-u18-pv | grep -v attached
qvm-start e2e-u18-pv; echo "start e2e-u18-pv rc=$?"
X=$(xl domid e2e-u18-pv); echo "domid=$X virt_mode=$(qvm-prefs e2e-u18-pv virt_mode) xl-type=$(xl list -l e2e-u18-pv | grep -m1 '"type"')"
say "xl pci-list e2e-u18-pv (what qubesd parses)"; xl pci-list e2e-u18-pv
say "pciback's own record: backend/pci/$X/0"
xenstore-ls /local/domain/0/backend/pci/$X/0 | grep -E '^ *(num_devs|dev-[0-9]|vdev-[0-9]|vdevfn-[0-9])'
say "guest view (PV, pcifront)"
qvm-run -p -u root e2e-u18-pv 'for d in /sys/bus/pci/devices/*; do b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"; for i in /sys/class/net/eth*; do echo "$(basename $i) -> $(basename $(readlink -f $i/device))"; done' </dev/null
