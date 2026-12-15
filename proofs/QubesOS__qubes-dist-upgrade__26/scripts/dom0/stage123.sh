#!/bin/bash
# Stages 1 to 3 with the official package from the R4.2 repository.
set -u
T=/root/t
echo "## stages 1-3 start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qubes-dom0-update -y qubes-dist-upgrade < /dev/null > $T/run/install-tool.raw 2>&1; echo "qubes-dom0-update qubes-dist-upgrade rc=$?"
python3 $T/clean-log.py $T/run/install-tool.raw 2>/dev/null | tail -8
rpm -q qubes-dist-upgrade xinput; rpm -V qubes-dist-upgrade && echo "rpm -V clean"
rpm -q --qf 'signature: %{SIGPGP:pgpsig}\n' qubes-dist-upgrade
sha256sum /usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
bash $T/observe.sh R4.2-BEFORE-THE-UPGRADE
echo "## qubes-dist-upgrade --releasever=4.3 --all-pre-reboot --keep-running work --assumeyes"
qubes-dist-upgrade --releasever=4.3 --all-pre-reboot --keep-running work --assumeyes < /dev/null > $T/run/s123.raw 2>&1
rc=$?
echo "## stages 1-3 exit status: $rc end=$(date -u +%FT%TZ)"
python3 $T/clean-log.py $T/run/s123.raw > $T/run/s123.clean
echo "raw output: $(wc -c < $T/run/s123.raw) bytes, sha256 $(sha256sum < $T/run/s123.raw | cut -c1-16)"
grep -n -E '^-+> ?\(STAGE|^INFO|^WARNING|^ERROR|Complete!|upgrade failed' $T/run/s123.clean | cut -c1-200
tail -5 $T/run/s123.clean | cut -c1-200
bash $T/observe.sh AFTER-STAGE-3-BEFORE-THE-REBOOT
exit $rc
