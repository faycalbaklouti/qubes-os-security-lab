#!/bin/bash
set -u
ARM=$1; VAR=$2; WIDEN=$3; CYCLES=$4; BURST=${5:-200}
OUT=/root/logs/$ARM
mkdir -p $OUT
[ -e /dev/fd ] || ln -s /proc/self/fd /dev/fd
exec > >(tee -a $OUT/run.log) 2>&1
say() { echo "[$(date -u +%T)] $*"; }
CON=/var/log/xen/console
say "arm=$ARM variant=$VAR test_widen_ms=$WIDEN cycles=$CYCLES burst=$BURST"
uname -r
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E 'xen_version|xen_extra|nr_cpus|xen_commandline'
cat /etc/exp-u69-xen-version
cat /sys/kernel/debug/sched/preempt 2>/dev/null
sha256sum /root/nb/$VAR.ko /root/bzImage-guest /root/guest-initrd.cpio.gz
rmmod xen_netback 2>/dev/null
if [ "$VAR" = stock ]; then insmod /root/nb/stock.ko; else insmod /root/nb/$VAR.ko test_widen_ms=$WIDEN; fi || { say "insmod failed"; exit 1; }
grep -H . /sys/module/xen_netback/parameters/* 2>/dev/null
sysctl -qw net.ipv4.ip_forward=1
dmesg -c > $OUT/dmesg-before.txt
mkcfg() {
	printf 'name = "%s"\ntype = "pv"\nkernel = "/root/bzImage-guest"\nramdisk = "/root/guest-initrd.cpio.gz"\nextra = "console=hvc0 rdinit=/init loglevel=4 %s"\nmemory = 512\nvcpus = 2\nvif = [ "mac=%s,script=vif-u69" ]\non_crash = "preserve"\n' "$1" "$3" "$2" > /root/cfg-$1.cfg
}
mkcfg e2e-exp-u69-b1 00:16:3e:69:00:21 "mode=recv u69ip=10.1.2.2/24 u69gw=10.1.2.1"
mkcfg e2e-exp-u69-b2 00:16:3e:69:00:31 "mode=recv u69ip=10.1.3.2/24 u69gw=10.1.3.1"
mkcfg e2e-exp-u69-a 00:16:3e:69:00:11 "mode=storm u69ip=10.1.1.2/24 u69gw=10.1.1.1 dst1=10.1.2.2 dst2=10.1.3.2 cycles=$CYCLES burst=$BURST startdelay=8"
for g in b1 b2 a; do xl create -q /root/cfg-e2e-exp-u69-$g.cfg || { say "create $g failed"; exit 1; }; done
setip() {
	local d i
	d=$(xl domid $1)
	for i in $(seq 1 100); do [ -d /sys/class/net/vif$d.0 ] && break; sleep 0.1; done
	ip addr add $2 dev vif$d.0
	ip link set vif$d.0 up
	echo "$1 domid=$d vif$d.0 $2"
}
setip e2e-exp-u69-b1 10.1.2.1/24
setip e2e-exp-u69-b2 10.1.3.1/24
setip e2e-exp-u69-a 10.1.1.1/24
LIMIT=$((CYCLES * 30 + 90))
START=$(date +%s)
LAST=-1
while :; do
	sleep 5
	T=$(( $(date +%s) - START ))
	C=$(grep -ac 'STORM cycle' $CON/guest-e2e-exp-u69-a.log 2>/dev/null)
	D=$(dmesg | grep -ac 'exp-u69: queue')
	O=$(dmesg | grep -acE 'Oops|BUG:|general protection|unable to handle|WARNING:')
	W=$(cat /sys/module/xen_netback/parameters/test_widened 2>/dev/null || echo n/a)
	F=$(cat /sys/module/xen_netback/parameters/test_freed_before_wake 2>/dev/null || echo n/a)
	if [ "$C" != "$LAST" ] || [ $((T % 60)) -lt 5 ]; then
		say "t=${T}s cycles=$C widened=$W freed_before_wake=$F detector_lines=$D oops_lines=$O"
		LAST=$C
	fi
	grep -aq STORM_DONE $CON/guest-e2e-exp-u69-a.log 2>/dev/null && { say "storm finished"; break; }
	[ "$O" -gt 0 ] && { say "kernel oops or warning seen; waiting 15 s and stopping"; sleep 15; break; }
	[ $T -ge $LIMIT ] && { say "time limit reached"; break; }
done
say "final: cycles=$(grep -ac 'STORM cycle' $CON/guest-e2e-exp-u69-a.log) widened=$(cat /sys/module/xen_netback/parameters/test_widened 2>/dev/null || echo n/a) freed_before_wake=$(cat /sys/module/xen_netback/parameters/test_freed_before_wake 2>/dev/null || echo n/a)"
dmesg > $OUT/dmesg.txt
grep -aE 'exp-u69|Oops|BUG:|general protection|unable to handle|WARNING:|RIP:|Call Trace|xenvif|__wake_up|dealloc' $OUT/dmesg.txt | head -60
for g in a b1 b2; do cp $CON/guest-e2e-exp-u69-$g.log $OUT/console-$g.log 2>/dev/null; done
grep -a 'udpburst' $OUT/console-a.log | tail -3
xl list
for g in a b1 b2; do timeout 30 xl destroy e2e-exp-u69-$g 2>/dev/null; done
xl list
say "ARM_DONE $ARM"
