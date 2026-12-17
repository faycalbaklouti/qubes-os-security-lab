#!/bin/bash
# dom0 (testhost): natural run of normal short qrexec calls (like sdwdate-gui's
# ConnectCheck) on an unmodified kernel, with both vCPUs of SRC on one
# physical CPU and two CPU hogs inside SRC.
# usage: natural-call-run.sh SRC DST PCPU SECONDS LOGDIR
set -u
SRC=$1 DST=$2 PCPU=$3 DUR=$4 LOG=$5
mkdir -p "$LOG"
D=/root/gnttab-test
{
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) qube=$SRC kernel=$(qvm-prefs $SRC kernel)"
qvm-start --skip-if-running "$DST"
qvm-start --skip-if-running "$SRC"
qvm-run -q -u root -p "$SRC" 'mkdir -p /rw/gnttab-test'
for f in load.sh counters.sh; do
    qvm-run -q -u root --pass-io "$SRC" "cat > /rw/gnttab-test/$f && chmod 755 /rw/gnttab-test/$f" < "$D/$f"
done
xl vcpu-pin "$SRC" all "$PCPU"
xl vcpu-list "$SRC"
qvm-run -q -u root -p "$SRC" 'uname -r; cat /sys/module/grant_table/parameters/free_per_iteration; sysctl kernel.warn_limit; /rw/gnttab-test/counters.sh arm; /rw/gnttab-test/counters.sh show'
qvm-run -q -u root -p "$SRC" "for i in 1 2; do (timeout $DUR sh -c 'while :; do :; done' &) ; done; TARGET=$DST /rw/gnttab-test/load.sh call $DUR 3; /rw/gnttab-test/counters.sh show; sort /run/gnt-test.err 2>/dev/null | uniq -c | sort -rn | head -n 3"
echo "end=$(date -u +%FT%TZ)"
} > "$LOG/run.log" 2>&1
qvm-run -q -u root -p "$SRC" 'dmesg' > "$LOG/dmesg.txt" 2>&1
cp "/var/log/xen/console/guest-$SRC.log" "$LOG/console.log" 2>/dev/null
qvm-shutdown --wait --timeout 60 "$SRC"
echo RUN_DONE >> "$LOG/run.log"
