#!/bin/bash
# EXP-U4-lv-e2e: failed live PCI hot-unplug through libvirt (virtxend) on a Qubes OS 4.3.2 dom0
# (nested lab, KSM on at L0). usage: live-detach.sh <label> <refuse|normal>
L=${1:?label}; MODE=${2:-refuse}; VM=e2e-u4lv-pci; DEV=dom0:00_05.0
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
HD="<hostdev mode='subsystem' type='pci' managed='yes'><source><address domain='0x0000' bus='0x00' slot='0x05' function='0x0'/></source></hostdev>"
echo "$HD" > /tmp/u4lv-hostdev.xml
say "env ($L, mode $MODE)"; echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"; uname -r
rpm -q libvirt-daemon-driver-libxl libvirt-daemon xen-hypervisor xen-libs qubes-core-dom0
rpm -V libvirt-daemon-driver-libxl && echo "rpm -V libvirt-daemon-driver-libxl: clean"
sha256sum /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so
xl info | grep -E '^(xen_version|virt_caps)'
systemctl show -p MainPID,NRestarts,ActiveState virtxend
say "setup: $DEV assigned to $VM (HVM, stubdomain), start it"
qvm-prefs $VM virt_mode hvm
qvm-device pci list | grep 00_05 | grep -q "$VM" || qvm-device pci assign --required $VM $DEV -o no-strict-reset=True
qvm-check -q --running $VM || qvm-start $VM; echo "start rc=$?"
qvm-run -p -u root $VM 'lspci -nn | grep 10d3' </dev/null
virsh -c xen:/// dumpxml $VM | grep -c "<hostdev" | sed 's/^/hostdevs in live XML: /'
if [ "$MODE" = refuse ]; then
  say "in the qube, as root: stop handling ACPI PCI hot-unplug requests (GPE 0x01)"
  qvm-run -p -u root $VM 'echo disable > /sys/firmware/acpi/interrupts/gpe01; grep . /sys/firmware/acpi/interrupts/gpe01' </dev/null
fi
say "dom0: virsh detach-device --live $VM (libvirt virDomainDetachDeviceFlags, same call qubes/ext/pci.py makes)"
cat /tmp/u4lv-hostdev.xml
S=$(date +%s); virsh -c xen:/// detach-device $VM /tmp/u4lv-hostdev.xml --live; echo "detach rc=$? ($(( $(date +%s)-S ))s)"
say "virtxend after the detach"
systemctl show -p MainPID,NRestarts,ActiveState virtxend
tail -n 2 /var/log/libvirt/libxl/libxl-driver.log
say "live XML after the detach"
virsh -c xen:/// dumpxml $VM > /tmp/u4lv-xml.txt 2>&1; echo "dumpxml rc=$?"
grep -c "<hostdev" /tmp/u4lv-xml.txt | sed 's/^/hostdevs in live XML: /'
grep -A6 "<hostdev" /tmp/u4lv-xml.txt | head -8; rm -f /tmp/u4lv-xml.txt
qvm-run -p -u root $VM 'lspci -nn | grep 10d3 || echo "NIC gone from the qube"' </dev/null
if [ "$MODE" = normal ]; then
  say "re-attach with virsh attach-device --live"
  virsh -c xen:/// attach-device $VM /tmp/u4lv-hostdev.xml --live; echo "attach rc=$?"
  virsh -c xen:/// dumpxml $VM | grep -c "<hostdev" | sed 's/^/hostdevs in live XML: /'
  sleep 3; qvm-run -p -u root $VM 'lspci -nn | grep 10d3' </dev/null
fi
systemctl show -p MainPID,NRestarts,ActiveState virtxend
say "qvm-shutdown --wait $VM"
S=$(date +%s); qvm-shutdown --wait --timeout 120 $VM; echo "shutdown rc=$? ($(( $(date +%s)-S ))s)"
sleep 5
say "virtxend after the shutdown"
systemctl show -p MainPID,NRestarts,ActiveState virtxend
journalctl -u virtxend --since "-3min" --no-pager -o cat | grep -E "SEGV|ABRT|dumped|free\(\)|double|corrupt|Main process|failed to detach" | tail -6
coredumpctl list virtxend --no-pager --since "-4min" 2>&1 | tail -2
for f in /var/log/libvirt/u4lv-asan.*; do [ -f "$f" ] && { say "ASan report $f"; grep -v "^$" "$f" | head -60; mv "$f" "$f.seen"; }; done
say "qube state"; qvm-ls --raw-data --fields NAME,STATE $VM; xl list | grep -c u4lv | sed 's/^/xl domains for the qube: /'
rm -f /tmp/u4lv-hostdev.xml
