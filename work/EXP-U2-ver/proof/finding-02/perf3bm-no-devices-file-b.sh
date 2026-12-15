#!/bin/bash
# EXP-U2-02 live (perf3bm, no system.devices): guest writes a PV header onto its own volatile disk
Q=e2e-u2v-lvm
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
set -x
sha256sum /root/e2e/exp-u2-ver/pv-harmless.img
qvm-start --skip-if-running $Q
losetup -l | grep "$Q"
: "=== dom0 view before ==="
pvs -o pv_name,vg_name,pv_uuid 2>&1; vgs -o vg_name,vg_uuid,pv_count,lv_count 2>&1
: "=== guest (root in its own qube) writes 2 MiB onto its own volatile disk xvdc ==="
qvm-run -p -u root $Q 'swapoff -a; cat > /tmp/pv.img; dd if=/tmp/pv.img of=/dev/xvdc bs=1M conv=notrunc oflag=direct 2>&1 | tail -1; sync' < /root/e2e/exp-u2-ver/pv-harmless.img
: "=== dom0 view after (plain reporting commands, nothing activated) ==="
pvs -o pv_name,vg_name,pv_uuid 2>&1
vgs -o vg_name,vg_uuid,pv_count,lv_count 2>&1
lvs -o vg_name,lv_name,lv_size,lv_attr u2v_guestvg 2>&1
: "=== what qubesd itself asks lvm (qubes/storage/lvm.py init_cache command) ==="
lvs --noheadings -o vg_name,pool_lv,name,lv_size,data_percent,lv_attr,origin,lv_metadata_size,metadata_percent --units b --separator ";" 2>&1 | grep -c . 
lvs --noheadings -o vg_name,pool_lv,name,lv_size,data_percent,lv_attr,origin,lv_metadata_size,metadata_percent --units b --separator ";" 2>&1 | grep -i guest
: "=== udev properties of the loop device (blkid not run on it) ==="
L=$(losetup -l -n -O NAME,BACK-FILE | awk -v q="$Q/volatile.img" 'index($2,q){print $1}'); echo "loop=$L"
udevadm info -q property $L | grep -E "DM_UDEV_DISABLE|UDEV_DISABLE|ID_FS|UDISKS|QUBES"
dmsetup ls | grep -i guest || echo "no guest LV active in dom0"
: "=== cleanup: shut the qube down, loop devices go away ==="
qvm-shutdown --wait $Q
pvs -o pv_name,vg_name 2>&1; vgs -o vg_name 2>&1
