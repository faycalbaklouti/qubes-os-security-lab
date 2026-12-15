#!/bin/bash
echo "### 05a-fix-timeout $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
pkill -f /root/exp-u49-ver/run/05-plant.sh && echo "stopped old 05-plant.sh"
sleep 2
ps -ef | grep -E 'qvm-(run|start|shutdown)' | grep -v grep | cut -c1-120
for q in e2e-u49v-att1 e2e-u49v-att2; do
  qvm-check -q --running $q 2>/dev/null && qvm-kill $q
  qvm-prefs $q qrexec_timeout 600
  qvm-prefs $q qrexec_timeout
done
tail -5 /var/log/xen/console/guest-e2e-u49v-att1.log
qvm-ls --raw-data --fields NAME,STATE e2e-u49v-att1 e2e-u49v-att2
