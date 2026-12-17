#!/bin/bash
# dom0 (testhost): one counted arm of the kill load on one caller qube with a
# diagnostic kernel (warn_limit 0, so every warning is counted).
# usage: [SRC=qube] diag-arm.sh KERNEL DELAY_US SECONDS WORKERS LOGDIR
set -u
K=$1 DELAY=$2 DUR=$3 PAR=$4 LOG=$5
SRC=${SRC:-caller}
D=/root/gnttab-test
mkdir -p "$LOG"
{
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) qube=$SRC kernel=$K delay_us=$DELAY seconds=$DUR workers=$PAR"
if [ "$(qvm-prefs $SRC kernel)" != "$K" ] || ! qvm-check -q --running $SRC; then
    qvm-shutdown --wait --timeout 60 $SRC 2>/dev/null
    qvm-prefs $SRC netvm ''
    qvm-prefs $SRC kernel "$K"
    qvm-start $SRC
fi
qvm-start --skip-if-running peer
qvm-run -q -u root -p $SRC 'mkdir -p /rw/gnttab-test'
for f in load.sh counters.sh; do
    qvm-run -q -u root --pass-io $SRC "cat > /rw/gnttab-test/$f && chmod 755 /rw/gnttab-test/$f" < "$D/$f"
done
qvm-run -q -u root -p $SRC "uname -r; sysctl kernel.warn_limit; /rw/gnttab-test/counters.sh arm; dmesg -C; echo $DELAY > /sys/module/grant_table/parameters/diag_add_delay_us; echo delay_us=\$(cat /sys/module/grant_table/parameters/diag_add_delay_us); /rw/gnttab-test/counters.sh show; /rw/gnttab-test/load.sh kill $DUR $PAR; /rw/gnttab-test/counters.sh show; echo 0 > /sys/module/grant_table/parameters/diag_add_delay_us"
echo "end=$(date -u +%FT%TZ)"
} > "$LOG/run.log" 2>&1
qvm-run -q -u root -p $SRC dmesg > "$LOG/dmesg.txt" 2>&1
echo "gnttab WARN lines in this arm: $(grep -c 'WARNING:.*gnttab_handle_deferred' "$LOG/dmesg.txt")" >> "$LOG/run.log"
echo ARM_DONE >> "$LOG/run.log"
