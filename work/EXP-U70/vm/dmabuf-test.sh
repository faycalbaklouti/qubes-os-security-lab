#!/bin/bash
set -u
echo "=== gntdev dma-buf export test date=$(date -u +%FT%TZ)"
echo "dom0_kernel=$(uname -r) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl create -p /root/guest-dmabuf.cfg > /dev/null 2>&1
DOMID=$(xl domid e2e-exp-u70-dmabuf)
echo "guest e2e-exp-u70-dmabuf domid=$DOMID (PVH, tip kernel, exporter side)"
rm -f /tmp/gntshare.in
mkfifo /tmp/gntshare.in
/root/gntshare "$DOMID" 8 < /tmp/gntshare.in > /tmp/gntshare.out 2>&1 &
GS=$!
exec 4> /tmp/gntshare.in
for i in $(seq 1 50); do grep -q REFS /tmp/gntshare.out && break; sleep 0.2; done
REFS=$(grep REFS /tmp/gntshare.out | cut -d' ' -f2-)
echo "dom0 granted 8 pages to domain $DOMID: refs $REFS"
xenstore-write "/local/domain/$DOMID/data/exp-u70-refs" "$REFS"
xenstore-chmod "/local/domain/$DOMID/data/exp-u70-refs" n0 "r$DOMID"
xl unpause "$DOMID"
LOG=/var/log/xen/console/guest-e2e-exp-u70-dmabuf.log
for i in $(seq 1 240); do grep -a -q EXPU70_GUEST_DONE "$LOG" 2>/dev/null && break; sleep 2; done
echo "--- guest console (test output and guest kernel warnings)"
grep -a -E '^D[0-9]|DMABUF_TEST_DONE|FAIL|GUEST_KERNEL_WARNINGS|WARNING|BUG|KFENCE|Oops|corruption|EXPU70_GUEST' "$LOG" | head -60
echo > /proc/self/fd/4
exec 4>&-
wait $GS
echo "--- dom0 view of the granted pages after the guest wrote through its dma-buf mapping"
grep PAGE /tmp/gntshare.out | head -3
xl destroy "$DOMID"
echo "=== end gntdev dma-buf export test"
