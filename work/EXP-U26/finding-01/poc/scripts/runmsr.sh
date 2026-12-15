#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
LS=$W/labssh.sh
OUT=$W/lab/14-hvmmsr-nested
mkdir -p $OUT
$LS 'bash -s' > $OUT/run.log 2>&1 << 'DOM0'
set -u
D=/root/completion-20261212/EXP-U26
echo "== lab dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rpm -q xen-hypervisor; xl dmesg | grep -i xenoprof
sha256sum $D/xtf/tests/expu26-hvmmsr/test-hvm64-expu26-hvmmsr
cat > $D/msr.cfg << CFG
name = "e2e-u26-msr"
type = "pvh"
vcpus = 1
memory = 64
kernel = "$D/xtf/tests/expu26-hvmmsr/test-hvm64-expu26-hvmmsr"
on_reboot = "destroy"
on_poweroff = "destroy"
CFG
rm -f /var/log/xen/console/guest-e2e-u26-msr.log
xl create $D/msr.cfg >/dev/null 2>&1; echo "create rc=$?"
for i in $(seq 1 30); do xl domid e2e-u26-msr >/dev/null 2>&1 || break; sleep 1; done
xl destroy e2e-u26-msr 2>/dev/null; sleep 1
cat /var/log/xen/console/guest-e2e-u26-msr.log | sed -e 's/^/  | /'
xl list | grep -c e2e-u26
DOM0
cat $OUT/run.log
