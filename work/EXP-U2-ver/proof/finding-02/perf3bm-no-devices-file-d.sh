#!/bin/bash
# EXP-U2-02 debug 2: hints / devices-file behaviour
Q=e2e-u2v-lvm
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
set -x
qvm-start --skip-if-running $Q
qvm-run -p -u root $Q 'swapoff -a; cat > /tmp/pv.img; dd if=/tmp/pv.img of=/dev/xvdc bs=1M conv=notrunc oflag=direct 2>&1 | tail -1; sync' < /root/e2e/exp-u2-ver/pv-harmless.img
cat /run/lvm/hints
pvs -vvvv > /root/e2e/exp-u2-ver/pvs-vvvv.txt 2>&1
grep -nE "hint|devices file|devicesfile|system.devices|loop7|pvs_online|online" /root/e2e/exp-u2-ver/pvs-vvvv.txt | head -60
pvs --nohints -o pv_name,vg_name 2>&1
vgs --nohints 2>&1
lvmconfig --type full devices/hints global/event_activation devices/obtain_device_list_from_udev devices/external_device_info_source 2>&1
qvm-shutdown --wait $Q
