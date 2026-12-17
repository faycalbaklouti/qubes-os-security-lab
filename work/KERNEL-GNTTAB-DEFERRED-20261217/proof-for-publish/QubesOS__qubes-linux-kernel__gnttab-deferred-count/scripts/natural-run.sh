#!/bin/bash
# dom0 (testhost): natural reproduction run on an unmodified kernel.
# usage: natural-run.sh SRC DST SECONDS LOGDIR
# Both vCPUs of SRC share one physical CPU and two CPU hogs run inside SRC,
# so vCPUs and tasks get preempted often, as on a busy system.
set -u
SRC=$1 DST=$2 DUR=$3 LOG=$4
mkdir -p "$LOG"
D=/root/gnttab-test
{
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) xen=$(xl info | awk '/xen_version/{print $3}') dom0_kernel=$(uname -r)"
qvm-start --skip-if-running "$DST"
qvm-run -q -u root -p "$DST" 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\necho ready\nexec cat >/dev/null\n" > /usr/local/etc/qubes-rpc/test.GnttabSleep && printf "#!/bin/sh\necho ok\n" > /usr/local/etc/qubes-rpc/test.GnttabEcho && chmod 755 /usr/local/etc/qubes-rpc/test.Gnttab*'
qvm-start --skip-if-running "$SRC"
qvm-run -q -u root -p "$SRC" 'mkdir -p /rw/gnttab-test'
for f in load.sh counters.sh; do
    qvm-run -q -u root --pass-io "$SRC" "cat > /rw/gnttab-test/$f && chmod 755 /rw/gnttab-test/$f" < "$D/$f"
done
xl vcpu-pin "$SRC" all 10
xl vcpu-list "$SRC"
qvm-run -q -u root -p "$SRC" 'uname -r; cat /sys/module/grant_table/parameters/free_per_iteration; /rw/gnttab-test/counters.sh arm; /rw/gnttab-test/counters.sh show'
qvm-run -q -u root -p "$SRC" "for i in 1 2; do (timeout $DUR sh -c 'while :; do :; done' &) ; done; TARGET=$DST /rw/gnttab-test/load.sh kill $DUR 3; /rw/gnttab-test/counters.sh show; sort /run/gnt-test.err 2>/dev/null | uniq -c | sort -rn | head -n 3"
echo "end=$(date -u +%FT%TZ)"
} > "$LOG/run.log" 2>&1
qvm-run -q -u root -p "$SRC" 'dmesg' > "$LOG/dmesg.txt" 2>&1
cp "/var/log/xen/console/guest-$SRC.log" "$LOG/console.log" 2>/dev/null
echo RUN_DONE >> "$LOG/run.log"
