#!/bin/bash
# EXP-U25-ver, fresh R4.3.2 install on Btrfs, last checks. Four parts:
#  1 (finding 03) a system that already got its second LVM pool without a devices file: does `lvmdevices --adddev` repair it?
#  2 (finding 04) do the blkid calls that dracut makes open a running qube's volumes? Counted with audit watches.
#  3 (finding 02) a detach followed by reuse of the loop number before udev handles the event; udev's queue is paused
#    by hand to stand for that window
#  4 (finding 02) the device-listing tests of draft QubesOS/qubes-core-admin#805 (head cea12687), run in dom0 one test
#    at a time with a clean device list, for the official package, the 3-line rule and draft qubes-core-admin-linux#246
# The official signed package and the fresh-install state (no devices file) are restored at the end.
set -u
R=/root/ver; I=/root/ver-img; DF=/etc/lvm/devices/system.devices
OFF=$R/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
P246=$R/qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm
OURS=$R/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm
RULES=/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
G=e2e-u25v-g; LQ=e2e-u25v-lvmq; V=e2e-u25v-victim
hdr() { echo; echo "================ $* ================"
  echo "where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  echo "package: $(rpm -q qubes-core-dom0-linux)   rules sha256: $(sha256sum $RULES | cut -c1-16)   rpm -V: $(rpm -V qubes-core-dom0-linux >/dev/null 2>&1 && echo clean || echo CHANGED)"; }
blk() { qvm-block list 2>&1 | grep -E "$1" || echo "   (no matching entry)"; }
wait_qrexec() { local i; for i in $(seq 1 150); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "   WARN: qrexec wait timed out for $1"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 180 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
inst() { rpm -Uvh --oldpackage --replacepkgs "$1" >/dev/null 2>&1; rpm -q qubes-core-dom0-linux
  udevadm control --reload-rules; udevadm verify $RULES 2>&1 | tail -2 | paste -sd' '; }
clean_db() { local k; for k in $(qubesdb-list /qubes-block-devices/ 2>/dev/null | grep '/desc$'); do
    qubesdb-rm "/qubes-block-devices/${k%/desc}/" 2>/dev/null || true; done; qubesdb-write /qubes-block-devices ''; udevadm settle; }
plant() { timeout 120 qvm-run -p -u root $G "cat > /tmp/blob.img; swapoff -a 2>/dev/null; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo $2" < "$1"; }

echo "## TAG=VB-07-LAST-CHECKS start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r
rpm -q lvm2 qubes-core-dom0 qubes-core-dom0-linux qubes-utils util-linux dracut audit | paste -sd' '
echo "qubes: $(qvm-ls --raw-data --fields NAME,STATE | grep '^e2e-' | tr '|' '=' | paste -sd' ')"
echo "pools: $(qvm-pool list | tail -n +2 | awk '{print $1}' | paste -sd' ')"
for q in $(qvm-ls --raw-list | grep '^e2e-u25v-' | grep -vE "^($V|e2e-u25v-reader)$"); do qvm-kill $q 2>/dev/null; qvm-remove -f $q 2>&1 | tail -1; done
for p in verlvm verp2; do qvm-pool list | grep -q "^$p " && qvm-pool remove $p 2>&1 | tail -1; done
stop_vm $V; stop_vm e2e-u25v-reader

echo; echo "################ part 1: a system that already has its second LVM pool and no devices file ################"
rm -f $DF /run/lvm/hints; echo "devices directory at the start: $(ls /etc/lvm/devices | paste -sd' ')"
qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 $G; echo "   create of $G rc=$?"
timeout 900 qvm-start $G; echo "   start rc=$?"; wait_qrexec $G
plant $R/pv-ver-guestvg.img GUEST_WROTE_PV
rm -f /root/ver-sec3.img; truncate -s 4G /root/ver-sec3.img
SL=$(losetup -f --show /root/ver-sec3.img)
echo -n verpass | cryptsetup luksFormat -q --batch-mode "$SL" -
echo -n verpass | cryptsetup open "$SL" ver-sec3-luks -
udevadm settle
pvcreate /dev/mapper/ver-sec3-luks 2>&1 | sed 's/^ */   /'
vgcreate ver_secpool /dev/mapper/ver-sec3-luks 2>&1 | sed 's/^ */   /'
lvcreate -T -n poolhd0 -l 85%FREE ver_secpool 2>&1 | sed 's/^ */   /'
echo "   devices file after the setup: $([ -e $DF ] && echo present || echo absent)"
qvm-pool add verlvm lvm_thin -o volume_group=ver_secpool -o thin_pool=poolhd0 2>&1 | tail -1
qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 $LQ 2>&1 | tail -1
timeout 900 qvm-start $LQ; echo "   start of a qube in the second pool rc=$?"; wait_qrexec $LQ; stop_vm $LQ
echo "-- the other qube writes a VG named ver_secpool onto its volatile volume"
plant $R/pv-ver-secpool.img GUEST_WROTE_COLLIDING_VG
for n in 1 2; do
  timeout 300 qvm-start $LQ >/tmp/ver-op.out 2>&1; rc=$?; grep -m1 'Multiple VGs' /tmp/ver-op.out | sed 's/^ */     /'
  echo "   start, attempt $n: rc=$rc"; [ $rc -eq 0 ] && stop_vm $LQ
done
echo "-- repair: put the real PV into a devices file"
echo '   $ sudo lvmdevices --adddev /dev/mapper/ver-sec3-luks'
lvmdevices --adddev /dev/mapper/ver-sec3-luks 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}; devices file: $([ -e $DF ] && echo present || echo absent)"
if [ ! -e $DF ]; then
  echo '   no file was created, so: $ sudo lvmdevices --refresh --update ; sudo lvmdevices --adddev /dev/mapper/ver-sec3-luks'
  lvmdevices --refresh --update 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}"
  lvmdevices --adddev /dev/mapper/ver-sec3-luks 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}"
