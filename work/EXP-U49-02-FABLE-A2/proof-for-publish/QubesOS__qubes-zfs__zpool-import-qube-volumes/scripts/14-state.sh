#!/bin/bash
echo "### 14-state $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) uptime=$(cut -d' ' -f1 /proc/uptime)"
rpm -q qubes-release qubes-core-dom0 qubes-core-dom0-linux xen-hypervisor kernel-latest kernel zfs zfs-dkms libzfs7 2>&1 | paste -sd' '
LIB=$(rpm -ql libzfs7 | grep 'libzfs\.so\.7\.')
echo "libzfs: $(sha256sum $LIB | cut -c1-64) built on $(rpm -q --qf '%{BUILDHOST}' libzfs7)"
rpm -V zfs libzfs7 libzpool7 libnvpair3 libuutil3 && echo "rpm -V: clean"
echo "pools imported: $(zpool list -H -o name | paste -sd' ')"
qvm-ls --raw-data --fields NAME,STATE,CLASS | grep -E 'untrusted|sys-' | paste -sd' '
ls -la /root/zfs-test /root/zfs-test/blobs /root/zfs-test/filevdev /root/zfs-test/rpms 2>&1 | head -40
qvm-pool list 2>&1
lsblk -d -o NAME,SIZE,SERIAL | grep -v -E '^(loop|zd)'
cat /sys/kernel/mm/ksm/run 2>/dev/null
echo STATE_DONE
