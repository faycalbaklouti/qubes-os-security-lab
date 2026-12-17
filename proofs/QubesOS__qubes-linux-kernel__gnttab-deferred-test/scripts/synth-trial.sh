#!/bin/bash
# dom0: one trial of the synthetic grant-free load on an unmodified kernel.
# usage: synth-trial.sh KERNEL SECONDS CAP_PERCENT POOL LEAD_MS DELAY_MS LOGDIR
set -u
K=$1 DUR=$2 CAP=$3 POOL=$4 LEAD=$5 DELAY=$6 LOG=$7
V=${V:-gnttab-test-victim} P=${P:-gnttab-test-peer}
D=/root/gnttab-test
mkdir -p "$LOG"
{
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) xen=$(xl info | awk '/xen_version/{print $3}') kernel=$K seconds=$DUR cap=$CAP pool=$POOL lead_ms=$LEAD delay_ms=$DELAY"
echo "dom0 packages: $(rpm -q xen-libs xen-hvm-stubdom-linux qubes-core-dom0 | tr '\n' ' ')qubesd=$(systemctl is-active qubesd)"
if [ "$(qvm-prefs $V kernel)" != "$K" ]; then
    qvm-shutdown --wait --timeout 60 $V 2>/dev/null
    qvm-prefs $V kernel "$K"
fi
qvm-start --skip-if-running $V
qvm-start --skip-if-running $P
for q in $V $P; do
    qvm-run -q -u root --pass-io $q 'mkdir -p /rw/gnttab-test && rm -f /run/gnt-ctrl'
done
qvm-run -q -u root --pass-io $V 'cat > /rw/gnttab-test/gnt_victim.py' < $D/gnt_victim.py
qvm-run -q -u root --pass-io $P 'cat > /rw/gnttab-test/gnt_peer.py' < $D/gnt_peer.py
VDOM=$(xl domid $V) PDOM=$(xl domid $P)
qvm-run -q -u root --pass-io $V 'uname -r; nproc; cat /sys/module/grant_table/parameters/free_per_iteration; sysctl kernel.warn_limit kernel.panic_on_warn; dmesg -C'
xl sched-credit2 -d $V -c "$CAP"
xl sched-credit2 -d $V
xl vcpu-list $V $P
qvm-run -q -u root --pass-io $V "python3 /rw/gnttab-test/gnt_victim.py --peer-domid $PDOM --seconds $DUR --pool $POOL --lead-ms $LEAD --delay-ms $DELAY" > "$LOG/victim.log" 2>&1 &
VPID=$!
G=
for i in $(seq 1 60); do
    G=$(qvm-run -q -u root --pass-io $V 'cat /run/gnt-ctrl 2>/dev/null')
    [ -n "$G" ] && break
    sleep 1
done
echo "ctrl grefs: $G"
qvm-run -q -u root --pass-io $P "python3 /rw/gnttab-test/gnt_peer.py $VDOM $G" > "$LOG/peer.log" 2>&1 &
PPID2=$!
wait $VPID
echo "victim rc=$?"
wait $PPID2
echo "peer rc=$?"
xl sched-credit2 -d $V -c 0
tail -n 3 "$LOG/victim.log"
cat "$LOG/peer.log"
echo "end=$(date -u +%FT%TZ)"
} > "$LOG/run.log" 2>&1
qvm-run -q -u root --pass-io $V 'dmesg' > "$LOG/dmesg.txt" 2>&1
echo "gnttab WARN lines: $(grep -c 'WARNING:.*gnttab_handle_deferred' "$LOG/dmesg.txt")" >> "$LOG/run.log"
echo TRIAL_DONE >> "$LOG/run.log"
