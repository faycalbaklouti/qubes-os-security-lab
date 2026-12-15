#!/bin/bash
# Two follow-up captures on the system that was upgraded with this change.
set -u
T=/root/t
. $T/lib.sh
OFF=$T/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm; PAT=$T/qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch.rpm
use() { rpm -U --oldpackage --quiet "$1"; echo "   installed: $(rpm -q qubes-dist-upgrade)"; }
fresh() { rm -f $DF /run/lvm/hints; echo "   devices file removed"; }
echo "## follow-up start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-dist-upgrade lvm2 | paste -sd' '
echo "=== 1: the first two versions of the devices file that LVM kept from stage 5 of the upgrade"
ls -la --time-style=full-iso /etc/lvm/devices/backup/ | sed -n 2,6p
for f in $(ls /etc/lvm/devices/backup/ | sort | head -2); do echo "--- $f"; cat "/etc/lvm/devices/backup/$f"; done
echo "=== 2: lvm.conf sets a global_filter: stage 5 with the official package and with this change"
cp -a /etc/lvm/lvm.conf $T/lvm.conf.saved
sed -i '0,/^devices {/s##devices {\n\tglobal_filter = [ "a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|", "r|.*|" ]#' /etc/lvm/lvm.conf
echo "   lvm.conf now has: $(lvmconfig --typeconfig current | grep '^\s*global_filter=')"
for p in $OFF $PAT; do
    fresh; use "$p"; finalize; echo "devices file:"; devfile
    echo "   lines of the whole output of that run that mention global_filter:"
    python3 $T/clean-log.py $T/run/finalize.raw 2>/dev/null | grep -n -i 'global_filter' | sed 's/^/   | /'
done
cp -a $T/lvm.conf.saved /etc/lvm/lvm.conf
echo "   lvm.conf put back: global_filter set: $(lvmconfig --typeconfig current | grep -c '^\s*global_filter=')"
echo "=== end state"
fresh; use $PAT; finalize; echo "devices file:"; devfile
echo "FOLLOW-UP DONE $(date -u +%FT%TZ)"
