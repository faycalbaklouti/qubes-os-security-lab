#!/bin/bash
GW_IP=$(cat /run/kit/gw-ip)
# sys-firewall: capture every packet from or to the gateway's address on all interfaces (the gateway's vif does not
# exist yet while the gateway is down). usage: bootcap-start.sh LABEL
L=$1; mkdir -p /run/kit
setsid nohup tcpdump -Z root -ni any -U -s 128 -w /run/kit/$L-boot.pcap 'host ${GW_IP} or arp' >/dev/null 2>&1 < /dev/null &
echo $! > /run/kit/bootcap.pid
sleep 1.5; echo "$(hostname): tcpdump -i any 'host ${GW_IP} or arp': $(test -d /proc/$(cat /run/kit/bootcap.pid) && echo running || echo FAILED)"
