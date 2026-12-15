#!/bin/bash
# EXP-U25-ver, finding 02, fresh R4.3.2 install on Btrfs. One more build of draft QubesOS/qubes-core-admin-linux#246,
# with two tokens changed (release 1.5.pr246e): the existing rule reads the backing file with ATTRS instead of ATTR,
# so a partition follows its whole device, and the new empty-loop rule is limited to whole devices.
# Same PoC, the same four cases, and the nine dom0 list tests of draft qubes-core-admin#805 (test_003 also with
# `udevadm settle` after `losetup -d`). The official signed package is restored at the end.
set -u
R=/root/ver; I=/root/ver-img; X=/root/ver-excl
OFF=$R/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
P246E=$R/qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64.rpm
RULES=/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
V=e2e-u25v-victim; RD=e2e-u25v-reader
hdr() { echo; echo "================ $* ================"
  echo "where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  echo "package: $(rpm -q qubes-core-dom0-linux)   rules sha256: $(sha256sum $RULES | cut -c1-16)   rpm -V: $(rpm -V qubes-core-dom0-linux >/dev/null 2>&1 && echo clean || echo CHANGED)"; }
blk() { qvm-block list 2>&1 | grep -E "$1" || echo "(no matching entry)"; }
props() { udevadm info -q property -n "$1" 2>&1 | grep -E '^(DEVTYPE|MAJOR|QUBES_EXPORT_BLOCK_DEVICE|DM_UDEV_DISABLE_DISK_RULES_FLAG)=' | paste -sd' '; }
wait_qrexec() { local i; for i in $(seq 1 150); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "WARN: qrexec wait timed out for $1"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 180 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
inst() { rpm -Uvh --oldpackage --replacepkgs "$1" >/dev/null 2>&1; rpm -q qubes-core-dom0-linux
  udevadm control --reload-rules; udevadm verify $RULES 2>&1 | tail -2 | paste -sd' '; }
clean_db() { local k; for k in $(qubesdb-list /qubes-block-devices/ 2>/dev/null | grep '/desc$'); do
    qubesdb-rm "/qubes-block-devices/${k%/desc}/" 2>/dev/null || true; done; qubesdb-write /qubes-block-devices ''; udevadm settle; }
mkq() { qvm-check -q "$1" 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 "$1"; }
part_case() {
  local L N
  echo "-- $1: $2"
  L=$(losetup -P -f --show "$2"); N=${L#/dev/}; udevadm settle; sleep 1
  echo "   $L: $(props $L)"
  echo "   ${L}p1: $(props ${L}p1)"
  echo "   qvm-block:"; blk "dom0:${N}(p1)? "
  losetup -d $L; udevadm settle; sleep 1
  echo "   after losetup -d:"; blk "dom0:${N}(p1)? "
}

echo "## TAG=VB-10-PARTITIONS-FOLLOW-PARENT start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-utils systemd-udev | paste -sd' '
sha256sum $OFF $P246E
mkdir -p $I $X; touch $X/.qubes-exclude-block-devices
for n in 1 2 3 4; do rm -f $I/photos-$n.img; truncate -s 16M $I/photos-$n.img; done
rm -f $I/part.img; truncate -s 32M $I/part.img
printf 'label: dos\nstart=2048, size=32768, type=83\n' | sfdisk -q $I/part.img
cp --sparse=always $I/part.img $X/part.img
inst $OFF; clean_db
mkq $V; mkq $RD; stop_vm $V; stop_vm $RD
cp --sparse=always $I/part.img /var/lib/qubes/appvms/$V/ver-part.img
timeout 900 qvm-start $V; echo "victim start rc=$?"; wait_qrexec $V
timeout 120 qvm-run -p -u root $V 'echo VER-VICTIM-PRIVATE-MARKER > /rw/ver-marker.txt; sync; cat /rw/ver-marker.txt'
stop_vm $V
timeout 900 qvm-start $RD; echo "reader start rc=$?"; wait_qrexec $RD

hdr "install draft #246 with the two tokens changed (1.5.pr246e)"
inst $P246E
diff <(rpm2cpio $OFF | cpio -i --quiet --to-stdout .$RULES) $RULES

hdr "PoC with 1.5.pr246e"
L=(); for n in 1 2 3 4; do L+=("$(losetup -f --show $I/photos-$n.img)"); done
udevadm settle; sleep 1; echo "loops: ${L[*]}"
names=$(printf '%s|' "${L[@]#/dev/}"); names="dom0:(${names%|}) "
blk "$names"
losetup -d "${L[@]}"; udevadm settle; sleep 1
echo "qvm-block list after losetup -d:"; blk "$names"
stale=$(qvm-block list 2>&1 | grep -cE "$names")
timeout 900 qvm-start $V; echo "victim start rc=$?"; wait_qrexec $V; udevadm settle; sleep 1
losetup -l -n -O NAME,BACK-FILE | grep -E "$V" | sort
v=$(losetup -l -n -O NAME,BACK-FILE | awk -v q="$V/private" 'index($2, q) {print $1; exit}'); v=${v#/dev/}
qvm-block attach --ro $RD "dom0:$v" 2>&1; arc=$?
[ $arc -eq 0 ] && qvm-block detach $RD "dom0:$v" 2>&1
echo "RESULT [1.5.pr246e]: stale entries after losetup -d = $stale of 4; attach of dom0:$v (the victim's private volume) rc=$arc"
stop_vm $V

hdr "1.5.pr246e: cases where the rules differ"
F=$(losetup -f); N=${F#/dev/}
echo "-- D1 add event on a loop node that has no backing file: $F"
udevadm trigger --action=add --subsystem-match=block --sysname-match="$N"; udevadm settle; sleep 1
echo "   $F: $(props $F)"
part_case "D2 partitioned user image (losetup -P)" $I/part.img
part_case "D3 the same image in a directory marked .qubes-exclude-block-devices" $X/part.img
part_case "D4 the same image under a qube's directory (path matches */appvms/*/*.img*)" /var/lib/qubes/appvms/$V/ver-part.img
clean_db; stop_vm $RD

SP=$(python3 -c 'import os, qubes.tests.integ as m; print(os.path.dirname(m.__file__))')
cp $R/devices_block_pr805.py $SP/devices_block_pr805.py
python3 - "$R/devices_block_pr805.py" "$SP/devices_block_pr805s.py" <<'PY'
import sys
s = open(sys.argv[1]).read()
old = '"losetup -d $loopdev".format(path=self.img_path),'
new = '"losetup -d $loopdev; udevadm settle".format(path=self.img_path),'
assert s.count(old) == 1, s.count(old)
open(sys.argv[2], "w").write(s.replace(old, new))
PY
cat > $R/run-one-test.py <<'PY'
import importlib
import sys
import unittest

module = importlib.import_module("qubes.tests.integ." + sys.argv[1])
suite = unittest.TestSuite([module.TC_00_List(sys.argv[2])])
result = unittest.TextTestRunner(verbosity=2).run(suite)
sys.exit(0 if result.wasSuccessful() else 1)
PY
hdr "1.5.pr246e: dom0 list tests of draft qubes-core-admin#805"
systemctl stop qubesd; sleep 2
one() { local out rc sum
  clean_db
  out=$(cd /root && PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 $R/run-one-test.py $1 $2 2>&1); rc=$?
  sum=$(echo "$out" | grep -E '^(OK|FAILED)' | tail -1)
  echo "   $2${3:-}: ${sum:-no summary} (rc=$rc)"
  if [ $rc -ne 0 ]; then echo "$out" | grep -E '^AssertionError' | head -1 | cut -c1-200 | sed 's/^/        /'; fi
  losetup -j /tmp/test.img 2>/dev/null | cut -d: -f1 | xargs -r losetup -d 2>/dev/null; rm -f /tmp/test.img; udevadm settle; }
for t in test_000_list_loop test_001_list_loop_mounted test_003_list_loop_detached test_010_list_dm test_011_list_dm_mounted test_012_list_dm_delayed test_013_list_dm_removed test_020_list_loop_partition test_021_list_loop_partition_mounted; do
  one devices_block_pr805 $t
done
one devices_block_pr805s test_003_list_loop_detached " (with udevadm settle after losetup -d)"
clean_db
systemctl start qubesd; for i in $(seq 1 60); do qvm-ls dom0 >/dev/null 2>&1 && break; sleep 2; done
echo "   qubesd: $(systemctl is-active qubesd)"

echo; echo "## cleanup"
rm -f $SP/devices_block_pr805.py $SP/devices_block_pr805s.py $R/run-one-test.py; echo "test copies removed: $(ls $SP | grep -c pr805) left"
rm -f /var/lib/qubes/appvms/$V/ver-part.img; rm -rf $X $I
qvm-remove -f $V $RD 2>&1 | tail -1
inst $OFF; clean_db
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux clean"; rpm -K $OFF
losetup -l | grep -E 'ver-|test.img' || echo "no test loop left bound"
echo "qubes left: $(qvm-ls --raw-list | grep '^e2e-' | paste -sd' ')"
echo "VB-10 DONE $(date -u +%FT%TZ)"
