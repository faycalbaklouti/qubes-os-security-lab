#!/bin/bash
# EXP-U2-02 debug: why does dom0 lvm not report the guest PV
Q=e2e-u2v-lvm
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
set -x
qvm-start --skip-if-running $Q
qvm-run -p -u root $Q 'swapoff -a; cat > /tmp/pv.img; dd if=/tmp/pv.img of=/dev/xvdc bs=1M conv=notrunc oflag=direct 2>&1 | tail -1; sync' < /root/e2e/exp-u2-ver/pv-harmless.img
L=$(losetup -l -n -O NAME,BACK-FILE | awk -v q="$Q/volatile.img" 'index($2,q){print $1}'); echo "loop=$L"
dd if=$L bs=512 skip=1 count=1 2>/dev/null | head -c 40 | xxd | head -3
pvs -vvvv 2>&1 | grep -E "loop7|$L|loop[0-9]" | head -40
pvs --config 'devices/use_devicesfile=0' -o pv_name,vg_name 2>&1
pvs --devices $L -o pv_name,vg_name 2>&1
lvmdevices 2>&1 | head
ls -la /run/lvm/ 2>&1
qvm-shutdown --wait $Q
