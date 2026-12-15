#!/bin/bash
# sys-net (3 NICs) : failed live detach of 00:04.0 through libvirt, then shutdown + start
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
qvm-remove -f e2e-u4lv-pvh 2>/dev/null
rpm -q libvirt-daemon-driver-libxl; rpm -V libvirt-daemon-driver-libxl && echo "rpm -V clean"
sha256sum /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so
echo "<hostdev mode='subsystem' type='pci' managed='yes'><source><address domain='0x0000' bus='0x00' slot='0x04' function='0x0'/></source></hostdev>" > /tmp/u4lv-hd4.xml
systemctl show -p MainPID,NRestarts virtxend
qvm-start sys-net; echo "start rc=$?"
virsh -c xen:/// dumpxml sys-net | grep -c "<hostdev" | sed 's/^/hostdevs: /'
say "virsh detach-device sys-net 00:04.0 --live"
virsh -c xen:/// detach-device sys-net /tmp/u4lv-hd4.xml --live; echo "detach rc=$?"
virsh -c xen:/// dumpxml sys-net | grep -c "<hostdev" | sed 's/^/hostdevs: /'
qvm-run -p -u root sys-net 'ip -br link | grep -c eth' </dev/null | sed 's/^/eth links in sys-net: /'
say "qvm-shutdown --wait sys-net"
qvm-shutdown --wait --timeout 120 sys-net; echo "shutdown rc=$?"; sleep 5
systemctl show -p MainPID,NRestarts virtxend
journalctl -u virtxend --since "-4min" --no-pager -o cat | grep -E "SEGV|dumped|Interface type|in use|Main process" | tail -4
journalctl -k --since "-4min" --no-pager -o cat | grep -i "general protection\|segfault" | tail -2
coredumpctl list virtxend --no-pager --since "-5min" 2>&1 | tail -2
say "qvm-start sys-net again"
qvm-start sys-net; echo "start rc=$?"
systemctl show -p MainPID,NRestarts virtxend
qvm-shutdown --wait --timeout 120 sys-net; echo "shutdown rc=$?"
rm -f /tmp/u4lv-hd4.xml
