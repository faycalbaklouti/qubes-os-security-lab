#!/bin/bash
# Stage 5 again on the Btrfs system that was upgraded with this change. Each run is the real --finalize of the
# installed package; --skip-template-upgrade --skip-standalone-upgrade only leaves out its per-template step.
set -u
T=/root/t
. $T/lib.sh
OFF=$T/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm; PAT=$T/qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch.rpm
use() { rpm -U --oldpackage --quiet "$1"; echo "   installed: $(rpm -q qubes-dist-upgrade)"; }
fresh() { rm -f $DF /run/lvm/hints; echo "   devices file removed"; }
seen() { echo "   vgs as dom0 uses LVM now: $(vgs "${NH[@]}" --noheadings -o vg_name 2>&1 | sed 's/^ *//' | paste -sd' ')"; }
echo "## stage 5 cases without LVM in dom0 start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
echo "root filesystem: $(findmnt -no SOURCE,FSTYPE /)"
wait_written sys-net; wait_written work
echo "running: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "devices file at the start:"; ls -la $DF 2>&1 | sed 's/^/   /'; devfile
echo "every PV dom0 could scan: $(pvs "${NH[@]}" --devicesfile '' --noheadings -o pv_name,vg_name 2>&1 | sed 's/^ *//' | paste -sd';')"

echo; echo "=== 1: devices file removed, official package"
fresh; use $OFF; finalize; echo "devices file:"; devfile; seen
echo; echo "=== 2: devices file removed, this change"
fresh; use $PAT; finalize; echo "devices file:"; ls -la $DF 2>&1 | sed 's/^/   /'; devfile; seen
echo; echo "=== 3: this change again, on the file it has just written"
finalize; echo "devices file:"; devfile; seen
lvmdevices --check 2>&1 | sed 's/^ */   | /'; echo "   lvmdevices --check rc=${PIPESTATUS[0]}"
echo; echo "=== 4: this change on the file the official package writes"
fresh; use $OFF; finalize; echo "devices file after the official package:"; devfile
use $PAT; finalize; echo "devices file after this change:"; devfile; seen
echo; echo "=== end state: devices file removed, this change"
fresh; finalize; echo "devices file:"; devfile; seen
echo "BTRFS CASES DONE $(date -u +%FT%TZ)"