fi
grep -E '^IDTYPE=' $DF 2>&1 | sed -E 's/ DEVNAME=[^ ]+//; s/^/   /'
lvmdevices --check 2>&1 | sed 's/^ */   | /'; echo "   lvmdevices --check rc=${PIPESTATUS[0]}"
echo "   pvs --nohints:"; pvs --nohints -o pv_name,vg_name,vg_uuid 2>&1 | sed 's/^ */     /'
for n in 1 2; do
  timeout 300 qvm-start $LQ >/tmp/ver-op.out 2>&1; rc=$?; grep -m1 'Multiple VGs' /tmp/ver-op.out | sed 's/^ */     /'
  echo "   start after the repair, attempt $n: rc=$rc"; [ $rc -eq 0 ] && stop_vm $LQ
done
qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm --prop netvm= ${LQ}2 >/tmp/ver-op.out 2>&1; echo "   creating a qube in the second pool after the repair: rc=$?"
qvm-remove -f ${LQ}2 >/dev/null 2>&1
echo "-- cleanup of part 1"
qvm-remove -f $LQ 2>&1 | tail -1; qvm-pool remove verlvm 2>&1 | tail -1
vgremove -ff -y ver_secpool 2>&1 | tail -1; pvremove -ff -y /dev/mapper/ver-sec3-luks 2>&1 | tail -1
cryptsetup close ver-sec3-luks; losetup -d "$SL"; rm -f /root/ver-sec3.img; rm -f $DF /run/lvm/hints

echo; echo "################ part 2: the blkid calls dracut makes, with a qube running ################"
ROOTDEV=$(findmnt -no SOURCE / | sed 's/\[.*//')
PARENT=$(cryptsetup status "$(basename "$ROOTDEV")" 2>/dev/null | awk '$1=="device:"{print $2}')
PUUID=$(blkid -p -o value -s UUID "$PARENT" 2>/dev/null)
LOOPS=$(losetup -l -n -O NAME,BACK-FILE | awk -v q="/$G/" 'index($2,q){print $1}' | sort)
echo "dom0 root: $ROOTDEV on $PARENT (LUKS UUID $PUUID)"
echo "loop devices of the running qube $G:"; losetup -l -n -O NAME,BACK-FILE | grep "/$G/" | sed 's/^/   /'
echo "auditd: $(systemctl is-active auditd)"
for d in $LOOPS; do auditctl -w "$d" -p rwa -k verblk 2>&1 | sed 's/^/   auditctl: /'; done
echo "   audit watches set: $(auditctl -l 2>/dev/null | grep -c verblk)"
rm -f /run/blkid/blkid.tab
runb() { local t0 rc n c; t0=$(date +%H:%M:%S); sleep 1; "$@" >/dev/null 2>&1; rc=$?; sleep 2
  n=$(ausearch -k verblk -ts "$t0" --raw 2>/dev/null | grep 'type=SYSCALL' | grep -c 'comm="blkid"')
  c=$(grep -c '/dev/loop' /run/blkid/blkid.tab 2>/dev/null)
  echo "   $* : rc=$rc; opens of the qube's loop devices by blkid: ${n:-0}; loop entries in /run/blkid/blkid.tab: ${c:-0}"; }
