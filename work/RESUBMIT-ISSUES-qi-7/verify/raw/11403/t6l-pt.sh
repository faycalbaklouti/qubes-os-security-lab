#!/bin/bash
# T6-live item 2: xen_pt Patch0005 save-back, xHCI 00:14.0 passed through to an HVM qube.
# Usage: t6l-pt.sh <variant: shipped|stock-rebuilt|pt5>   (run under flock /root/e2e/LOCK)
V=$1
D=/root/e2e/T6-live
VM=e2e-t6l-pt
RF=/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs
echo "=== variant=$V host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q xen-hvm-stubdom-linux xen qubes-core-dom0 kernel-latest 2>/dev/null; uname -r
if [ "$V" != shipped ]; then
  mount --bind $D/rootfs-$V $RF
  trap "umount $RF 2>/dev/null; echo umounted; sha256sum $RF" EXIT
fi
echo "rootfs in use: $(sha256sum $RF)"
qvm-pci ls $VM
qvm-start $VM || { echo START FAILED; exit 1; }
[ "$V" != shipped ] && { umount $RF; trap - EXIT; echo "umounted after start: $(sha256sum $RF)"; }
echo "stubdom: $VM-dm domid $(xl domid $VM-dm)"
sleep 20
qvm-run -p -u root --no-gui $VM 'cat > /root/t6l-pt-guest.py' < $D/t6l-pt-guest.py
timeout 300 qvm-run -p -u root --no-gui $VM 'python3 /root/t6l-pt-guest.py' 2>&1
echo "--- stubdom console (xen_pt lines, last 30):"
grep -a -E "xen_pt|region|BAR|bar" /var/log/xen/console/guest-$VM-dm.log | tail -30 | cut -c1-200
cp /var/log/xen/console/guest-$VM-dm.log $D/pt-$V.stubdom-console.log
qvm-shutdown --wait --timeout 60 $VM || qvm-kill $VM
sleep 3
