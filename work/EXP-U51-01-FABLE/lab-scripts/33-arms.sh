#!/bin/bash
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
cd /root/gui-permissions-test
mkdir -p invalid-run-2 && mv run-*.log files-* invalid-run-2/ 2>/dev/null
P=rpms/qubes-mgmt-salt-dom0-virtual-machines
bash ./run-arms.sh $P-4.4.0-1.main.fc41.noarch.rpm $P-4.4.0-1.fix.fc41.noarch.rpm $P-4.4.0-1.reverted.fc41.noarch.rpm $P-4.3.19-1.fix43.fc41.noarch.rpm $P-4.3.19-1.fc41.noarch.rpm
date -u +%FT%TZ
