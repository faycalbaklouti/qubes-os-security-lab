#!/bin/bash
set -u
echo "## TAG=ARM1-STAGE23 start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -K /root/ver/qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm
rpm -Uvh /root/ver/qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm
rpm -q qubes-dist-upgrade; rpm -V qubes-dist-upgrade && echo "rpm -V clean"
echo "## running before stage 2-3: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "## sys-net dmesg marker:"
timeout 60 qvm-run -p -u root sys-net 'dmesg | grep "ver: guest PV" | tail -2' 2>&1 || true
qubes-dist-upgrade --releasever=4.3 --release-upgrade --dist-upgrade --assumeyes < /dev/null
rc=$?
echo "## stage23 rc=$rc end=$(date -u +%FT%TZ)"
bash /root/ver/vu-02-observe-lvm.sh ARM1-POST-STAGE3-PRE-REBOOT
exit $rc
