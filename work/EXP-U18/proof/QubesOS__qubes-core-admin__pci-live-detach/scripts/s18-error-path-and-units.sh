#!/bin/bash
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
sel(){ grep -E '^(FAIL|ERROR):|^(OK|FAILED)|^Ran' ; }
cd /root/u18/ca
echo "### H: commits 1+2 code, commit-3 tests $(date -u +%FT%TZ)"
cp -p qubes/ext/pci.py.fixed qubes/ext/pci.py; cp -p pci.xml.c2 templates/libvirt/devices/pci.xml; cp -p devices_pci.py.c3 qubes/tests/devices_pci.py
python3 -m unittest qubes.tests.devices_pci > /tmp/u18-H.txt 2>&1; sel < /tmp/u18-H.txt; grep -A12 '^FAIL: .*test_024' /tmp/u18-H.txt | grep -E 'Error|raised' | head -3
echo "### I: all three commits"
cp -p pci.py.c3 qubes/ext/pci.py
python3 -m unittest qubes.tests.devices_pci 2>&1 | sel
sha256sum qubes/ext/pci.py qubes/tests/devices_pci.py templates/libvirt/devices/pci.xml
cd /root/u18
. /root/u18/env.sh
guest(){ for i in $(seq 1 30); do n=$(qvm-run -p -u root $1 'ls /sys/bus/pci/devices | wc -l' </dev/null); [ "${n:-0}" -gt 0 ] && break; sleep 1; done
  qvm-run -p -u root $1 'for d in /sys/bus/pci/devices/*; do [ -e "$d" ] || continue; b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null; }
F=/usr/lib/python3.13/site-packages/qubes/ext/pci.py
say "install all three changes on 4.3.53: pci.py v3 + template"
cp /root/u18/pci.py.4.3.53-fixed $F; echo "pci.py rpm $(sha256sum < /root/u18/pci.py.rpm-orig | cut -c1-16) installed $(sha256sum < $F | cut -c1-16)"
echo "pci.xml rpm $(sha256sum < /root/u18/pci.xml.rpm-orig | cut -c1-16) installed $(sha256sum < /usr/share/qubes/templates/libvirt/devices/pci.xml | cut -c1-16)"
systemctl restart qubesd; sleep 4; echo "qubesd $(systemctl is-active qubesd)"
VM=e2e-u18-pv; qvm-start $VM 2>/dev/null; guest $VM
say "stock agent service, driver of guest 0000:00:01.0 unbound by hand, detach dom0:00_06.0"
qvm-run -p -u root $VM 'echo 0000:00:01.0 > /sys/bus/pci/drivers/e1000e/unbind' </dev/null
qvm-device pci unassign --port $VM dom0:00_06.0; echo "unassign rc=$?"
T=$(date '+%F %T'); sleep 1
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"; sleep 2
echo "qubesd journal since the detach:"; journalctl -u qubesd --since "$T" --no-pager -o cat | grep -E 'ERROR|Error|Logging error|TypeError|exit status' | head -5; echo "(end)"
virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'
say "bind the driver again and retry the detach"
qvm-run -p -u root $VM 'echo 0000:00:01.0 > /sys/bus/pci/drivers/e1000e/bind' </dev/null; sleep 2
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"; sleep 3
guest $VM; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'
say "regression: re-assign 06, restart the PV qube without restarting virtxend"
qvm-device pci assign --port --required $VM dom0:00_06.0 -o no-strict-reset=True; qvm-shutdown --wait --force --timeout 180 $VM; qvm-start $VM; echo "restart rc=$?"; guest $VM
