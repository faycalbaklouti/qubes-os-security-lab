#!/bin/bash
# fix|shipped : install that libvirt-daemon-driver-libxl RPM into dom0 and restart virtxend
# held under /root/e2e/LOCK, logged in /root/e2e/SWAP.log
D=/root/completion-20261212/EXP-U4-lv-e2e/rpms
mkdir -p /root/e2e; touch /root/e2e/LOCK /root/e2e/SWAP.log
exec 9>/root/e2e/LOCK; flock -w 600 9 || { echo LOCK busy; exit 1; }
VM=e2e-u4lv-pci
qvm-check -q --running $VM && qvm-shutdown --wait --timeout 120 $VM
case "$1" in
  fix) echo "$(date -u +%FT%TZ) EXP-U4-lv-e2e SWAP libvirt-daemon-driver-libxl-10.5.0-3.fc41 -> patched build (0020 detach UAF fix)" >> /root/e2e/SWAP.log ;;
  fix05b) echo "$(date -u +%FT%TZ) EXP-U4-lv-e2e SWAP libvirt-daemon-driver-libxl-10.5.0-3.fc41 -> patched build (0020 + 0021 vbd backend path)" >> /root/e2e/SWAP.log ;;
  shipped) echo "$(date -u +%FT%TZ) EXP-U4-lv-e2e REVERT libvirt-daemon-driver-libxl-10.5.0-3.fc41 (shipped Qubes RPM)" >> /root/e2e/SWAP.log ;;
esac
sha256sum $D/$1/*.rpm
rpm -Uvh --replacepkgs --replacefiles --nodeps $D/$1/libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64.rpm 2>&1 | tail -2
systemctl restart virtxend; sleep 3
systemctl show -p MainPID,ActiveState virtxend
rpm -q libvirt-daemon-driver-libxl; rpm -V libvirt-daemon-driver-libxl && echo "rpm -V clean"
sha256sum /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so
virsh -c xen:/// list | tail -n +3
tail -n 3 /root/e2e/SWAP.log
