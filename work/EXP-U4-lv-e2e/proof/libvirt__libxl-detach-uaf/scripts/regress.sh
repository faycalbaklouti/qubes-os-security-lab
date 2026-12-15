#!/bin/bash
# normal-use regression on the installed libvirt-daemon-driver-libxl
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
rpm -q libvirt-daemon-driver-libxl; sha256sum /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so
systemctl show -p MainPID,NRestarts virtxend
say "PCI qube (HVM + stubdomain, NIC 00:05.0): start, NIC visible, shutdown"
qvm-start e2e-u4lv-pci; echo "start rc=$?"
qvm-run -p -u root e2e-u4lv-pci 'lspci -nn | grep 10d3' </dev/null
virsh -c xen:/// dumpxml e2e-u4lv-pci | grep -c "<hostdev" | sed 's/^/hostdevs: /'
qvm-shutdown --wait --timeout 120 e2e-u4lv-pci; echo "shutdown rc=$?"
say "sys-net (HVM + stubdomain, NICs 00:03.0 + 00:04.0): start, link, shutdown"
qvm-start sys-net; echo "start rc=$?"
qvm-run -p -u root sys-net 'ip -br link | grep -v lo' </dev/null
virsh -c xen:/// dumpxml sys-net | grep -c "<hostdev" | sed 's/^/hostdevs: /'
qvm-shutdown --wait --timeout 120 sys-net; echo "shutdown rc=$?"
say "PVH qube without devices: create, start, run, shutdown, remove"
qvm-create --class AppVM --template fedora-44-xfce --label red e2e-u4lv-pvh
qvm-prefs e2e-u4lv-pvh netvm ""
qvm-start e2e-u4lv-pvh; echo "start rc=$?"
qvm-run -p e2e-u4lv-pvh 'echo hello from $(hostname)' </dev/null
qvm-shutdown --wait --timeout 120 e2e-u4lv-pvh; echo "shutdown rc=$?"
qvm-remove -y e2e-u4lv-pvh; echo "remove rc=$?"
say "virtxend"
systemctl show -p MainPID,NRestarts,ActiveState virtxend
coredumpctl list virtxend --no-pager --since "-15min" 2>&1 | tail -2
