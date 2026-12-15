#!/bin/bash
set -e
LAB=u49v; VM=/srv/e2e/$LAB/vm
[ -f $VM/extdisk.qcow2 ] || qemu-img create -q -f qcow2 $VM/extdisk.qcow2 2G
/srv/e2e/scripts/qmp.py $LAB cmd '{"execute":"blockdev-add","arguments":{"driver":"qcow2","node-name":"extdisk","discard":"unmap","file":{"driver":"file","filename":"/srv/e2e/u49v/vm/extdisk.qcow2"}}}'
/srv/e2e/scripts/qmp.py $LAB cmd '{"execute":"device_add","arguments":{"driver":"scsi-hd","bus":"scsi0.0","drive":"extdisk","id":"extdiskdev","serial":"U49VEXTDISK","scsi-id":2}}'
sleep 3
ssh -F $VM/mux/ssh_config -o ControlMaster=no -S $VM/mux/dom0.cm dom0-master 'lsblk -d -o NAME,SIZE,SERIAL | grep -v loop; ls -l /dev/disk/by-id/ | grep -i U49VEXTDISK'
