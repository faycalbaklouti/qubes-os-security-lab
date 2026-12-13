#!/bin/bash
# sys-firewall: capture every packet from or to the gateway's address on all interfaces (the gateway's vif does not
# exist yet while the gateway is down). usage: bootcap-start.sh LABEL
L=$1; mkdir -p /run/u15
setsid nohup tcpdump -Z root -ni any -U -s 128 -w /run/u15/$L-boot.pcap 'host 10.137.0.10 or arp' >/dev/null 2>&1 < /dev/null &
echo $! > /run/u15/bootcap.pid
sleep 1.5; echo "$(hostname): tcpdump -i any 'host 10.137.0.10 or arp': $(test -d /proc/$(cat /run/u15/bootcap.pid) && echo running || echo FAILED)"
