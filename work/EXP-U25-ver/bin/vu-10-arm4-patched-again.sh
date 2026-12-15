#!/bin/bash
# EXP-U25-ver, finding 01, fourth arm. The revert arm left this system as the official upgrade leaves it (sys-net's
# volume in the devices file). Here the patched package goes back in and stage 5 runs again from the same starting
# point (no devices file), with the real tool. The regression checks and the second-pool control follow after a reboot.
set -u
R=/root/ver; DF=/etc/lvm/devices/system.devices
echo "## TAG=VU-10-ARM4-PATCHED-AGAIN start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sha256sum $R/qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch.rpm
rpm -Uvh $R/qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch.rpm 2>&1 | tail -2
rpm -q qubes-dist-upgrade; rpm -V qubes-dist-upgrade && echo "rpm -V clean"
grep -n 'import_lvm_devices' /usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
echo "## devices file before (left by the revert arm):"; grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//; s/^/   /'
rm -f $DF; echo "## devices file removed; running: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "## sys-net: $(timeout 60 qvm-run -p -u root sys-net 'dmesg | grep "ver: guest PV" | tail -1' 2>/dev/null)"
qubes-dist-upgrade --releasever=4.3 --finalize --skip-template-upgrade --skip-standalone-upgrade --assumeyes < /dev/null > /root/ver/run/vu10-finalize.out 2>&1
rc=$?
grep -E '^(--->|-->|INFO|WARNING|ERROR)|devices file|Added [0-9]+ devices|global_filter' /root/ver/run/vu10-finalize.out
echo "## patched finalize rc=$rc end=$(date -u +%FT%TZ)"
bash /root/ver/vu-02-observe-lvm.sh ARM4-PATCHED-AGAIN-POST-STAGE5
echo "VU-10 DONE $(date -u +%FT%TZ)"
exit $rc
