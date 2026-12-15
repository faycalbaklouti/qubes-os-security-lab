#!/bin/bash
set -eu
cd /srv/qubes-lab/runs/EXP-U25
{
echo 'set -u'
echo 'echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"'
echo 'qvm-check -q e2e-u25-bmd 2>/dev/null || qvm-create --class AppVM --template fedora-41-xfce --label red --prop netvm="" --prop memory=500 --prop maxmem=800 e2e-u25-bmd 2>&1'
echo 'qvm-check -q e2e-u25-bfs 2>/dev/null || qvm-create --class AppVM --template fedora-41-xfce --label red --prop netvm="" --prop memory=500 --prop maxmem=800 e2e-u25-bfs 2>&1'
echo 'timeout 400 qvm-start e2e-u25-bmd e2e-u25-bfs 2>&1'
python3 bin/mkplant.py blobs/md-u25.img e2e-u25-bmd volatile
python3 bin/mkplant.py blobs/btrfs-fsid-a84b599f-0fe8-4b94-bff8-c72be0f26a13.img e2e-u25-bfs volatile
echo 'sleep 5; for d in /dev/mapper/qubes_dom0-vm--e2e--u25--bmd--volatile@crypt /dev/mapper/qubes_dom0-vm--e2e--u25--bfs--volatile@crypt; do echo "-- $d"; udevadm info -q property -n $d | grep -E "^(ID_FS_TYPE|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE|SYSTEMD_READY)=" | paste -sd" "; done'
echo 'echo "## private volumes (thin LVs) of the same qubes"; for d in /dev/mapper/qubes_dom0-vm--e2e--u25--bmd--private /dev/mapper/qubes_dom0-vm--e2e--u25--bfs--private; do [ -e $d ] && echo "$d $(udevadm info -q property -n $d | grep -E "^(ID_FS_TYPE|DM_UDEV_DISABLE_DISK_RULES_FLAG)=" | paste -sd" ")"; done'
echo 'echo "## /proc/mdstat"; cat /proc/mdstat; echo "## btrfs registered by the kernel"; ls /sys/fs/btrfs/ 2>&1; btrfs filesystem show 2>&1 | head -5'
echo 'echo "## pvs (devices file)"; pvs --nohints -o pv_name,vg_name 2>&1 | grep -v -E "^  WARNING"'
echo 'qvm-kill e2e-u25-bmd e2e-u25-bfs 2>/dev/null; qvm-remove -f e2e-u25-bmd e2e-u25-bfs 2>&1 | tail -1'
} > logs-gen/B10.sh
