#!/bin/bash
# Fresh R4.3.2 install on Btrfs: how often a running qube's loop devices are opened while blkid, dracut,
# grub2-mkconfig and kernel-install run in dom0. Counted with inotify (IN_OPEN) on the three device nodes; the
# counter sees opens by any process, so nothing else is run in dom0 during this script. The first line is a
# control that must count exactly one open. kernel-install rewrites the initramfs and the boot entry of the
# running kernel; the lab is thrown away afterwards.
set -u
R=/root/ver; DF=/etc/lvm/devices/system.devices; G=e2e-u25v-g
wait_qrexec() { local i; for i in $(seq 1 150); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "WARN: qrexec wait timed out for $1"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 180 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
echo "## TAG=VB-11-OPENS-CLEAN start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r
rpm -q qubes-core-dom0 qubes-core-dom0-linux util-linux dracut grub2-tools systemd-udev | paste -sd' '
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
timeout 900 qvm-start $G; echo "start of $G rc=$?"; wait_qrexec $G
ROOTDEV=$(findmnt -no SOURCE / | sed 's/\[.*//')
PARENT=$(cryptsetup status "$(basename "$ROOTDEV")" 2>/dev/null | awk '$1=="device:"{print $2}')
PUUID=$(blkid -p -o value -s UUID "$PARENT" 2>/dev/null)
RUUID=$(blkid -p -o value -s UUID "$ROOTDEV" 2>/dev/null); RLABEL=$(blkid -p -o value -s LABEL "$ROOTDEV" 2>/dev/null)
echo "-- the qube makes a Btrfs filesystem with dom0's root UUID ($RUUID) and label ($RLABEL) on its own /dev/xvdc"
timeout 180 qvm-run -p -u root $G "swapoff -a 2>/dev/null; wipefs -qa /dev/xvdc; mkfs.btrfs -q -f -U $RUUID -L $RLABEL /dev/xvdc && sync && echo GUEST_MADE_BTRFS_WITH_DOM0_UUID" 2>&1 | tail -1
udevadm settle; sleep 10
LOOPS=$(losetup -l -n -O NAME,BACK-FILE | awk -v q="/$G/" 'index($2,q){print $1}' | sort | paste -sd,)
echo "dom0 root: $ROOTDEV on $PARENT"; losetup -l -n -O NAME,BACK-FILE | grep "/$G/" | sed 's/^/   /'
cache() { local n; n=$(grep -c '/dev/loop' /run/blkid/blkid.tab 2>/dev/null); echo "${n:-0}"; }
m() { echo "   $* : $(python3 $R/count-opens.py "$LOOPS" "$@"); loop entries in /run/blkid/blkid.tab: $(cache)"; }
echo "-- control: nothing, then one read of one of the watched devices"
m sleep 5
m dd if=${LOOPS%%,*} of=/dev/null bs=512 count=1
echo "-- P1: dracut's three blkid call forms, cache file removed first"
rm -f /run/blkid/blkid.tab
m blkid -u filesystem -o export -- "$ROOTDEV"
m blkid -u filesystem -o export -- "$PARENT"
m blkid "/dev/disk/by-uuid/$PUUID" -s UUID -o value
echo "-- P2: an initramfs build to a scratch file, a GRUB configuration to a scratch file, then kernel-install for the running kernel"
m timeout 900 dracut --force /root/ver-initramfs-test.img "$(uname -r)"
m timeout 600 grub2-mkconfig -o /root/ver-grub-test.cfg
m timeout 1200 kernel-install add "$(uname -r)" "/boot/vmlinuz-$(uname -r)"
echo "-- P3: a full scan (plain blkid); the cache it writes"
m blkid
grep '/dev/loop' /run/blkid/blkid.tab 2>/dev/null | sed -E 's/ TIME="[^"]*"//; s/^/      /'
echo "-- P4: the same commands with that cache present"
m blkid -u filesystem -o export -- "$ROOTDEV"
m blkid -u filesystem -o export -- "$PARENT"
m blkid "/dev/disk/by-uuid/$PUUID" -s UUID -o value
m timeout 900 dracut --force /root/ver-initramfs-test.img "$(uname -r)"
m timeout 1200 kernel-install add "$(uname -r)" "/boot/vmlinuz-$(uname -r)"
echo "-- P5: lookups by UUID"
m blkid -U "$RUUID"
m findfs "UUID=$RUUID"
m blkid -U 00000000-0000-0000-0000-000000000000
m findfs UUID=00000000-0000-0000-0000-000000000000
echo "   blkid -U (dom0's root UUID) answers: $(blkid -U $RUUID); findfs: $(findfs UUID=$RUUID); by-uuid link: $(readlink -f /dev/disk/by-uuid/$RUUID)"
rm -f /root/ver-initramfs-test.img /root/ver-grub-test.cfg /run/blkid/blkid.tab $R/count-opens.py
echo; echo "## cleanup"
stop_vm $G; qvm-remove -f $G 2>&1 | tail -1
echo "qubes left: $(qvm-ls --raw-list | grep '^e2e-' | paste -sd' ')"
echo "VB-11 DONE $(date -u +%FT%TZ)"
