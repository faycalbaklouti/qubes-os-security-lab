#!/bin/bash
# EXP-U2-02 live (perf3bm, no system.devices): does dom0 lvm read a PV that a guest wrote on its own file-pool disk?
Q=e2e-u2v-lvm
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q lvm2 qubes-core-dom0 qubes-core-dom0-linux
ls -la /etc/lvm/devices/
lvmconfig --type full devices/use_devicesfile devices/global_filter devices/scan_lvs
set -x
qvm-check -q $Q 2>/dev/null || qvm-create -C AppVM -t fedora-44-xfce -l red -P varlibqubes --prop memory=400 --prop maxmem=400 --prop netvm= --prop vcpus=1 $Q
qvm-volume info $Q:private | head -4
: "=== before the qube runs ==="
pvs -o pv_name,vg_name,pv_uuid 2>&1; vgs -o vg_name,vg_uuid,pv_count,lv_count 2>&1
qvm-start $Q
qvm-run -p -u root $Q 'rpm -q lvm2; lsblk -o NAME,SIZE,TYPE,MOUNTPOINT | head -12'
losetup -l | grep -i "$Q"
