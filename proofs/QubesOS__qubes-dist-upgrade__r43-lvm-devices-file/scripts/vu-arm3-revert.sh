#!/bin/bash
set -u
echo "## TAG=ARM3-REVERT start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "## revert qubes-dist-upgrade back to official signed 4.2.5-1.fc41"
rpm -K /root/ver/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm
rpm -Uvh --oldpackage /root/ver/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm
rpm -q qubes-dist-upgrade; rpm -V qubes-dist-upgrade && echo "rpm -V clean"
grep -n 'vgimportdevices' /usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
echo "## remove devices file created by Arm 2 so reverted stage 5 runs from the pre-stage-5 state"
rm -f /etc/lvm/devices/system.devices
ls -la /etc/lvm/devices/ 2>&1 || true
echo "## running qubes (sys-net still running with ver_guestvg on @crypt): $(qvm-ls --running --raw-list | paste -sd' ')"
qubes-dist-upgrade --releasever=4.3 --finalize --skip-template-upgrade --skip-standalone-upgrade --assumeyes < /dev/null
rc=$?
echo "## reverted finalize rc=$rc end=$(date -u +%FT%TZ)"
bash /root/ver/vu-02-observe-lvm.sh ARM3-REVERTED-POST-STAGE5
exit $rc
