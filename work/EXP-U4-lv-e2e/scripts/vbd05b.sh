#!/bin/bash
# 05b: libxlDiskSectorSize follows the guest-writable frontend "backend" key (virsh domblkstat)
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
VM=e2e-u4lv-vbd
rpm -q libvirt-daemon-driver-libxl; sha256sum /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so
qvm-create --class AppVM --template fedora-44-xfce --label red $VM >/dev/null 2>&1
qvm-prefs $VM netvm ""
qvm-start $VM; echo "start rc=$?"
ID=$(xl domid $VM); echo "domid=$ID"
say "dom0 view of the frontend key and the real backend's sector-size"
xenstore-ls -p /local/domain/$ID/device/vbd/51712 | grep -E "^backend "
xenstore-read /local/domain/0/backend/vbd/$ID/51712/physical-sector-size
say "stock domblkstat before"
virsh -c xen:/// domblkstat $VM xvda | grep -E "rd_req|rd_bytes"
say "in the qube as root: point the frontend backend key at a guest-owned node with physical-sector-size 1048576"
qvm-run -p -u root $VM "command -v xenstore-write; xenstore-write device/vbd/51712/backend /local/domain/$ID/data/fake data/fake/physical-sector-size 1048576; xenstore-read device/vbd/51712/backend; echo guest rc=\$?" </dev/null
say "stock domblkstat after"
virsh -c xen:/// domblkstat $VM xvda | grep -E "rd_req|rd_bytes"
xenstore-read /local/domain/$ID/device/vbd/51712/backend
qvm-shutdown --wait --timeout 120 $VM; qvm-remove -f $VM; echo "removed rc=$?"
