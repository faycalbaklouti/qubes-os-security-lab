#!/bin/bash
# First R4.3 boot: stage 4, then stages 5 and 6. Usage: stage456.sh official|patched
set -u
T=/root/t; ARM=$1
. $T/lib.sh
echo "## stages 4-6 arm=$ARM start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
if [ "$ARM" = patched ]; then
    sha256sum $T/qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch.rpm
    rpm -Uvh $T/qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch.rpm; echo "rpm -U rc=$?"
fi
rpm -q qubes-dist-upgrade; rpm -V qubes-dist-upgrade && echo "rpm -V clean"
sha256sum /usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
wait_written sys-net; wait_written work
bash $T/observe.sh FIRST-R4.3-BOOT-BEFORE-STAGE-4
echo "## qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade --keep-running work --assumeyes"
qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade --keep-running work --assumeyes < /dev/null > $T/run/s4.raw 2>&1
rc4=$?
echo "## stage 4 exit status: $rc4 $(date -u +%FT%TZ)"
python3 $T/clean-log.py $T/run/s4.raw > $T/run/s4.clean
grep -n -E '^-+> ?\(STAGE|^-+> |^INFO|^WARNING|^ERROR|Complete!|upgrade failed' $T/run/s4.clean | cut -c1-200
bash $T/observe.sh AFTER-STAGE-4-BEFORE-STAGE-5
echo "## qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes"
qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes < /dev/null > $T/run/s56.raw 2>&1
rc56=$?
echo "## stages 5-6 exit status: $rc56 $(date -u +%FT%TZ)"
python3 $T/clean-log.py $T/run/s56.raw > $T/run/s56.clean
cat $T/run/s56.clean | cut -c1-240
echo "## dom0 snapshot left: $(lvs --noheadings -o lv_name qubes_dom0 2>/dev/null | grep -c Qubes42UpgradeBackup); /boot backup left: $(ls -d /boot/qubes42upgrade-backup 2>/dev/null | wc -l)"
bash $T/observe.sh AFTER-STAGE-6
[ "$rc4" = 0 ] && [ "$rc56" = 0 ]
