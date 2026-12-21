#!/bin/bash
set -euo pipefail
VM="$1"
TAG="$2"
DST="/srv/qubes-lab/runs/completion-20261212/XL-001/logs/$TAG"
mkdir -p "$DST"

xenlab ssh "$VM" "
domid=\$(cat /root/xl001-logs/$TAG/oldgt-lead.domid)
xl dmesg -c >/dev/null
xl debug-keys q
sleep 0.3
xl dmesg > /root/xl001-logs/$TAG/oldgt-lead-before-go.q
tar -C /root/xl001-logs/$TAG -cf - .
" < /dev/null | tar -C "$DST" -xf -

echo "=== SAVED FILES IN $DST ==="
ls -la "$DST"

echo "=== DOMID BEFORE GO (from oldgt-lead-before-go.q) ==="
domid=$(cat "$DST/oldgt-lead.domid")
awk -v d="${domid}:" '
    /General information for domain|VCPU information and callbacks for domain|Notifying guest/ {
        on = ($NF == d)
    }
    on' "$DST/oldgt-lead-before-go.q" | head -n 45

echo "=== TRIGGERING data/xl001 = go FOR OLDGT LEAD (domid=$domid) ==="
timeout 15 xenlab ssh "$VM" "sync; xenstore-write /local/domain/$domid/data/xl001 go; sleep 3" < /dev/null || echo "(ssh exited/disconnected)"
sleep 3

cp "/srv/qubes-lab/xenlab/run/$VM/serial.log" "$DST/serial.log"
echo "=== TAIL OF SERIAL LOG ($TAG) ==="
tail -n 90 "$DST/serial.log"

echo "=== STOPPING $VM ==="
xenlab stop "$VM"
