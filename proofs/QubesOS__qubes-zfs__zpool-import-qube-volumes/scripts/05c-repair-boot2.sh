#!/bin/bash
echo "### 05c-repair-boot2 $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
journalctl -b --no-pager | grep -E "ordering cycle|to break ordering cycle" | head -8
systemctl --failed --no-pager --no-legend | head -10
echo "systemd-tmpfiles-setup: $(systemctl is-active systemd-tmpfiles-setup.service)"
ls -ld /run/qubes
systemd-tmpfiles --create 2>&1 | tail -3
ls -ld /run/qubes; ls /run/qubes | grep -E "xl-lock|empty"
zpool list -H -o name
systemctl restart qubesd && sleep 5 && systemctl is-active qubesd
qvm-start untrusted-zfs && echo "untrusted-zfs started" && qvm-shutdown --wait --timeout 240 untrusted-zfs
qvm-start untrusted-file && echo "untrusted-file started"
losetup -a | grep untrusted-file | sed 's/([0-9]*)//'
B=/root/zfs-test/blobs
qvm-run -p -u root untrusted-file 'cat > /tmp/pool.img' < $B/evilf.img
qvm-run -p -u root untrusted-file 'dd if=/tmp/pool.img of=/dev/xvdb bs=1M conv=fsync status=none && sync && rm /tmp/pool.img && echo "written to /dev/xvdb from inside the qube"'
qvm-shutdown --wait --timeout 240 untrusted-file
qvm-ls --raw-data --fields NAME,STATE untrusted-lvm untrusted-zfs untrusted-eph untrusted-file
echo "REPAIR_DONE"
