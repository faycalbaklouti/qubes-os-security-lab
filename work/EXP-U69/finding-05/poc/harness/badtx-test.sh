#!/bin/bash
set -u
ARM=$1; VAR=$2
OUT=/root/logs/$ARM
mkdir -p $OUT
[ -e /dev/fd ] || ln -s /proc/self/fd /dev/fd
exec > >(tee -a $OUT/run.log) 2>&1
say() { echo "[$(date -u +%T)] $*"; }
CON=/var/log/xen/console
G=e2e-exp-u69-c
say "arm=$ARM variant=$VAR"
uname -r
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E 'xen_version|xen_extra|nr_cpus'
cat /etc/exp-u69-xen-version
sha256sum /root/nb/$VAR.ko /root/bzImage-guest /root/guest-initrd.cpio.gz
rmmod xen_netback 2>/dev/null
insmod /root/nb/$VAR.ko || { say "insmod failed"; exit 1; }
echo "netback max_queues=$(cat /sys/module/xen_netback/parameters/max_queues)"
dmesg -c > $OUT/dmesg-before.txt
NG=e2e-exp-u69-n
printf 'name = "%s"\ntype = "pv"\nkernel = "/root/bzImage-guest"\nramdisk = "/root/guest-initrd.cpio.gz"\nextra = "console=hvc0 rdinit=/init loglevel=4 mode=recv u69ip=10.1.5.2/24 u69gw=10.1.5.1"\nmemory = 512\nvcpus = 2\nvif = [ "mac=00:16:3e:69:00:51,script=vif-u69" ]\non_crash = "preserve"\n' $NG > /root/cfg-$NG.cfg
xl create -q /root/cfg-$NG.cfg || { say "create of the normal guest failed"; exit 1; }
ND=$(xl domid $NG)
for i in $(seq 1 100); do [ -d /sys/class/net/vif$ND.0 ] && break; sleep 0.1; done
ip addr add 10.1.5.1/24 dev vif$ND.0
ip link set vif$ND.0 up
for i in $(seq 1 60); do grep -aq EXPU69_GUEST_UP $CON/guest-$NG.log 2>/dev/null && break; sleep 1; done
sleep 2
say "normal guest before the hostile one:"
ping -c 5 -W 2 10.1.5.2 | tail -2
printf 'name = "%s"\ntype = "pv"\nkernel = "/root/bzImage-guest"\nramdisk = "/root/guest-initrd.cpio.gz"\nextra = "console=hvc0 rdinit=/init loglevel=4 mode=badtx u69ip=10.1.4.2/24 u69gw=10.1.4.1"\nmemory = 512\nvcpus = 2\nvif = [ "mac=00:16:3e:69:00:41,script=vif-u69" ]\non_crash = "preserve"\n' $G > /root/cfg-$G.cfg
xl create -q /root/cfg-$G.cfg || { say "create failed"; exit 1; }
D=$(xl domid $G)
for i in $(seq 1 100); do [ -d /sys/class/net/vif$D.0 ] && break; sleep 0.1; done
ip addr add 10.1.4.1/24 dev vif$D.0
ip link set vif$D.0 up
python3 /root/udpflood.py 10.1.4.2 90 > $OUT/udpflood.txt 2>&1 &
FLOOD=$!
for i in $(seq 1 150); do grep -aq 'BADTX module inserted' $CON/guest-$G.log 2>/dev/null && break; sleep 2; done
grep -a -E 'EXPU69_GUEST_UP|BADTX|nf_badtx' $CON/guest-$G.log
echo "queues: frontend=$(xenstore-read /local/domain/$D/device/vif/0/multi-queue-num-queues 2>/dev/null) backend_max=$(xenstore-read /local/domain/0/backend/vif/$D/0/multi-queue-max-queues 2>/dev/null)"
sleep 3
snap() {
	for p in $(ps -eo pid=,comm= | awk -v d="vif$D.0-q" 'index($2, d) == 1 {print $1}'); do
		[ -r /proc/$p/stat ] && echo "$p $(awk '{print $2, $14+$15}' /proc/$p/stat)"
	done
}
snap | sort > $OUT/ticks0.txt
sleep 10
snap | sort > $OUT/ticks1.txt
echo "per-thread CPU in a 10 s window (100 ticks per second; 1000 ticks = one CPU fully busy):"
join $OUT/ticks0.txt $OUT/ticks1.txt | awk '{printf "  pid %s %s cpu_ticks=%d busy=%.0f%%\n", $1, $2, $5-$3, ($5-$3)/10}'
kill $FLOOD 2>/dev/null
wait $FLOOD 2>/dev/null
cat $OUT/udpflood.txt
say "normal guest after the hostile one:"
ping -c 5 -W 2 10.1.5.2 | tail -2
dmesg > $OUT/dmesg.txt
grep -aE "fatal error|Cross page|vif$D|BUG|WARNING|Oops" $OUT/dmesg.txt | head -20
cp $CON/guest-$G.log $OUT/console-c.log 2>/dev/null
timeout 60 xl destroy $G
timeout 60 xl destroy $NG
xl list
say "ARM_DONE $ARM"
