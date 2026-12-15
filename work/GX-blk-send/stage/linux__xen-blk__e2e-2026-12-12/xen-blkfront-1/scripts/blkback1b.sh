#!/bin/bash
# blkback1b.sh <label>: frontend publishes an unmappable ring-ref (and an event channel), then says Initialised.
# Afterwards: detach, check the backend device is gone, normal attach works, kmemleak scan in the backend qube.
set -u
B=e2e-gx-blkb; F=e2e-gx-blkf; DEV=$B:loop0; CON=/var/log/xen/console
OUT=/root/e2e/GX-blk/logs/blkback1b-$1; mkdir -p $OUT
exec > >(tee $OUT/transcript.txt) 2>&1
offb=$(stat -c %s $CON/guest-$B.log)
echo "== $(date -u +%T) blkback1b $1 B=$(qvm-prefs $B kernel) F=$(qvm-prefs $F kernel)"
qvm-run -u root -p --no-gui $F 'echo 0 > /sys/bus/xen/drivers_autoprobe'
qvm-block attach $F $DEV
FID=$(xl domid $F)
qvm-run -u root -p --no-gui $B "xenstore-read backend/vbd/$FID/51840/state"
echo "in $F: ring-ref 999999, event-channel 1, state 3"
qvm-run -u root -p --no-gui $F 'xenstore-write device/vbd/51840/ring-ref 999999 device/vbd/51840/event-channel 1 device/vbd/51840/state 3'
sleep 3
qvm-run -u root -p --no-gui $B "xenstore-read backend/vbd/$FID/51840/state; xenstore-read error/backend/vbd/$FID/51840/error"
qvm-block detach $F $DEV; echo "detach rc=$?"
sleep 2
qvm-run -u root -p --no-gui $B 'ls /sys/bus/xen-backend/devices/ | grep vbd || echo "no vbd backend devices left"'
qvm-run -u root -p --no-gui $F 'echo 1 > /sys/bus/xen/drivers_autoprobe'
echo "normal attach after the failure:"
qvm-block attach $F $DEV; sleep 2
qvm-run -u root -p --no-gui $F 'lsblk /dev/xvdi | tail -1; dd if=/dev/xvdi of=/dev/null bs=1M count=8 iflag=direct status=none && echo read-ok'
qvm-block detach $F $DEV; echo "detach rc=$?"
echo "kmemleak scan in $B:"
qvm-run -u root -p --no-gui $B 'mount -t debugfs none /sys/kernel/debug 2>/dev/null; echo scan > /sys/kernel/debug/kmemleak; sleep 6; echo scan > /sys/kernel/debug/kmemleak; echo "unreferenced objects: $(grep -c "^unreferenced object" /sys/kernel/debug/kmemleak)"; grep -A12 "^unreferenced" /sys/kernel/debug/kmemleak | grep -E "blkback|blkif|xen_" | head -10'
sleep 1
tail -c +$((offb+1)) $CON/guest-$B.log > $OUT/console-$B.log
grep -E "vbd|blkback|WARNING|BUG" $OUT/console-$B.log | cut -c1-170
