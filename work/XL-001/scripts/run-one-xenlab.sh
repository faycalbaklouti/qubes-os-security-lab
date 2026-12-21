#!/bin/bash
set -euo pipefail
VM="$1"
IMAGE="$2"
BUILD="$3"
TAG="$4"
R="/srv/qubes-lab/runs/completion-20261212/XL-001"
DST="$R/logs/$TAG"
mkdir -p "$DST"

exec > >(tee "$DST/host-run.log") 2>&1

echo "=== HOST ENV ($TAG) ==="
echo "utc=$(date -u +%FT%TZ) aws_host=$(hostname) aws_boot_id=$(cat /proc/sys/kernel/random/boot_id) aws_ksm_run=$(cat /sys/kernel/mm/ksm/run)"

xenlab start "$VM" "$IMAGE" "$BUILD"
trap 'xenlab stop "$VM" || true' EXIT

for t in xl001-oldgt xl001-gtleak xl001-dummy-a xl001-dummy-b xl001-dummy-ctrl xl001-pvnorm; do
    xenlab copy "$VM" "$R/scripts/xtf-tests/$t" "/opt/xtf/tests/$t" < /dev/null
done
xenlab copy "$VM" "$R/scripts/xenlab-dom0-suite.sh" "/root/xenlab-dom0-suite.sh" < /dev/null

xenlab ssh "$VM" "make -C /opt/xtf -j4 >/tmp/xtf-build.log 2>&1 && chmod +x /root/xenlab-dom0-suite.sh && /root/xenlab-dom0-suite.sh $TAG" < /dev/null

xenlab ssh "$VM" "tar -C /root/xl001-logs/$TAG -cf - ." < /dev/null | tar -C "$DST" -xf -
domid=$(cat "$DST/oldgt-lead.domid")
echo "=== TRIGGERING OLDGT LEAD DESTROY (domid=$domid) ==="
timeout 20 xenlab ssh "$VM" "sync; xenstore-write /local/domain/$domid/data/xl001 go; sleep 2; xl domid xl001-oldgt-lead >/dev/null 2>&1 && xl destroy xl001-oldgt-lead || true; sleep 2; cat /var/log/xen/console/guest-xl001-oldgt-lead.log; xl list" < /dev/null || echo "=== SSH LOST (Xen halted with noreboot as expected) ==="
sleep 3

cp "/srv/qubes-lab/xenlab/run/$VM/serial.log" "$DST/serial.log"
echo "=== SERIAL LOG TAIL ($TAG) ==="
tail -n 90 "$DST/serial.log"

xenlab stop "$VM"
trap - EXIT
echo "=== RUN COMPLETE ($TAG) ==="
