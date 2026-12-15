#!/bin/bash
# Host side helpers for one lab, sourced: LAB must be set. run <log name> <max seconds> <script in /root/t> [arguments]
W=/lab; B=$W/bin; L=$W/logs; VM=/vm/$LAB/vm
step() { echo "$LAB: $* $(date -u +%FT%TZ)"; }
run() {
    local name=$1 max=$2; shift 2
    echo "bash /root/t/$*" > /tmp/$LAB-$name.sh
    $B/d0bg.sh start $LAB "$name" /tmp/$LAB-$name.sh | tail -1
    $B/d0bg.sh wait $LAB "$name" "$max" | tail -1
    rm -f /tmp/$LAB-$name.sh
}
get() { timeout 900 $B/d0.py $LAB 600 --get "$1" "$2" || echo "fetch of $1 failed"; }
poweroff_lab() {
    local P t0
    P=$(cat $VM/qemu.pid)
    echo 'sync; systemctl poweroff' | timeout 40 $B/d0.py $LAB 20 - >/dev/null 2>&1 || true
    t0=$(date +%s)
    while kill -0 "$P" 2>/dev/null && [ $(( $(date +%s) - t0 )) -lt 900 ]; do sleep 5; done
    if kill -0 "$P" 2>/dev/null; then echo "$LAB: STILL_RUNNING after 900 s"; return 1; fi
    echo "$LAB: powered off after $(( $(date +%s) - t0 )) s"
}
