#!/bin/bash
# EXP-U18 S17: qubesd-side fix for libvirt's stuck active-hostdev entry: explicit <driver name="xen"/> in libvirt/devices/pci.xml
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
guest(){ for i in $(seq 1 30); do n=$(qvm-run -p -u root $1 'ls /sys/bus/pci/devices | wc -l' </dev/null); [ "${n:-0}" -gt 0 ] && break; sleep 1; done
  qvm-run -p -u root $1 'for d in /sys/bus/pci/devices/*; do [ -e "$d" ] || continue; b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null; }
T=/usr/share/qubes/templates/libvirt/devices/pci.xml
[ -f /root/u18/pci.xml.rpm-orig ] || cp -p $T /root/u18/pci.xml.rpm-orig
python3 - "$T" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
if '<driver name="xen"/>' not in s:
    assert s.count("    <source") == 1
    s = s.replace("    <source", '    <driver name="xen"/>\n    <source', 1)
    open(p, "w").write(s)
PY
say "template now (rpm-shipped sha $(sha256sum < /root/u18/pci.xml.rpm-orig | cut -c1-16), installed sha $(sha256sum < $T | cut -c1-16))"; cat $T
echo "pci.py installed sha: $(sha256sum < /usr/lib/python3.13/site-packages/qubes/ext/pci.py | cut -c1-16) (fixed v2 = 7b73b566...)"
systemctl restart qubesd; sleep 4; echo "qubesd $(systemctl is-active qubesd)"
VM=e2e-u18-pv; dd(){ for d in 0000:00:05.0 0000:00:06.0; do echo "$d dom0 driver: $(basename $(readlink /sys/bus/pci/devices/$d/driver 2>/dev/null) 2>/dev/null)"; done; }
say "restart $VM so its domain XML comes from the new template"
qvm-shutdown --wait --force --timeout 180 $VM; qvm-start $VM; echo "start rc=$?"
virsh -c xen:/// dumpxml $VM | grep -A2 "<hostdev" | grep -E "hostdev|driver" | head -4
guest $VM; dd
say "PV: live detach dom0:00_06.0 (guest 00:01.0)"
qvm-device pci unassign --port $VM dom0:00_06.0; S=$(date '+%F %T'); sleep 1
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"; sleep 3
echo "virtxend messages since the detach:"; journalctl -u virtxend --since "$S" --no-pager -o cat | grep -v '^$' | tail -4; echo "(end)"
guest $VM; dd; xl pci-assignable-list
say "PV: live detach the last NIC dom0:00_05.0"
qvm-device pci unassign --port $VM dom0:00_05.0; S=$(date '+%F %T'); sleep 1
qvm-device pci detach $VM dom0:00_05.0; echo "detach rc=$?"; sleep 3
echo "virtxend messages since the detach:"; journalctl -u virtxend --since "$S" --no-pager -o cat | grep -v '^$' | tail -4; echo "(end)"
dd; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'
say "regression: live attach dom0:00_06.0 back to the running PV qube (manual attach is allowed on 4.3.53)"
qvm-device pci attach $VM dom0:00_06.0 -o no-strict-reset=True; echo "attach rc=$?"; sleep 3
guest $VM; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'
say "regression: and live detach it again"
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"; sleep 3
guest $VM; dd
say "regression: re-assign both, restart the PV qube WITHOUT restarting virtxend"
for d in 00_05.0 00_06.0; do qvm-device pci assign --port --required $VM dom0:$d -o no-strict-reset=True; echo "assign $d rc=$?"; done
qvm-shutdown --wait --force --timeout 180 $VM; qvm-start $VM; echo "restart rc=$?"; guest $VM
say "regression (HVM): restart sys-net with its two NICs under the new template"
qvm-shutdown --wait --force --timeout 180 sys-net; qvm-start sys-net; echo "restart sys-net rc=$?"; qvm-start sys-firewall 2>/dev/null
qvm-device pci list sys-net; guest sys-net | grep -E "10d3|eth"
