#!/bin/bash
# On the system upgraded with the official package: this change does not remove an entry that is already there.
set -u
T=/root/t
. $T/lib.sh
echo "## limit start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "devices file after the official upgrade:"; devfile
rpm -Uvh $T/qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch.rpm 2>&1 | tail -1; rpm -q qubes-dist-upgrade
echo "=== the patched package, stage 5 again"
finalize
echo "devices file:"; devfile
echo "=== the check and the removal that the description gives"
echo '$ grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices'
grep -E "@crypt|IDTYPE=loop_file" $DF
for dev in $(grep -E "@crypt|IDTYPE=loop_file" $DF | sed -E 's/.* DEVNAME=([^ ]+).*/\1/'); do
    echo "\$ lvmdevices --deldev $dev"; lvmdevices --deldev "$dev"; echo "   rc=$?"
done
echo "devices file:"; devfile
pvs "${NH[@]}" -o pv_name,vg_name 2>&1
echo "LIMIT DONE $(date -u +%FT%TZ)"
