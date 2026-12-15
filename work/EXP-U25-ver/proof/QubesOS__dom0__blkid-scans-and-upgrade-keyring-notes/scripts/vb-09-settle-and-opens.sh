#!/bin/bash
# EXP-U25-ver, fresh R4.3.2 install on Btrfs. Three short parts:
#  1 (finding 02) test_003_list_loop_detached of draft qubes-core-admin#805, unchanged and with one change: the test
#    script waits for udev (`udevadm settle`) after `losetup -d`. Four package builds, clean device list before each.
#  2 (finding 04) how often a running qube's loop devices are opened while blkid, dracut and grub2-mkconfig run.
#    Counted with inotify (IN_OPEN) on the device nodes; the first line is a control that must count 1.
#  3 (finding 01, Btrfs case) the check and the removal for a loop_file entry made by the official stage 5 code.
# The official signed package and the fresh-install state (no devices file) are restored at the end.
set -u
R=/root/ver; DF=/etc/lvm/devices/system.devices
OFF=$R/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
P246=$R/qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm
P246D=$R/qubes-core-dom0-linux-4.3.26-1.4.pr246d.fc41.x86_64.rpm
OURS=$R/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm
RULES=/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
G=e2e-u25v-g
hdr() { echo; echo "================ $* ================"
  echo "where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  echo "package: $(rpm -q qubes-core-dom0-linux)   rules sha256: $(sha256sum $RULES | cut -c1-16)   rpm -V: $(rpm -V qubes-core-dom0-linux >/dev/null 2>&1 && echo clean || echo CHANGED)"; }
wait_qrexec() { local i; for i in $(seq 1 150); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "WARN: qrexec wait timed out for $1"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 180 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
inst() { rpm -Uvh --oldpackage --replacepkgs "$1" >/dev/null 2>&1; rpm -q qubes-core-dom0-linux
  udevadm control --reload-rules; udevadm verify $RULES 2>&1 | tail -2 | paste -sd' '; }
clean_db() { local k; for k in $(qubesdb-list /qubes-block-devices/ 2>/dev/null | grep '/desc$'); do
    qubesdb-rm "/qubes-block-devices/${k%/desc}/" 2>/dev/null || true; done; qubesdb-write /qubes-block-devices ''; udevadm settle; }

echo "## TAG=VB-09-SETTLE-AND-OPENS start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r
rpm -q lvm2 qubes-core-dom0 qubes-core-dom0-linux qubes-utils systemd-udev util-linux dracut grub2-tools | paste -sd' '

echo; echo "################ part 1: the detach test of draft qubes-core-admin#805, with and without waiting for udev ################"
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
echo "the one line changed in the second copy:"; diff $SP/devices_block_pr805.py $SP/devices_block_pr805s.py | sed 's/^/   /'
cat > $R/run-one-test.py <<'PY'
import importlib
import sys
import unittest

module = importlib.import_module("qubes.tests.integ." + sys.argv[1])
suite = unittest.TestSuite([module.TC_00_List(sys.argv[2])])
result = unittest.TextTestRunner(verbosity=2).run(suite)
sys.exit(0 if result.wasSuccessful() else 1)
PY
run003() { hdr "$1"
  systemctl stop qubesd; sleep 2
  local m out rc sum i
  for m in devices_block_pr805 devices_block_pr805s; do
    clean_db
    out=$(cd /root && PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 $R/run-one-test.py $m test_003_list_loop_detached 2>&1); rc=$?
    sum=$(echo "$out" | grep -E '^(OK|FAILED)' | tail -1)
    echo "   test_003_list_loop_detached, $([ $m = devices_block_pr805 ] && echo 'as in #805' || echo 'with udevadm settle after losetup -d'): ${sum:-no summary} (rc=$rc)"
    if [ $rc -ne 0 ]; then echo "$out" | grep -E '^AssertionError' | head -1 | cut -c1-200 | sed 's/^/        /'; fi
    losetup -j /tmp/test.img 2>/dev/null | cut -d: -f1 | xargs -r losetup -d 2>/dev/null; rm -f /tmp/test.img; udevadm settle
  done
  clean_db
  systemctl start qubesd; for i in $(seq 1 60); do qvm-ls dom0 >/dev/null 2>&1 && break; sleep 2; done
  echo "   qubesd: $(systemctl is-active qubesd)"; }
inst $OFF >/dev/null; run003 "official 4.3.26-1"
inst $OURS >/dev/null; run003 "3-line rule (1.2.u25ver)"
inst $P246 >/dev/null; run003 "draft #246 (1.3.pr246)"
inst $P246D >/dev/null; run003 "draft #246 plus the whole-disk check (1.4.pr246d)"
rm -f $SP/devices_block_pr805.py $SP/devices_block_pr805s.py $R/run-one-test.py; echo "test copies removed: $(ls $SP | grep -c pr805) left"
inst $OFF; clean_db

echo; echo "################ part 2: opens of a running qube's loop devices, counted with inotify ################"
cat > $R/count-opens.py <<'PY'
import ctypes
import os
import struct
import subprocess
import sys
import time

IN_OPEN = 0x20
libc = ctypes.CDLL("libc.so.6", use_errno=True)
fd = libc.inotify_init1(os.O_NONBLOCK)
paths = sys.argv[1].split(",")
watches = {}
for path in paths:
    wd = libc.inotify_add_watch(fd, path.encode(), IN_OPEN)
    if wd < 0:
        sys.exit("watch failed for %s: %s" % (path, os.strerror(ctypes.get_errno())))
    watches[wd] = path
rc = subprocess.run(sys.argv[2:], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode
time.sleep(1)
counts = dict.fromkeys(paths, 0)
while True:
    try:
        data = os.read(fd, 1 << 20)
    except BlockingIOError:
        break
    offset = 0
    while offset < len(data):
        wd, mask, _cookie, length = struct.unpack_from("iIII", data, offset)
        offset += 16 + length
        if mask & IN_OPEN:
            counts[watches[wd]] += 1
print("rc=%d; opens: %s" % (rc, ", ".join("%s %d" % (os.path.basename(p), n) for p, n in counts.items())))
PY
rm -f $DF /run/lvm/hints
qvm-check -q $G 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 $G
timeout 900 qvm-start $G; echo "start of $G rc=$?"; wait_qrexec $G; udevadm settle; sleep 3
ROOTDEV=$(findmnt -no SOURCE / | sed 's/\[.*//')
PARENT=$(cryptsetup status "$(basename "$ROOTDEV")" 2>/dev/null | awk '$1=="device:"{print $2}')
PUUID=$(blkid -p -o value -s UUID "$PARENT" 2>/dev/null)
LOOPS=$(losetup -l -n -O NAME,BACK-FILE | awk -v q="/$G/" 'index($2,q){print $1}' | sort | paste -sd,)
echo "dom0 root: $ROOTDEV on $PARENT"; losetup -l -n -O NAME,BACK-FILE | grep "/$G/" | sed 's/^/   /'
cache() { local n; n=$(grep -c '/dev/loop' /run/blkid/blkid.tab 2>/dev/null); echo "${n:-0}"; }
m() { echo "   $* : $(python3 $R/count-opens.py "$LOOPS" "$@"); loop entries in /run/blkid/blkid.tab: $(cache)"; }
echo "-- control: one read of one of the watched devices"
m dd if=${LOOPS%%,*} of=/dev/null bs=512 count=1
echo "-- P1: dracut's three blkid call forms, cache file removed first"
rm -f /run/blkid/blkid.tab
m blkid -u filesystem -o export -- "$ROOTDEV"
m blkid -u filesystem -o export -- "$PARENT"
m blkid "/dev/disk/by-uuid/$PUUID" -s UUID -o value
echo "-- P2: a full scan (plain blkid), then the three forms again with the cache it wrote"
m blkid
m blkid -u filesystem -o export -- "$ROOTDEV"
m blkid -u filesystem -o export -- "$PARENT"
m blkid "/dev/disk/by-uuid/$PUUID" -s UUID -o value
echo "-- P3: a lookup by a UUID that no device has, and one by dom0's root UUID"
m blkid -U 00000000-0000-0000-0000-000000000000
m blkid -U "$(blkid -p -o value -s UUID "$ROOTDEV")"
m findfs UUID=00000000-0000-0000-0000-000000000000
echo "-- P4: an initramfs build to a scratch file, cache file removed first, then again with the cache present"
rm -f /run/blkid/blkid.tab
m timeout 900 dracut --force /root/ver-initramfs-test.img "$(uname -r)"
m blkid
m timeout 900 dracut --force /root/ver-initramfs-test.img "$(uname -r)"
echo "-- P5: a GRUB configuration written to a scratch file"
m timeout 600 grub2-mkconfig -o /root/ver-grub-test.cfg
rm -f /root/ver-initramfs-test.img /root/ver-grub-test.cfg /run/blkid/blkid.tab $R/count-opens.py

echo; echo "################ part 3: a loop_file entry made by the official stage 5 code, the check and the removal ################"
timeout 120 qvm-run -p -u root $G 'cat > /tmp/blob.img; swapoff -a 2>/dev/null; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo GUEST_WROTE_PV' < $R/pv-ver-guestvg.img
rm -f $DF /run/lvm/hints
bash -e $R/stage5-stock.sh 2>&1 | sed 's/^ */   | /'; echo "   official stage 5 code: exit status ${PIPESTATUS[0]}"
echo '   $ sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices'
grep -E '@crypt|IDTYPE=loop_file' $DF | sed 's/^/   /'; echo "   exit status ${PIPESTATUS[0]}"
DEVN=$(grep -E 'IDTYPE=loop_file' $DF | sed -E 's/.* DEVNAME=([^ ]+).*/\1/' | head -1)
PVID=$(grep -E 'IDTYPE=loop_file' $DF | sed -E 's/.* PVID=([^ ]+).*/\1/' | head -1)
stop_vm $G
echo "   the qube is shut down; its loop device is gone: $(losetup -l -n -O NAME,BACK-FILE | grep -c "/$G/") loops left"
echo "   \$ sudo lvmdevices --deldev $DEVN"
lvmdevices --deldev "$DEVN" 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}"
if grep -qE 'IDTYPE=loop_file' $DF; then
  echo "   \$ sudo lvmdevices --delpvid $PVID"
  lvmdevices --delpvid "$PVID" 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}"
fi
echo "   entries left: $(grep -cE '^IDTYPE=' $DF)"; lvmdevices --check 2>&1 | sed 's/^ */   | /'; echo "   lvmdevices --check rc=${PIPESTATUS[0]}"
rm -f $DF /run/lvm/hints

echo; echo "## cleanup"
qvm-remove -f $G 2>&1 | tail -1
rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux clean"; rpm -K $OFF
echo "devices directory: $(ls /etc/lvm/devices | paste -sd' ')"
echo "qubes left: $(qvm-ls --raw-list | grep '^e2e-' | paste -sd' ')"
echo "VB-09 DONE $(date -u +%FT%TZ)"
