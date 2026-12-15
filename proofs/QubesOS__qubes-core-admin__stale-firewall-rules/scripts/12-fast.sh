#!/bin/bash
set -u
. "$(dirname "$0")/lib.sh"
ARM=$1
LOG=$D/$ARM/fast
mkdir -p "$LOG"
EV=$LOG/events.log
: > "$EV"
ev "arm=$ARM host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) pkg=$(rpm -q qubes-core-dom0)"
qvm-start --skip-if-running "$UP"; qvm-start --skip-if-running "$FW1"; qvm-start --skip-if-running "$FW2"
qvm-start --skip-if-running "$C1"
qvm-prefs "$C1" netvm "$FW1"; set_open "$C1"
IP=$(ipof "$C1")
sniff_start "$LOG/arrivals.log"
for i in 1 2 3 4 5; do
    set_open "$C1"; sleep 3
    qvm-prefs "$C1" netvm "$FW2"
    set_strict_host "$C1" fast.example.com
    ev "FAST-$i: on fw2 with strict rules: $(wait_strict)"
    flushdns "$FW1"
    ev "BEGIN FAST-$i"
    qvm-prefs "$C1" netvm "$FW1"
    sleep 3
    ev "END FAST-$i"
    ev "FAST-$i: chain on fw1 afterwards: [$(chainsum "$FW1" "$IP")]"
done
set_open "$C1"
sniff_stop
qr "$UP" 'journalctl -u test-dns --no-pager -o short-iso --since "-3min" | grep fast.example.com | tail -12' > "$LOG/dns-journal.txt" 2>&1
python3 "$D/count.py" scenarios "$LOG/arrivals.log" "$EV" | tee "$LOG/counts.txt"
echo "FAST-DONE $ARM"
