#!/bin/bash
# reattach-exp.sh <label> <writes...>: attach, backend writes the given states, detach, re-attach, check xvdi.
set -u
B=e2e-gx-blkb; F=e2e-gx-blkf; DEV=$B:loop0
L=$1; shift
OUT=/root/e2e/GX-blk/logs/reattach-$L; mkdir -p $OUT
exec > >(tee $OUT/transcript.txt) 2>&1
off=$(stat -c %s /var/log/xen/console/guest-$F.log)
echo "== $(date -u +%T) $L kernel(F)=$(qvm-prefs $F kernel) writes: $*"
qvm-block attach $F $DEV; sleep 2
FID=$(xl domid $F)
qvm-run -u root -p --no-gui $F 'lsblk /dev/xvdi | tail -1'
for s in "$@"; do qvm-run -u root -p --no-gui $B "xenstore-write backend/vbd/$FID/51840/state $s"; sleep 1; done
qvm-run -u root -p --no-gui $F 'xenstore-read device/vbd/51840/state'
time qvm-block detach $F $DEV; echo "detach rc=$?"; sleep 2
qvm-block attach $F $DEV; echo "attach rc=$?"; sleep 3
qvm-run -u root -p --no-gui $F 'lsblk /dev/xvdi 2>&1 | tail -1; xenstore-read device/vbd/51840/state; dd if=/dev/xvdi of=/dev/null bs=1M count=4 iflag=direct status=none && echo read-ok'
qvm-block detach $F $DEV; echo "final detach rc=$?"
sleep 2
tail -c +$((off+1)) /var/log/xen/console/guest-$F.log > $OUT/console-$F.log
grep -E "vbd|blkfront|BUG|WARN" $OUT/console-$F.log | cut -c1-160
