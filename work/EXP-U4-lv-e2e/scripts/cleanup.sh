#!/bin/bash
qvm-shutdown --wait --timeout 120 e2e-u4lv-pci 2>/dev/null
qvm-remove -f e2e-u4lv-pci; echo "remove rc=$?"
qvm-remove -f e2e-u4lv-pvh 2>/dev/null
qvm-remove -f e2e-u4lv-vbd 2>/dev/null
qvm-ls --raw-list | grep u4lv || echo "no u4lv qubes left"
ls /etc/systemd/system/virtxend.service.d 2>&1
rm -f /var/log/libvirt/u4lv-asan.*
rm -rf /root/completion-20261212/EXP-U4-lv-e2e/rpms /root/completion-20261212/EXP-U4-lv-e2e/libasan.so.8
rpm -q libvirt-daemon-driver-libxl; rpm -V libvirt-daemon-driver-libxl && echo "rpm -V clean"
rpm -Va 'libvirt*' 2>&1 | grep -v "^.......T\.  c" | head -5; echo "rpm -Va libvirt* done"
systemctl show -p MainPID,ActiveState virtxend
qvm-start sys-net; echo "sys-net start rc=$?"
qvm-device pci list
xl list
