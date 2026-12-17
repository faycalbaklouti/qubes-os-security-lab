#!/bin/bash
echo "### 04-zfs-245 $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
zpool list -H -o name 2>&1
cat > /root/zfs-test/run/zfs-245-job.sh <<'EOF'
#!/bin/bash
exec > /root/zfs-test/logs/zfs-245.log 2>&1 < /dev/null
echo "start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r)"
qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing zfs zfs-dkms libzfs7 libzpool7 libnvpair3 libuutil3
echo "UPGRADE_RC=$?"
date -u +%FT%TZ
rpm -q zfs zfs-dkms libzfs7 libzpool7 libnvpair3 libuutil3 zfs-dracut
dkms status
modprobe -r zfs && modprobe zfs && echo "MODULE_RELOADED $(cat /sys/module/zfs/version)"
echo UPGRADE_DONE
EOF
chmod +x /root/zfs-test/run/zfs-245-job.sh
setsid nohup /root/zfs-test/run/zfs-245-job.sh > /dev/null 2>&1 < /dev/null &
echo "zfs 2.4.5 upgrade job started pid $!"
