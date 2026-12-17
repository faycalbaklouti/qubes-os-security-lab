#!/bin/bash
D1=$1; D2=$2; GW=$3; MYIP=$4; CYCLES=$5; BURST=$6
cfg() {
	for i in $(seq 1 300); do [ -d /sys/class/net/eth0 ] && break; sleep 0.1; done
	ip link set eth0 up 2>/dev/null
	ip addr add $MYIP/32 dev eth0 2>/dev/null
	ip route add $GW dev eth0 2>/dev/null
	ip route add default via $GW dev eth0 onlink 2>/dev/null
}
for n in $(seq 1 $CYCLES); do
	python3 /root/udp_burst.py $D1 $D2 9999 $BURST 1400
	echo vif-0 > /sys/bus/xen/drivers/vif/unbind
	echo "cycle $n unbound"
	sleep 0.3
	echo vif-0 > /sys/bus/xen/drivers/vif/bind
	cfg
	[ -d /sys/class/net/eth0 ] || echo "cycle $n eth0 missing"
	sleep 1.5
done
echo STORM_DONE
