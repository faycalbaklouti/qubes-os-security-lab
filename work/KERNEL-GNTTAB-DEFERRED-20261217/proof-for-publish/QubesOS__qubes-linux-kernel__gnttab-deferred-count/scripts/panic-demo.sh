#!/bin/bash
# dom0 (testhost): run the kill load with kernel.warn_limit=1 (the value
# security-misc sets in Whonix) and report whether the caller qube survives.
# usage: [SRC=qube] panic-demo.sh KERNEL DELAY_US SECONDS WORKERS LOGDIR
set -u
K=$1 DELAY=$2 DUR=$3 PAR=$4 LOG=$5
SRC=${SRC:-caller-d}
D=/root/gnttab-test
mkdir -p "$LOG"
exec > "$LOG/panic-demo.log" 2>&1
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) qube=$SRC kernel=$K delay_us=$DELAY seconds=$DUR workers=$PAR"
qvm-shutdown --wait --timeout 60 "$SRC" 2>/dev/null
qvm-prefs "$SRC" kernel "$K"
qvm-prefs "$SRC" netvm ''
qvm-start --skip-if-running peer
qvm-start "$SRC"
CON=/var/log/xen/console/guest-$SRC.log
OFF=$(stat -c %s "$CON")
qvm-run -q -u root -p "$SRC" 'mkdir -p /rw/gnttab-test'
for f in load.sh counters.sh; do
    qvm-run -q -u root --pass-io "$SRC" "cat > /rw/gnttab-test/$f && chmod 755 /rw/gnttab-test/$f" < "$D/$f"
done
qvm-run -q -u root -p "$SRC" "uname -r; sysctl -w kernel.warn_limit=1; echo $DELAY > /sys/module/grant_table/parameters/diag_add_delay_us; echo delay_us=\$(cat /sys/module/grant_table/parameters/diag_add_delay_us)"
qvm-run -q -u root -p "$SRC" "(nohup /rw/gnttab-test/load.sh kill $DUR $PAR > /tmp/load.out 2>&1 < /dev/null &)"
sleep 5
qvm-run -q -u root -p "$SRC" 'pgrep -c -f load.sh'
t0=$(date +%s)
while [ $(( $(date +%s) - t0 )) -lt $((DUR + 20)) ]; do
    qvm-check -q --running "$SRC" 2>/dev/null || break
    sleep 2
done
if qvm-check -q --running "$SRC" 2>/dev/null; then
    echo "RESULT: $SRC still running after $(( $(date +%s) - t0 )) s of load"
    qvm-run -q -u root -p "$SRC" 'cat /tmp/load.out; echo "warn_count=$(cat /sys/kernel/warn_count) gnttab_WARN_lines=$(dmesg | grep -c "WARNING:.*gnttab_handle_deferred")"'
else
    echo "RESULT: $SRC stopped after $(( $(date +%s) - t0 )) s of load"
fi
tail -c +$((OFF + 1)) "$CON" > "$LOG/console-tail.log"
grep -n -E 'Kernel panic|warned too often|WARNING:|RIP: .*gnttab|RAX:' "$LOG/console-tail.log" | head -n 12
echo "end=$(date -u +%FT%TZ)"
echo DEMO_DONE
