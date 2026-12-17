#!/bin/bash
# dom0: network teardown load like qubes.tests.integ.network test_111 and
# test_113 (detach/attach the client, kill/restart its net qube) while the
# client sends a flood ping. Counts gnttab_add_deferred() calls in the client
# by the task that made them, and grant-table warnings.
# usage: net-trial.sh KERNEL ITERATIONS CAP_PERCENT LOGDIR
set -u
K=$1 N=$2 CAP=$3 LOG=$4
C=gnttab-test-client NET=gnttab-test-net IP=192.168.123.45
mkdir -p "$LOG"
setup_net() {
    qvm-run -q -u root --pass-io $NET "ip link add test0 type dummy; ip link set test0 up; ip addr add $IP/24 dev test0; nft add ip qubes custom-input ip daddr $IP accept"
}
wait_ping() {
    qvm-run -q -u root --pass-io $C "timeout 60 sh -c 'until ping -W 1 -n -c 1 $IP >/dev/null; do sleep 1; done'"
    echo "ping back rc=$?"
}
flood() {
    qvm-run -q -u root --pass-io $C "timeout $1 ping -q -f -s 1400 $IP" > /dev/null 2>&1 &
}
{
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) kernel=$K iterations=$N cap=$CAP"
echo "dom0 packages: $(rpm -q xen-libs xen-hvm-stubdom-linux qubes-core-dom0 | tr '\n' ' ')qubesd=$(systemctl is-active qubesd)"
if [ "$(qvm-prefs $C kernel)" != "$K" ]; then
    qvm-shutdown --wait --timeout 60 $C 2>/dev/null
    qvm-prefs $C kernel "$K"
fi
qvm-start --skip-if-running $NET
setup_net
qvm-start --skip-if-running $C
qvm-run -q -u root --pass-io $C 'uname -r; nproc; T=/sys/kernel/tracing; echo 0 > $T/tracing_on; echo > $T/trace; echo 8192 > $T/buffer_size_kb; grep -q gnt/add_deferred $T/kprobe_events || { echo "p:gnt/add_deferred gnttab_add_deferred" >> $T/kprobe_events; echo "p:gnt/handle_deferred gnttab_handle_deferred" >> $T/kprobe_events; }; echo 1 > $T/events/gnt/enable; echo 1 > $T/tracing_on; dmesg -C; cat /sys/kernel/warn_count'
[ "$CAP" != 0 ] && xl sched-credit2 -d $C -c "$CAP"
xl sched-credit2 -d $C
wait_ping
for i in $(seq 1 "$N"); do
    flood 15
    sleep 3
    qvm-kill $NET
    qvm-start $NET
    setup_net
    wait_ping
    flood 15
    sleep 3
    qvm-prefs $C netvm ''
    sleep 1
    qvm-prefs $C netvm $NET
    wait_ping
    echo "iteration $i done $(date -u +%T)"
done
wait
xl sched-credit2 -d $C -c 0
qvm-run -q -u root --pass-io $C 'T=/sys/kernel/tracing; echo 0 > $T/tracing_on; echo "add_deferred by task:"; grep "add_deferred:" $T/trace | sed -E "s/^ *([^ ]+)-[0-9]+ .*/\1/" | sort | uniq -c | sort -rn; echo "handle_deferred runs: $(grep -c handle_deferred: $T/trace)"; echo "warn_count=$(cat /sys/kernel/warn_count)"; echo "gnttab WARN lines: $(dmesg | grep -c "WARNING:.*gnttab_handle_deferred")"'
echo "end=$(date -u +%FT%TZ)"
} > "$LOG/run.log" 2>&1
qvm-run -q -u root --pass-io $C 'dmesg' > "$LOG/dmesg.txt" 2>&1
echo TRIAL_DONE >> "$LOG/run.log"
