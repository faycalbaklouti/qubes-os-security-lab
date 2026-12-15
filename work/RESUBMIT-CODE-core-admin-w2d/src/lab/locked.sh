#!/bin/bash
# usage: flock /root/e2e/LOCK bash locked.sh <25|26> <patched rpm> <note>
# Under the lab's package lock: install the rebuilt package, run the cases,
# put the signed stock package back and check it with rpm -V.
. /root/e2e/w2d/common.sh
N=$1
FIX=$2
NOTE=$3
exec > >(tee $L/$N-swap.log) 2>&1
SWAPPED=0
REVERTED=0
revert() {
    [ $SWAPPED = 1 ] || return
    [ $REVERTED = 1 ] && return
    REVERTED=1
    echo "=== PUT THE STOCK PACKAGE BACK ==="
    swap_to $STOCK "stock again"
    run rpm -V qubes-core-dom0
    echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-admin-w2d END qubes-core-dom0 is $(rpm -q qubes-core-dom0); rpm -V output lines: $(rpm -V qubes-core-dom0 | wc -l)" >> /root/e2e/SWAP.log
    run tail -4 /root/e2e/SWAP.log
    run dmsetup info -c --noheadings -o name,attr
}
trap revert EXIT
ids
run fuser -v /root/e2e/LOCK
run sha256sum $STOCK $FIX
run rpm -K $STOCK
echo "--- is anyone else changing qubes right now? ---"
for _ in $(seq 1 60); do
    others_busy >/dev/null || break
    others_busy
    sleep 10
done
if others_busy >/dev/null; then
    echo "ABORT: someone else is still changing qubes"
    exit 3
fi
echo "--- rpm -V before the swap ---"
run rpm -V qubes-core-dom0
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-admin-w2d START $NOTE" >> /root/e2e/SWAP.log
echo "=== INSTALL THE REBUILT PACKAGE ==="
SWAPPED=1
swap_to $FIX "$NOTE"
if [ "$N" = 25 ]; then
    bash $W/25-cases.sh patched full
else
    bash $W/26-cases.sh patched full
fi
revert
echo "=== locked part done $(date -u +%FT%TZ) ==="
