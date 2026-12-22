#!/bin/bash
set -euo pipefail

TAG=$1
IMAGE=$2
BUILD=$3
PORT=${4:-22544}

VMSH=/tmp/xl044-pkg/vm.sh
PKG=/tmp/xl044-pkg
LOGDIR=/tmp/xl044-logs
mkdir -p "$LOGDIR"

echo "=== CAPACITY CHECK BEFORE $TAG ==="
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 4
echo "aws_boot_id=$(cat /proc/sys/kernel/random/boot_id) aws_ksm_run=$(cat /sys/kernel/mm/ksm/run)" > "$LOGDIR/${TAG}-host.txt"

"$VMSH" stop "$TAG" 2>/dev/null || true
"$VMSH" start "$TAG" "$IMAGE" "$BUILD" "$PORT" "iommu=force,verbose" | tee -a "$LOGDIR/${TAG}-host.txt"

"$VMSH" ssh "$TAG" "rm -rf /opt/xtf/tests/xl044-iomem /root/xl044 && mkdir -p /root/xl044" < /dev/null
"$VMSH" copy "$TAG" "$PKG/xtf-xl044-iomem" /opt/xtf/tests/xl044-iomem
"$VMSH" copy "$TAG" "$PKG/skip_unmap.c" /root/xl044/skip_unmap.c
"$VMSH" copy "$TAG" "$PKG/ctl.c" /root/xl044/ctl.c
"$VMSH" copy "$TAG" "$PKG/build.sh" /root/xl044/build.sh
"$VMSH" copy "$TAG" "$PKG/run_v001c03.sh" /root/xl044/run_v001c03.sh

"$VMSH" ssh "$TAG" "bash /root/xl044/build.sh" < /dev/null > "$LOGDIR/${TAG}-build.log" 2>&1
"$VMSH" ssh "$TAG" "bash /root/xl044/run_v001c03.sh" < /dev/null 2>&1 | tee "$LOGDIR/${TAG}.log"

"$VMSH" ssh "$TAG" "cat /var/log/xen/console/guest-xl044-ctrl.log 2>/dev/null || true" < /dev/null > "$LOGDIR/${TAG}-guest-ctrl.log"
"$VMSH" ssh "$TAG" "cat /var/log/xen/console/guest-xl044-g1.log 2>/dev/null || true" < /dev/null > "$LOGDIR/${TAG}-guest-g1.log"
"$VMSH" ssh "$TAG" "cat /var/log/xen/console/guest-xl044-g2.log 2>/dev/null || true" < /dev/null > "$LOGDIR/${TAG}-guest-g2.log"
"$VMSH" ssh "$TAG" "cat /var/log/xen/console/guest-xl044-stub.log 2>/dev/null || true" < /dev/null > "$LOGDIR/${TAG}-guest-stub.log"

cp "/tmp/xl044-e2e/${TAG}/serial.log" "$LOGDIR/${TAG}-serial.log"
"$VMSH" stop "$TAG"
rmdir "/tmp/xl044-e2e/${TAG}" 2>/dev/null || true
echo "=== FINISHED AND STOPPED $TAG ==="
