#!/bin/bash
set -e
LAB=u49; VM=/srv/e2e/$LAB/vm
/srv/e2e/scripts/qmp.py $LAB cmd '{"execute":"blockdev-add","arguments":{"driver":"qcow2","node-name":"zdisk","discard":"unmap","file":{"driver":"file","filename":"/srv/e2e/u49/vm/zdisk.qcow2"}}}'
/srv/e2e/scripts/qmp.py $LAB cmd '{"execute":"device_add","arguments":{"driver":"scsi-hd","bus":"scsi0.0","drive":"zdisk","id":"zdiskdev","serial":"EXPU49ZDISK","scsi-id":1}}'
sleep 3
python3 /srv/e2e/scripts/dom0-exec.py $LAB 'lsblk -d -o NAME,SIZE,SERIAL,TYPE | grep -v loop' 30
