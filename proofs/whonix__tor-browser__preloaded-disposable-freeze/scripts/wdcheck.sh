#!/bin/bash
# usage: wdcheck.sh DVM PAUSE_S  (dom0) - preload one disposable, keep it paused
# PAUSE_S seconds, use it, and print the systemd watchdog kills it logged.
set -u
cd "$(dirname "$0")/.."
DVM=$1; PAUSE=$2
out=logs/watchdog-after-pause-${PAUSE}s.txt
qvm-features "$DVM" preload-dispvm-max 1
d=""
for _ in $(seq 300); do
    d=$(qvm-features "$DVM" preload-dispvm 2>/dev/null | awk '{print $1}')
    [ -n "$d" ] && [ -n "$(qvm-features "$d" preload-dispvm-completed 2>/dev/null)" ] && \
        [ "$(qvm-ls --raw-data --fields state "$d")" = Paused ] && break
    sleep 2
done
echo "preload $d paused at $(date -u +%T), waiting ${PAUSE}s" | tee "$out"
sleep "$PAUSE"
timeout 300 qvm-run --dispvm="$DVM" -u root -p --no-gui \
    'sleep 15; echo "uptime $(cut -d" " -f1 /proc/uptime)"; journalctl -b -o short-monotonic --no-pager --grep "Watchdog timeout|unpaused" | cut -c1-160' \
    >>"$out" 2>&1 &
qpid=$!
sleep 5
qvm-features "$DVM" preload-dispvm-max 0
wait "$qpid"
for x in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' -v t="$DVM" '$2=="DispVM" && $3==t {print $1}'); do
    qvm-kill "$x" >/dev/null 2>&1
done
echo "used disposable $d; left: $(qvm-ls --raw-data --fields name,class,template | awk -F'|' -v t="$DVM" '$2=="DispVM" && $3==t' | wc -l)" | tee -a "$out"
cat "$out"
