#!/bin/bash
# dom0: one run of a qubes-core-admin integration test with qubesd stopped.
# usage: window.sh KERNEL TESTNAME LOGDIR [head|base] [DESTROY_VM2_AFTER_S]
# The test qubes run on VM kernel KERNEL (set in the test's copy of
# qubes.xml only). A monitor records the kernel image and the CPU cap of
# test-inst-vm1 once a second and copies its console log. With the last
# argument, test-inst-vm2 is destroyed that many seconds into the capped
# load, to check the test's teardown.
set -u
K=$1 NAME=$2 LOG=$3 MISC=${4:-head} DESTROY=${5:-}
LANE=gnttab-integ
D=/root/e2e/$LANE
BID=$(cat /proc/sys/kernel/random/boot_id)
systemctl is-active -q gnttab-integ-lock || { echo NO_LOCK; exit 1; }
mkdir -p "$LOG"
cp "$D/kit/misc-$MISC.py" "$D/kit/tree/qubes/tests/integ/misc.py"
# quiet: no qubesd log line for 2 minutes, or for at least the last 60 s
# after the first 30 s of this lane's own qubesd restart, and no qvm-
# client of another lane running
quiet=
for i in $(seq 1 60); do
    now=$(date -u +%s)
    since=$((now - 120))
    last=$(cat "$D/last-window-end" 2> /dev/null || echo 0)
    [ $((last + 30)) -gt "$since" ] && since=$((last + 30))
    busy=$(journalctl -u qubesd --since "@$since" -q 2> /dev/null | wc -l)
    clients=$(pgrep -af '/usr/bin/qvm-' | grep -cv -e qvm-start-daemon -e qvm-start-gui)
    if [ $((now - since)) -ge 60 ] && [ "$busy" = 0 ] && [ "$clients" = 0 ]; then quiet=1; break; fi
    sleep 10
done
[ -n "$quiet" ] || { echo "NOT_QUIET busy=$busy clients=$clients"; exit 3; }
{
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$BID ksm_run=$(cat /sys/kernel/mm/ksm/run) xen=$(xl info | awk '/xen_version/{print $3}') scheduler=$(xl info | awk '/xen_scheduler/{print $3}') vm_kernel=$K test=$NAME misc=$MISC destroy_vm2_after=${DESTROY:-none}"
echo "dom0: $(rpm -q qubes-core-dom0 xen-hypervisor libvirt-daemon-driver-libxl | tr '\n' ' ')"
echo "misc.py sha256: $(sha256sum "$D/kit/tree/qubes/tests/integ/misc.py" | cut -c1-64)"
echo "helper sha256: $(sha256sum /usr/share/qubes/tests-data/free-mapped-grants | cut -c1-64)"
} > "$LOG/run.log"
echo "$(date -u +%FT%TZ) $LANE NOTE: integration test $NAME on VM kernel $K with qubesd stopped (4.3.53 tree plus test on PYTHONPATH); the test serves its API sockets in /run/gnttab-integ, so calls to /var/run/qubesd*.sock fail until qubesd is back; throwaway qubes test-inst-*, holding LOCK (boot_id $BID)" >> /root/e2e/SWAP.log
systemctl stop qubesd
CONSOLE=/var/log/xen/console/guest-test-inst-vm1.log
OFFSET=$(stat -c %s "$CONSOLE" 2> /dev/null || echo 0)
(
    capped= destroyed= last= image=
    end=$((SECONDS + 900))
    while [ $SECONDS -lt $end ]; do
        if xl domid test-inst-vm1 > /dev/null 2>&1; then
            cap=$(xl sched-credit2 -d test-inst-vm1 2>/dev/null | awk 'NR==2 {print $4}')
            if [ -z "$image" ]; then
                image=$(xl list -l test-inst-vm1 2>/dev/null | grep -m1 -o '"kernel": "[^"]*"')
                echo "$(date -u +%T.%N | cut -c1-12) vm1 $image"
            fi
            if [ -n "$cap" ] && [ "$cap" != "$last" ]; then
                echo "$(date -u +%T.%N | cut -c1-12) vm1 cap=$cap"
                last=$cap
            fi
            [ "$cap" = 5 ] && [ -z "$capped" ] && capped=$SECONDS
            if [ -n "$DESTROY" ] && [ -n "$capped" ] && [ -z "$destroyed" ] && [ $((SECONDS - capped)) -ge "$DESTROY" ]; then
                echo "$(date -u +%T.%N | cut -c1-12) destroying test-inst-vm2"
                xl destroy test-inst-vm2
                destroyed=1
            fi
        fi
        sleep 0.2
    done
) > "$LOG/monitor.log" 2>&1 &
MON=$!
timeout --kill-after=30 900 env E2E_KERNEL="$K" PYTHONPATH="$D/kit/tree" python3 "$D/kit/e2e_run.py" -v -o "$LOG/test.log" "$NAME" < /dev/null > "$LOG/runner.out" 2>&1
RC=$?
tail -c +$((OFFSET + 1)) "$CONSOLE" > "$LOG/vm1-console.log" 2> /dev/null
sleep 2
pkill -P $MON 2> /dev/null
kill $MON 2> /dev/null
systemctl start qubesd
date -u +%s > "$D/last-window-end"
{
echo "runner rc=$RC"
echo "end=$(date -u +%FT%TZ) qubesd=$(systemctl is-active qubesd)"
echo "left: domains $(xl list | grep -c test-inst) libvirt $(virsh -c xen:/// list --all --name 2> /dev/null | grep -c test-inst) volumes $(lvs --noheadings -o lv_name 2> /dev/null | grep -c test-inst) qrexec-client $(pgrep -fc 'qrexec-client.*test-inst')"
} >> "$LOG/run.log"
echo "$(date -u +%FT%TZ) $LANE NOTE: integration test $NAME on $K done (runner exit $RC), qubesd $(systemctl is-active qubesd), test-inst domains left $(xl list | grep -c test-inst) (boot_id $BID)" >> /root/e2e/SWAP.log
tail -n 4 "$LOG/run.log"
grep -E '^(test_|FAIL|ERROR|OK|Ran |AssertionError|    self.assert)' "$LOG/runner.out" | tail -n 8
echo WINDOW_DONE
