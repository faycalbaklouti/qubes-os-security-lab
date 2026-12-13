#!/bin/bash
# EXP-U25-ver, fresh R4.3.2 install on Btrfs, final run. Parts:
#  A (finding 02) draft #246 plus a whole-disk check (KERNEL=="loop*", ENV{DEVTYPE}=="disk", ...): same PoC and the
#    cases where the rules differ
#  B (finding 02) the device-listing tests of draft qubes-core-admin#805 (head cea12687), run in dom0 one test at a
#    time for four builds: official, the 3-line rule, draft #246, draft #246 plus the whole-disk check
#  C (finding 04) which processes open a running qube's loop devices: audit watches with auditd running
#  D (finding 03) the guide's steps with one extra command, in both orders, and a disk that already carries a VG
#  E (finding 05) package keys of a fresh install
# The official signed package and the fresh-install state (no devices file, auditd stopped) are restored at the end.
set -u
R=/root/ver; I=/root/ver-img; X=/root/ver-excl; DF=/etc/lvm/devices/system.devices
OFF=$R/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
P246=$R/qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm
P246D=$R/qubes-core-dom0-linux-4.3.26-1.4.pr246d.fc41.x86_64.rpm
OURS=$R/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm
RULES=/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
V=e2e-u25v-victim; RD=e2e-u25v-reader; G=e2e-u25v-g; LQ=e2e-u25v-lvmq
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
plant() { timeout 120 qvm-run -p -u root $G "cat > /tmp/blob.img; swapoff -a 2>/dev/null; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo $2" < "$1"; }
mkq() { qvm-check -q "$1" 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 "$1"; }

