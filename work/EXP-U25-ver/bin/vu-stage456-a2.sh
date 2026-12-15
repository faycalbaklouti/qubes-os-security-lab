#!/bin/bash
set -u
echo "## TAG=ARM2-STAGE456 start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "## package right after stage 3 distro-sync:"
rpm -q qubes-dist-upgrade
bash /root/ver/vu-02-observe-lvm.sh ARM2-FIRST-R43-BOOT-PRE-STAGE5
echo "## reinstall patched qubes-dist-upgrade-4.2.5-1.1.u25ver (stage 3 distro-sync replaced it with repo 4.2.5-1)"
rpm -Uvh /root/ver/qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch.rpm
rpm -q qubes-dist-upgrade; rpm -V qubes-dist-upgrade && echo "rpm -V clean"
grep -n 'import_lvm_devices' /usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
qubes-dist-upgrade --releasever=4.3 --all-post-reboot --assumeyes < /dev/null
rc=$?
echo "## stage456 rc=$rc end=$(date -u +%FT%TZ)"
echo "## stage 5 LVM lines from /var/log/qubes-dist-upgrade.log:"
grep -n -E 'STAGE 5|LVM devices|vgimportdevices|lvmdevices|Added|global_filter|WARNING|ERROR' /var/log/qubes-dist-upgrade.log 2>/dev/null | tail -25 || true
bash /root/ver/vu-02-observe-lvm.sh ARM2-POST-STAGE5-PRE-REBOOT
exit $rc
