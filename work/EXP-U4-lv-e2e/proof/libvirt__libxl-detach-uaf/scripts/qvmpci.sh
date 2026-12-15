#!/bin/bash
# Does qvm-pci detach reach libvirt on R4.3.2? (sys-net: HVM + stubdomain, 3 NICs)
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl xen-libs
say "xl pci-list for the HVM qube and for its stubdomain"
echo "\$ xl pci-list sys-net"; xl pci-list sys-net
echo "\$ xl pci-list sys-net-dm"; xl pci-list sys-net-dm
say "qubes/ext/pci.py looks the device up with xl pci-list <vm.xid>"
grep -n -A12 '"xl", "pci-list"' /usr/lib/python3*/site-packages/qubes/ext/pci.py | head -14
say "qvm-device pci unassign --port sys-net dom0:00_05.0; qvm-device pci detach sys-net dom0:00_05.0"
qvm-device pci unassign --port sys-net dom0:00_05.0; echo "unassign rc=$?"
qvm-device pci detach sys-net dom0:00_05.0; echo "detach rc=$?"
sleep 1
journalctl -u qubesd --since "-1min" --no-pager -o cat | grep -i "detach" | tail -3
journalctl -u virtxend --since "-1min" --no-pager -o cat | grep -c "detach pci" | sed 's/^/virtxend detach messages in the last minute: /'
virsh -c xen:/// dumpxml sys-net | grep -c "<hostdev" | sed 's/^/hostdevs in sys-net live XML: /'
qvm-run -p -u root sys-net 'ip -br link | grep -c ^eth' </dev/null | sed 's/^/eth links in sys-net: /'
qvm-device pci list sys-net
say "restore the assignment"
qvm-device pci assign --port --required sys-net dom0:00_05.0 -o no-strict-reset=True; echo "assign rc=$?"
grep -A1 'id="00_05.0"' /var/lib/qubes/qubes.xml | head -2