poc() {
  hdr "$1"
  stop_vm $V
  local L=() n names
  echo "## 1. attach four image files the documented way (losetup -f --show FILE)"
  for n in 1 2 3 4; do L+=("$(losetup -f --show $I/photos-$n.img)"); done
  udevadm settle; sleep 1; echo "loops: ${L[*]}"
  names=$(printf '%s|' "${L[@]#/dev/}"); names="dom0:(${names%|}) "
  blk "$names"
  echo "## 2. detach them (losetup -d)"
  losetup -d "${L[@]}"; udevadm settle; sleep 1
  echo "udev properties of ${L[0]} after detach: $(props ${L[0]})"
  echo "qvm-block list after detach:"; blk "$names"
  local stale; stale=$(qvm-block list 2>&1 | grep -cE "$names")
  echo "## 3. start a qube; its volumes take the lowest free loop numbers"
  timeout 900 qvm-start $V; echo "victim start rc=$?"
  wait_qrexec $V; echo "victim qrexec ready rc=$?"
  udevadm settle; sleep 1
  losetup -l -n -O NAME,BACK-FILE | grep -E "$V|vm-kernels" | sort
  echo "qvm-block list now:"; blk "$names"
  local v; v=$(losetup -l -n -O NAME,BACK-FILE | awk -v q="$V/private" 'index($2, q) {print $1; exit}'); v=${v#/dev/}
  echo "## 4. the victim's private volume is ${v:-?}; try to attach dom0:$v to another qube (read-only)"
  local arc saw=nothing
  qvm-block attach --ro $RD "dom0:$v" 2>&1; arc=$?; echo "attach rc=$arc"
  if [ $arc -eq 0 ]; then
    sleep 3
    saw=$(timeout 120 qvm-run -p -u root $RD 'lsblk -dno NAME,SIZE,RO /dev/xvdi; mkdir -p /mnt/v; mount -o ro,noload /dev/xvdi /mnt/v 2>&1 && cat /mnt/v/ver-marker.txt; umount /mnt/v 2>/dev/null' 2>&1 | tr -d '\r' | paste -sd' ')
    qvm-block detach $RD "dom0:$v" 2>&1
  fi
  echo "RESULT [$1]: stale entries after losetup -d = $stale of 4; attach of dom0:$v rc=$arc; the other qube read: $saw"
  stop_vm $V
}
part_case() {
  local L N
  echo "-- $1: $2"
  L=$(losetup -P -f --show "$2"); N=${L#/dev/}; udevadm settle; sleep 1
  echo "   $L: $(props $L)"
  echo "   ${L}p1: $(props ${L}p1)   device number (hex major:minor) $(stat -c '%t:%T' ${L}p1 2>&1)"
  echo "   qvm-block:"; blk "dom0:${N}(p1)? "
  losetup -d $L; udevadm settle; sleep 1
  echo "   after losetup -d:"; blk "dom0:${N}(p1)? "
}
cases() {
  hdr "$1: cases where the rules differ"
  stop_vm $V
  local F N
  F=$(losetup -f); N=${F#/dev/}
  echo "-- D1 add event (what every boot sends) on a loop node that has no backing file: $F"
  udevadm trigger --action=add --subsystem-match=block --sysname-match="$N"; udevadm settle; sleep 1
  echo "   $F: $(props $F)"
  part_case "D2 partitioned user image (losetup -P)" $I/part.img
  part_case "D3 the same image in a directory marked .qubes-exclude-block-devices" $X/part.img
  part_case "D4 the same image under a qube's directory (path matches */appvms/*/*.img*)" /var/lib/qubes/appvms/$V/ver-part.img
  clean_db
}

echo "## TAG=VB-08-FINAL start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; xl info 2>/dev/null | grep -E '^xen_version' | tr -s ' '
rpm -q lvm2 qubes-core-dom0 qubes-core-dom0-linux qubes-utils systemd-udev util-linux dracut audit | paste -sd' '
echo "loop.max_part=$(cat /sys/module/loop/parameters/max_part)"
sha256sum $OFF $OURS $P246 $P246D
for q in $(qvm-ls --raw-list | grep '^e2e-u25v-' | grep -vE "^($V|$RD)$"); do qvm-kill $q 2>/dev/null; qvm-remove -f $q 2>&1 | tail -1; done
mkdir -p $I $X; touch $X/.qubes-exclude-block-devices
for n in 1 2 3 4; do rm -f $I/photos-$n.img; truncate -s 16M $I/photos-$n.img; done
rm -f $I/part.img; truncate -s 32M $I/part.img
printf 'label: dos\nstart=2048, size=32768, type=83\n' | sfdisk -q $I/part.img
cp --sparse=always $I/part.img $X/part.img

echo; echo "################ part A: draft #246 plus a whole-disk check ################"
inst $OFF; clean_db
mkq $V; mkq $RD; stop_vm $V; stop_vm $RD
cp --sparse=always $I/part.img /var/lib/qubes/appvms/$V/ver-part.img
timeout 900 qvm-start $V; echo "victim start rc=$?"; wait_qrexec $V
timeout 120 qvm-run -p -u root $V 'echo VER-VICTIM-PRIVATE-MARKER > /rw/ver-marker.txt; sync; cat /rw/ver-marker.txt'
stop_vm $V
timeout 900 qvm-start $RD; echo "reader start rc=$?"; wait_qrexec $RD; echo "reader qrexec ready rc=$?"
hdr "install draft #246 plus the whole-disk check (1.4.pr246d)"
inst $P246D
diff <(rpm2cpio $P246 | cpio -i --quiet --to-stdout .$RULES) $RULES
poc "draft #246 plus the whole-disk check: qubes-core-dom0-linux-4.3.26-1.4.pr246d"
cases "draft #246 plus the whole-disk check (1.4.pr246d)"
stop_vm $RD
rm -f /var/lib/qubes/appvms/$V/ver-part.img; rm -rf $X

echo; echo "################ part B: device-listing tests of draft qubes-core-admin#805, in dom0 ################"
SP=$(python3 -c 'import os, qubes.tests.integ as m; print(os.path.dirname(m.__file__))')
TF=$SP/devices_block_pr805.py
sha256sum $R/devices_block_pr805.py $SP/devices_block.py
cp $R/devices_block_pr805.py $TF
cat > $R/run-one-test.py <<'PY'
import importlib
import sys
import unittest

module = importlib.import_module("qubes.tests.integ.devices_block_pr805")
suite = unittest.TestSuite([module.TC_00_List(sys.argv[1])])
result = unittest.TextTestRunner(verbosity=2).run(suite)
sys.exit(0 if result.wasSuccessful() else 1)
PY
TESTS="test_000_list_loop test_001_list_loop_mounted test_003_list_loop_detached test_010_list_dm test_011_list_dm_mounted test_012_list_dm_delayed test_013_list_dm_removed test_020_list_loop_partition test_021_list_loop_partition_mounted"
run805() { hdr "$1"
  systemctl stop qubesd; sleep 2
  local t out rc res sum first=1 i
  for t in $TESTS; do
    clean_db
    out=$(cd /root && PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 $R/run-one-test.py $t 2>&1); rc=$?
    res=$(echo "$out" | grep -E "^$t " | sed 's/.*\.\.\. *//' | tail -1)
    sum=$(echo "$out" | grep -E '^(OK|FAILED)' | tail -1)
    echo "   $t: ${res:-?} / ${sum:-no summary} (rc=$rc)"
    if [ $rc -ne 0 ]; then echo "$out" | grep -E 'AssertionError|should not be listed|not found in|Error' | head -2 | cut -c1-260 | sed 's/^/        /'; fi
    if [ $first = 1 ] && [ -z "$sum" ]; then echo "$out" | tail -n 25 | sed 's/^/        | /'; fi
    first=0
    losetup -j /tmp/test.img 2>/dev/null | cut -d: -f1 | xargs -r losetup -d 2>/dev/null; rm -f /tmp/test.img; udevadm settle
  done
  clean_db
  systemctl start qubesd; for i in $(seq 1 60); do qvm-ls dom0 >/dev/null 2>&1 && break; sleep 2; done
  echo "   qubesd: $(systemctl is-active qubesd)"; }
inst $OFF >/dev/null; clean_db; run805 "official 4.3.26-1"
inst $OURS >/dev/null; clean_db; run805 "3-line rule (1.2.u25ver)"
inst $P246 >/dev/null; clean_db; run805 "draft #246 (1.3.pr246)"
inst $P246D >/dev/null; clean_db; run805 "draft #246 plus the whole-disk check (1.4.pr246d)"
rm -f $TF $R/run-one-test.py; echo "test copy removed: $(ls $SP | grep -c pr805) left"
inst $OFF; clean_db

echo; echo "################ part C: who opens a running qube's loop devices (auditd running) ################"
rm -f $DF /run/lvm/hints
mkq $G; timeout 900 qvm-start $G; echo "start of $G rc=$?"; wait_qrexec $G
ROOTDEV=$(findmnt -no SOURCE / | sed 's/\[.*//')
PARENT=$(cryptsetup status "$(basename "$ROOTDEV")" 2>/dev/null | awk '$1=="device:"{print $2}')
PUUID=$(blkid -p -o value -s UUID "$PARENT" 2>/dev/null)
RUUID=$(blkid -p -o value -s UUID "$ROOTDEV" 2>/dev/null); RLABEL=$(blkid -p -o value -s LABEL "$ROOTDEV" 2>/dev/null)
echo "dom0 root: $ROOTDEV (btrfs UUID $RUUID, label $RLABEL) on $PARENT"
echo "-- the qube makes a Btrfs filesystem with dom0's root UUID and label on its own /dev/xvdc"
timeout 180 qvm-run -p -u root $G "swapoff -a 2>/dev/null; wipefs -qa /dev/xvdc; mkfs.btrfs -q -f -U $RUUID -L $RLABEL /dev/xvdc && sync && echo GUEST_MADE_BTRFS_WITH_DOM0_UUID" 2>&1 | tail -1
LOOPS=$(losetup -l -n -O NAME,BACK-FILE | awk -v q="/$G/" 'index($2,q){print $1}' | sort)
losetup -l -n -O NAME,BACK-FILE | grep "/$G/" | sed 's/^/   /'
systemctl start auditd; sleep 2; echo "auditd: $(systemctl is-active auditd)"
auditctl -b 65536 >/dev/null 2>&1
for d in $LOOPS; do auditctl -w "$d" -p r -k verblk 2>/dev/null; done
auditctl -a always,exit -F arch=b64 -S execve -F exe=/usr/sbin/blkid -k verexec 2>/dev/null
echo "   audit rules set: $(auditctl -l 2>/dev/null | grep -cE 'verblk|verexec')"
count() { ausearch -k verblk -ts "$1" --raw 2>/dev/null | grep 'type=SYSCALL' | grep -E 'syscall=(2|257) ' | grep 'success=yes' | grep -o 'comm="[^"]*"' | sort | uniq -c | awk '{printf "%s x%s  ", $2, $1}'; }
loopcache() { local n; n=$(grep -c '/dev/loop' /run/blkid/blkid.tab 2>/dev/null); echo "${n:-0}"; }
runc() { local t0; t0=$(date +%H:%M:%S); sleep 1; "$@" >/dev/null 2>&1; echo "   $* : rc=$?"; sleep 2
  echo "      successful opens of the qube's loop devices: $(count $t0)[end]   loop entries in /run/blkid/blkid.tab: $(loopcache)"; }
echo "-- C1: dracut's three blkid call forms, cache file removed first"
rm -f /run/blkid/blkid.tab
runc blkid -u filesystem -o export -- "$ROOTDEV"
runc blkid -u filesystem -o export -- "$PARENT"
runc blkid "/dev/disk/by-uuid/$PUUID" -s UUID -o value
echo "-- C2: one full scan (plain blkid), then the same three forms again"
runc blkid
grep '/dev/loop' /run/blkid/blkid.tab 2>/dev/null | sed -E 's/ TIME="[^"]*"//; s/^/      /'
runc blkid -u filesystem -o export -- "$ROOTDEV"
runc blkid -u filesystem -o export -- "$PARENT"
runc blkid "/dev/disk/by-uuid/$PUUID" -s UUID -o value
echo "-- C3: lookups by UUID while the copy exists"
echo "   blkid -U: $(blkid -U $RUUID)   findfs: $(findfs UUID=$RUUID)   by-uuid link: $(readlink -f /dev/disk/by-uuid/$RUUID)"
echo "-- C4: a real initramfs build (dracut -f to a scratch file), cache file removed first"
rm -f /run/blkid/blkid.tab
T0=$(date +%H:%M:%S); sleep 1
timeout 900 dracut --force /root/ver-initramfs-test.img "$(uname -r)" >/root/ver-dracut.out 2>&1; echo "   dracut rc=$? ($(du -h /root/ver-initramfs-test.img 2>/dev/null | cut -f1))"
sleep 2
echo "      successful opens of the qube's loop devices: $(count $T0)[end]   loop entries in /run/blkid/blkid.tab: $(loopcache)"
echo "      blkid command lines run by dracut (count, argv):"
ausearch -k verexec -ts $T0 -i 2>/dev/null | grep 'type=EXECVE' | sed -E 's/.*argc=[0-9]+ //; s/a[0-9]+=//g' | sed -E 's#/dev/(disk/by-uuid/)?[0-9a-f-]{36}#<uuid-path>#g' | sort | uniq -c | sort -rn | head -12 | sed 's/^/        /'
rm -f /root/ver-initramfs-test.img /root/ver-dracut.out
auditctl -D >/dev/null 2>&1; auditctl --signal stop >/dev/null 2>&1 || kill "$(pidof auditd)" 2>/dev/null; sleep 2
echo "audit rules left: $(auditctl -l 2>/dev/null | grep -cE 'verblk|verexec'); auditd: $(systemctl is-active auditd)"
rm -f /run/blkid/blkid.tab

echo; echo "################ part D: the secondary-storage steps with one extra command ################"
second_pool() {
  rm -f /root/ver-sec4.img; truncate -s 4G /root/ver-sec4.img
  SL=$(losetup -f --show /root/ver-sec4.img)
  echo -n verpass | cryptsetup luksFormat -q --batch-mode "$SL" -
  echo -n verpass | cryptsetup open "$SL" ver-sec4-luks -
  udevadm settle; }
finish_pool() {
  vgcreate ver_secpool /dev/mapper/ver-sec4-luks 2>&1 | sed 's/^ */   /'
  lvcreate -T -n poolhd0 -l 85%FREE ver_secpool 2>&1 | sed 's/^ */   /'
  echo "   devices file: $([ -e $DF ] && grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//' | paste -sd';' || echo absent)"
  qvm-pool add verlvm lvm_thin -o volume_group=ver_secpool -o thin_pool=poolhd0 2>&1 | tail -1
  qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 $LQ 2>&1 | tail -1
  timeout 900 qvm-start $LQ; echo "   start of a qube in the second pool rc=$?"; wait_qrexec $LQ; stop_vm $LQ; }
collide() { local n rc
  plant $R/pv-ver-secpool.img GUEST_WROTE_COLLIDING_VG
  for n in 1 2; do
    timeout 300 qvm-start $LQ >/tmp/ver-op.out 2>&1; rc=$?; grep -m1 'Multiple VGs' /tmp/ver-op.out | sed 's/^ */     /'
    echo "   start with the colliding VG present, attempt $n: rc=$rc"; [ $rc -eq 0 ] && stop_vm $LQ
  done
  qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm --prop netvm= ${LQ}2 >/tmp/ver-op.out 2>&1; echo "   creating a qube in the second pool: rc=$?"
  qvm-remove -f ${LQ}2 >/dev/null 2>&1; }
drop_pool() {
  qvm-remove -f $LQ 2>&1 | tail -1; qvm-pool remove verlvm 2>&1 | tail -1
  vgremove -ff -y ver_secpool 2>&1 | tail -1; pvremove -ff -y /dev/mapper/ver-sec4-luks 2>&1 | tail -1
  cryptsetup close ver-sec4-luks; losetup -d "$SL"; rm -f /root/ver-sec4.img; rm -f $DF /run/lvm/hints; }

echo "-- D1: a qube shows a VG; pvcreate, then 'lvmdevices --adddev', then the rest of the guide"
plant $R/pv-ver-guestvg.img GUEST_WROTE_PV
second_pool
pvcreate /dev/mapper/ver-sec4-luks 2>&1 | sed 's/^ */   /'
echo '   $ sudo lvmdevices --adddev /dev/mapper/ver-sec4-luks'
lvmdevices --adddev /dev/mapper/ver-sec4-luks 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}"
finish_pool; collide; drop_pool

echo "-- D2: a qube shows a VG; 'lvmdevices --adddev' before pvcreate"
plant $R/pv-ver-guestvg.img GUEST_WROTE_PV
second_pool
echo '   $ sudo lvmdevices --adddev /dev/mapper/ver-sec4-luks'
lvmdevices --adddev /dev/mapper/ver-sec4-luks 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}"
pvcreate /dev/mapper/ver-sec4-luks 2>&1 | sed 's/^ */   /'
finish_pool; collide; drop_pool

echo "-- D3: no qube VG; a disk that already carries a VG (made as on another machine) is attached; then the guide's steps, unchanged"
stop_vm $G
rm -f /root/ver-old.img; truncate -s 256M /root/ver-old.img; OL=$(losetup -f --show /root/ver-old.img)
pvcreate --devicesfile "" -ff -y "$OL" >/dev/null 2>&1; vgcreate --devicesfile "" ver_olddata "$OL" >/dev/null 2>&1
echo "   devices file before: $([ -e $DF ] && echo present || echo absent); VGs dom0 sees: $(vgs --noheadings -o vg_name 2>/dev/null | paste -sd' ')"
second_pool
pvcreate /dev/mapper/ver-sec4-luks 2>&1 | sed 's/^ */   /'
finish_pool
timeout 900 qvm-start $G; wait_qrexec $G
collide; drop_pool
vgremove --devicesfile "" -ff -y ver_olddata >/dev/null 2>&1; pvremove --devicesfile "" -ff -y "$OL" >/dev/null 2>&1; losetup -d "$OL"; rm -f /root/ver-old.img
stop_vm $G; qvm-remove -f $G 2>&1 | tail -1

echo; echo "################ part E: package keys of a fresh R4.3.2 install ################"
rpm -qa 'gpg-pubkey*' --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n' | sort

echo; echo "## cleanup"
qvm-remove -f $V $RD 2>&1 | tail -1
rm -rf $I $X /mnt/ver
inst $OFF; clean_db
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux clean"
rpm -K $OFF
echo "devices directory: $(ls /etc/lvm/devices | paste -sd' ')"
losetup -l | grep -E 'ver-|test.img' || echo "no test loop left bound"
echo "qubes left: $(qvm-ls --raw-list | grep '^e2e-' | paste -sd' ')"
echo "qvm-block list at the end:"; qvm-block list 2>&1
echo "VB-08 DONE $(date -u +%FT%TZ)"
