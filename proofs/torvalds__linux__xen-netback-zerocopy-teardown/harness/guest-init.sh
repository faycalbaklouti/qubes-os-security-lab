#!/bin/busybox sh
/bin/busybox --install -s /bin
export PATH=/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null
MODE=idle; IP=; GW=; DST1=; DST2=; CYCLES=0; BURST=200; STARTDELAY=5
for kv in $(cat /proc/cmdline); do
	case "$kv" in
	mode=*) MODE=${kv#mode=} ;;
	u69ip=*) IP=${kv#u69ip=} ;;
	u69gw=*) GW=${kv#u69gw=} ;;
	dst1=*) DST1=${kv#dst1=} ;;
	dst2=*) DST2=${kv#dst2=} ;;
	cycles=*) CYCLES=${kv#cycles=} ;;
	burst=*) BURST=${kv#burst=} ;;
	startdelay=*) STARTDELAY=${kv#startdelay=} ;;
	esac
done
cfg_if() {
	i=0
	while [ ! -d /sys/class/net/eth0 ] && [ $i -lt 300 ]; do usleep 100000; i=$((i+1)); done
	ip link set eth0 up
	ip addr add $IP dev eth0 2>/dev/null
	ip route add default via $GW 2>/dev/null
}
echo "EXPU69_GUEST_UP mode=$MODE kernel=$(uname -r) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cfg_if
case "$MODE" in
storm)
	sleep $STARTDELAY
	w=0
	while [ $w -lt 120 ] && ! { ping -c1 -W1 $DST1 > /dev/null 2>&1 && ping -c1 -W1 $DST2 > /dev/null 2>&1; }; do w=$((w+1)); done
	echo "STORM peers reachable after $w tries"
	n=0
	while [ $n -lt $CYCLES ]; do
		n=$((n+1))
		/udpburst $DST1 $DST2 9999 $BURST 1400
		echo vif-0 > /sys/bus/xen/drivers/vif/unbind
		echo "STORM cycle $n unbound"
		usleep 300000
		echo vif-0 > /sys/bus/xen/drivers/vif/bind
		cfg_if
		[ -d /sys/class/net/eth0 ] || echo "STORM cycle $n eth0 missing after bind"
		usleep 1500000
	done
	echo STORM_DONE
	;;
badtx)
	ping -c 3 -W 2 $GW > /dev/null 2>&1
	echo "BADTX inserting module"
	insmod /nf_badtx.ko
	echo "BADTX module inserted rc=$?"
	;;
esac
while true; do sleep 3600; done
