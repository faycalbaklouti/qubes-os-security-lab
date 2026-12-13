#!/bin/bash
set -u
echo "## TAG=ARM1-STAGE456 start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-dist-upgrade; rpm -V qubes-dist-upgrade && echo "rpm -V clean"
bash /root/ver/vu-02-observe-lvm.sh ARM1-FIRST-R43-BOOT-PRE-STAGE5
qubes-dist-upgrade --releasever=4.3 --all-post-reboot --assumeyes < /dev/null
rc=$?
echo "## stage456 rc=$rc end=$(date -u +%FT%TZ)"
echo "## stage 5 LVM lines from /var/log/qubes-dist-upgrade.log:"
grep -n -E 'STAGE 5|LVM devices|vgimportdevices|lvmdevices|Added|global_filter|WARNING|ERROR' /var/log/qubes-dist-upgrade.log 2>/dev/null | tail -25 || true
bash /root/ver/vu-02-observe-lvm.sh ARM1-POST-STAGE5-PRE-REBOOT
exit $rc
