#!/bin/bash
# R1-254-REWORK: remove the private lab r1v2 from this host (recipe in ISSUE-FIX-RULES.md section 3)
LAB=r1v2
DIR=/srv/e2e/$LAB
VM=$DIR/vm
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
    pid=$(cat "$VM/qemu.pid")
    echo "stopping lab $LAB qemu pid $pid"
    kill "$pid"
    for _ in $(seq 30); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
    kill -0 "$pid" 2>/dev/null && { echo "qemu still running, SIGKILL"; kill -9 "$pid"; }
fi
pgrep -af "qemu-system.*qubes-$LAB" || echo "no qubes-$LAB qemu process"
rm -rf "$DIR" && echo "$DIR removed"
ls /srv/e2e
