#!/bin/bash
# EXP-U69 bare-metal check: test-only netback builds in a throwaway net qube, throwaway clients only.
set -uo pipefail
B=/root/e2e/EXP-U69/bm
ARM=$1; VAR=$2; WIDEN=$3; CYCLES=$4; BURST=$5
N=e2e-exp-u69-bn; A=e2e-exp-u69-ba; C1=e2e-exp-u69-bb1; C2=e2e-exp-u69-bb2
OUT=$B/logs/$ARM
mkdir -p $OUT
exec > >(tee -a $OUT/run.log) 2>&1
say() { echo "[$(date -u +%T)] $*"; }
rq() { timeout ${3:-120} qvm-run -q -u root -p --no-gui "$1" "$2"; }
CON=/var/log/xen/console/guest-$N.log
BOOT=$(cat /proc/sys/kernel/random/boot_id)
say "arm=$ARM variant=$VAR test_widen_ms=$WIDEN cycles=$CYCLES burst=$BURST dom0_boot_id=$BOOT ksm_run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q xen-hypervisor kernel-qubes-vm-6.18.66-2.qubes.fc41.x86_64 qubes-core-dom0
sha256sum $B/$VAR.ko
mkq() {
	qvm-check -q $1 2>/dev/null && return 0
	qvm-create -q --class AppVM --template fedora-44-xfce --label red $1
	qvm-prefs $1 vcpus 2; qvm-prefs $1 memory 800; qvm-prefs $1 maxmem 800
}
mkq $N; qvm-prefs $N provides_network True; qvm-prefs $N netvm ''; qvm-prefs $N memory 1000; qvm-prefs $N maxmem 1000
for q in $A $C1 $C2; do mkq $q; qvm-prefs $q netvm $N; done
qvm-shutdown --wait --timeout 120 $A $C1 $C2 2>/dev/null
qvm-shutdown --wait --timeout 120 $N 2>/dev/null
OFF=$(stat -c %s $CON 2>/dev/null || echo 0)
qvm-start $N || { say "net qube start failed"; exit 1; }
rq $N 'cat > /root/nb.ko' < $B/$VAR.ko
rq $N "uname -r; echo qube_boot_id=\$(cat /proc/sys/kernel/random/boot_id); cat /sys/kernel/debug/sched/preempt 2>/dev/null; rmmod xen_netback 2>/dev/null; insmod /root/nb.ko test_widen_ms=$WIDEN 2>/dev/null || insmod /root/nb.ko; lsmod | grep '^xen_netback'; grep -H . /sys/module/xen_netback/parameters/test_* 2>/dev/null; modinfo /root/nb.ko | grep -E '^(vermagic|srcversion)'"
for q in $C1 $C2 $A; do qvm-start $q || { say "start $q failed"; exit 1; }; done
AIP=$(qvm-prefs $A ip); C1IP=$(qvm-prefs $C1 ip); C2IP=$(qvm-prefs $C2 ip)
GW=$(rq $A 'ip route show default' | awk '{print $3; exit}')
say "net qube=$GW sender=$AIP receivers=$C1IP,$C2IP"
rq $N "nft add rule ip qubes custom-forward ip saddr $AIP ip daddr $C1IP accept; nft add rule ip qubes custom-forward ip saddr $AIP ip daddr $C2IP accept; nft list chain ip qubes custom-forward"
rq $A 'cat > /root/udp_burst.py' < $B/udp_burst.py
rq $A 'cat > /root/storm.sh' < $B/storm.sh
rq $A "systemd-run --unit=exp-u69-storm /bin/bash /root/storm.sh $C1IP $C2IP $GW $AIP $CYCLES $BURST"
LIMIT=$((CYCLES * 40 + 120)); START=$(date +%s); LASTP=""
while :; do
	sleep 10
	T=$(( $(date +%s) - START ))
	if qvm-check -q --running $N 2>/dev/null; then
		P=$(rq $N 'echo widened=$(cat /sys/module/xen_netback/parameters/test_widened 2>/dev/null) freed_before_wake=$(cat /sys/module/xen_netback/parameters/test_freed_before_wake 2>/dev/null)' 30)
	else
		P="net-qube-not-running"
	fi
	CY=$(rq $A 'journalctl -u exp-u69-storm -o cat --no-pager | grep -c unbound' 30)
	DET=$(tail -c +$((OFF + 1)) $CON | grep -ac 'exp-u69: queue')
	OOPS=$(tail -c +$((OFF + 1)) $CON | grep -acE 'Oops|BUG:|unable to handle|general protection|Kernel panic')
	S="cycles=$CY $P console_detections=$DET console_oops=$OOPS"
	[ "$S" != "$LASTP" ] && { say "t=${T}s $S"; LASTP="$S"; }
	rq $A 'journalctl -u exp-u69-storm -o cat --no-pager | grep -q STORM_DONE' 30 && { say "storm finished"; break; }
	[ "$P" = net-qube-not-running ] && { say "net qube stopped running"; sleep 5; break; }
	[ "$OOPS" -gt 0 ] && { say "oops in the net qube console; stopping"; sleep 10; break; }
	[ $T -ge $LIMIT ] && { say "time limit"; break; }
done
tail -c +$((OFF + 1)) $CON > $OUT/console-net.log
grep -aE 'exp-u69|Oops|BUG:|unable to handle|general protection|RIP:|Kernel panic|__wake_up|xenvif|taint' $OUT/console-net.log | head -40
qvm-check -q --running $N && rq $N 'dmesg' > $OUT/dmesg-net.txt 2>&1
rq $A 'journalctl -u exp-u69-storm -o cat --no-pager' > $OUT/storm-a.txt 2>&1
grep -c unbound $OUT/storm-a.txt; grep -E 'missing|STORM_DONE|sent' $OUT/storm-a.txt | sort | uniq -c | head
qvm-shutdown --wait --timeout 120 $A $C1 $C2 2>/dev/null || qvm-kill $A $C1 $C2 2>/dev/null
qvm-shutdown --wait --timeout 120 $N 2>/dev/null || qvm-kill $N 2>/dev/null
say "BM_ARM_DONE $ARM"
