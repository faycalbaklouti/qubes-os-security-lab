#!/bin/bash
P=$1
SET=${2:-full}
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/block-$P.log) 2>&1
mode() { echo 'echo "loop1: sysfs ro=$(cat /sys/block/loop1/ro) QubesDB mode=$(qubesdb-read /qubes-block-devices/loop1/mode)"'; }
blk_setup() { inq $B "losetup -D; sleep 1; truncate -s 64M /root/rw.img; echo RW-ORIGINAL | dd of=/root/rw.img conv=notrunc status=none; losetup /dev/loop1 /root/rw.img; udevadm settle; sleep 1; $(mode)"; }
blk_ro() { inq $B "blockdev --setro /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; $(mode)"; }
blk_rw() { inq $B "blockdev --setrw /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle; sleep 1; $(mode)"; }
backing() { inq $B 'echo 3 > /proc/sys/vm/drop_caches; echo "backing file starts with: $(head -c 11 /root/rw.img)"'; }
diskxml() { echo "\$ virsh -c xen dumpxml $F   (disk element of loop1)"; virsh -c xen dumpxml $F | awk '/<disk /{b=""} {b=b $0 "\n"} /<\/disk>/{if (b ~ /loop1/) printf "%s", b}'; }
wr() { inq $F "echo \"xvdi ro=\$(cat /sys/block/xvdi/ro)\"; echo $1 | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1 | grep -E 'error|copied'"; }
stop() { quiet qvm-shutdown --wait $F; quiet qvm-block unassign $F $B:loop1; }

echo "===== required block devices, package under test: $P ($SET)"
hdr
ensure $B
stop
blk_setup

echo; echo "===== A. a device its backend reports read-only (QubesDB mode=r)"
blk_ro
if [ "$SET" = full ]; then
echo "--- A1. attach to a running qube (reference)"
r qvm-start $F
r qvm-block attach $F $B:loop1 -o read-only=no
r qvm-block attach $F $B:loop1
r qvm-block list $B
wr GUEST-WROTE
backing
r qvm-block detach $F $B:loop1
stop
fi
echo "--- A2. the same device as a required assignment"
r qvm-block assign --required $F $B:loop1
r qvm-start $F
r qvm-block list $B
diskxml
wr GUEST-WROTE
backing
stop
inq $B 'blockdev --setrw /dev/loop1; echo RW-ORIGINAL | dd of=/dev/loop1 conv=notrunc status=none; sync; blockdev --setro /dev/loop1; udevadm trigger --action=change /dev/loop1; udevadm settle'
echo "--- A3. required assignment that says read-only=no"
r qvm-block assign --required -o read-only=no $F $B:loop1
r qvm-start $F
diskxml
wr GUEST-WROTE
backing
stop

if [ "$SET" = full ]; then
echo; echo "===== R. normal use with a writable device"
blk_rw
inq $B 'echo RW-ORIGINAL | dd of=/dev/loop1 conv=notrunc status=none; sync'
echo "--- R1. attach read-write to a running qube, write, detach"
r qvm-start $F
r qvm-block attach $F $B:loop1
r qvm-block list $B
wr MANUAL-RW--
backing
r qvm-block detach $F $B:loop1
r qvm-block list $B
echo "--- R2. attach with --ro, detach"
r qvm-block attach --ro $F $B:loop1
inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"'
r qvm-block detach $F $B:loop1
echo "--- R3. attached read-write, the backend then marks the device read-only, detach"
r qvm-block attach $F $B:loop1
blk_ro
r qvm-block detach $F $B:loop1
r qvm-block list $B
blk_rw
stop
echo "--- R4. required assignment of a writable device: writable, also after a restart"
r qvm-block assign --required $F $B:loop1
r qvm-start $F
r qvm-block list $B
diskxml
wr REQUIRED-RW
backing
r qvm-shutdown --wait $F
r qvm-start $F
inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"; head -c 11 /dev/xvdi; echo'
stop
echo "--- R5. required assignment with --ro of a writable device"
r qvm-block assign --required --ro $F $B:loop1
r qvm-start $F
inq $F 'echo "xvdi ro=$(cat /sys/block/xvdi/ro)"'
stop
echo "--- R6. auto-attach assignment attaches at start"
r qvm-block assign $F $B:loop1
r qvm-start $F
sleep 5
r qvm-block list $B
stop
fi
echo; echo "[end of run $P: $(state $B $F)]"
echo BLOCK-DONE-$P