runb blkid -u filesystem -o export -- "$ROOTDEV"
runb blkid -u filesystem -o export -- "$ROOTDEV"
runb blkid "/dev/disk/by-uuid/$PUUID" -s UUID -o value
runb blkid
echo "   second measure: device names in libblkid's debug output for the first call, cache removed again:"
rm -f /run/blkid/blkid.tab
LIBBLKID_DEBUG=all blkid -u filesystem -o export -- "$ROOTDEV" 2>&1 >/dev/null | grep -oE '/dev/loop[0-9]+' | sort | uniq -c | head -8 | sed 's/^/     /'
echo "   (end of list)"
for d in $LOOPS; do auditctl -W "$d" -p rwa -k verblk >/dev/null 2>&1; done
stop_vm $G; qvm-remove -f $G 2>&1 | tail -1

echo; echo "################ part 3: detach, then the loop number is reused before udev handles the event ################"
mkdir -p $I; [ -e $I/photos-1.img ] || truncate -s 16M $I/photos-1.img
truncate -s 16M /var/lib/qubes/appvms/$V/ver-race.img
race() { hdr "$1"
  local L N; L=$(losetup -f --show $I/photos-1.img); N=${L#/dev/}; udevadm settle; sleep 1
  echo "   $I/photos-1.img attached as $L:"; blk "dom0:$N "
  udevadm control --stop-exec-queue
  losetup -d "$L"; losetup "$L" /var/lib/qubes/appvms/$V/ver-race.img; echo "   udev queue paused: detached, then $L bound to a file in a qube's directory (rc=$?)"
  udevadm control --start-exec-queue; udevadm settle; sleep 1
  echo "   $L now backs: $(losetup -l -n -O BACK-FILE "$L")"; echo "   qvm-block:"; blk "dom0:$N "
  losetup -d "$L"; udevadm settle; sleep 1; echo "   after that file is detached too:"; blk "dom0:$N "; clean_db; }
inst $OFF >/dev/null; clean_db; race "official 4.3.26-1"
inst $OURS >/dev/null; clean_db; race "3-line rule (1.2.u25ver)"
inst $P246 >/dev/null; clean_db; race "draft #246 (1.3.pr246)"
rm -f /var/lib/qubes/appvms/$V/ver-race.img

echo; echo "################ part 4: device-listing tests of draft qubes-core-admin#805, in dom0 ################"
SP=$(python3 -c 'import os, qubes.tests.integ as m; print(os.path.dirname(m.__file__))')
TF=$SP/devices_block_pr805.py
sha256sum $R/devices_block_pr805.py $SP/devices_block.py
echo "lines that differ between the installed test file and the #805 one: $(diff $SP/devices_block.py $R/devices_block_pr805.py | grep -c '^[<>]')"
cp $R/devices_block_pr805.py $TF
TESTS="test_000_list_loop test_001_list_loop_mounted test_003_list_loop_detached test_010_list_dm test_011_list_dm_mounted test_012_list_dm_delayed test_013_list_dm_removed test_020_list_loop_partition test_021_list_loop_partition_mounted"
run805() { hdr "$1"
  systemctl stop qubesd; sleep 2
  local t out rc res sum first=1 i
  for t in $TESTS; do
    clean_db
    out=$(cd /root && PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 -m unittest -v qubes.tests.integ.devices_block_pr805.TC_00_List.$t 2>&1); rc=$?
    res=$(echo "$out" | grep -E "^$t " | sed 's/.*\.\.\. *//' | tail -1)
    sum=$(echo "$out" | grep -E '^(OK|FAILED)' | tail -1)
    echo "   $t: ${res:-?} / ${sum:-no summary} (rc=$rc)"
    if [ $rc -ne 0 ]; then echo "$out" | grep -E 'AssertionError|should not be listed|not found in|Error:' | head -2 | cut -c1-230 | sed 's/^/        /'; fi
    if [ $first = 1 ] && [ -z "$sum" ]; then echo "$out" | tail -n 25 | sed 's/^/        | /'; fi
    first=0
  done
  clean_db
  systemctl start qubesd; for i in $(seq 1 60); do qvm-ls dom0 >/dev/null 2>&1 && break; sleep 2; done
  echo "   qubesd: $(systemctl is-active qubesd)"; }
inst $OFF >/dev/null; clean_db; run805 "official 4.3.26-1"
inst $OURS >/dev/null; clean_db; run805 "3-line rule (1.2.u25ver)"
inst $P246 >/dev/null; clean_db; run805 "draft #246 (1.3.pr246)"

echo; echo "## cleanup"
rm -f $TF; echo "test copy removed: $(ls $SP | grep -c pr805) left"
inst $OFF; clean_db
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux clean"
rpm -V qubes-core-dom0 && echo "rpm -V qubes-core-dom0 clean"
rpm -K $OFF
echo "devices directory: $(ls /etc/lvm/devices | paste -sd' ')"
losetup -l | grep -E 'ver-|test.img' || echo "no test loop left bound"
echo "qvm-block list at the end:"; qvm-block list 2>&1
echo "VB-07 DONE $(date -u +%FT%TZ)"
