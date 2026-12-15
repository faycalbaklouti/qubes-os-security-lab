#!/bin/bash
L=/srv/e2e/u55v
echo "aws4 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) utc=$(date -u +%FT%TZ)"
P=$(cat $L/vm/qemu.pid 2>/dev/null); echo "lab qemu pid: ${P:-none}"
[ -n "$P" ] && kill "$P" 2>/dev/null; sleep 3; [ -n "$P" ] && kill -9 "$P" 2>/dev/null
systemctl --user stop dom0-mux@u55v 2>&1; systemctl --user reset-failed dom0-mux@u55v 2>/dev/null
sleep 2
pgrep -f -a "qubes-u55v" | grep -v pgrep | grep -v "clean-u55v" || echo "NO_U55V_QEMU_LEFT"
pgrep -f -a "/srv/e2e/u55v" | grep -v pgrep | grep -v "clean-u55v" || echo "NO_U55V_PROCESSES_LEFT"
du -sh $L 2>/dev/null
rm -rf $L
[ -e $L ] && echo "U55V_DIR_STILL_PRESENT" || echo "U55V_DIR_REMOVED"
systemctl --user is-active dom0-mux@u55v 2>&1 | head -1
df -h /srv | tail -1
sh /srv/e2e/scripts/lab-capacity.sh 16
