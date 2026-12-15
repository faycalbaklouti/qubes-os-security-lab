#!/bin/bash
GW_IP=$(cat /run/kit/gw-ip)
# usage: bootcap-stop.sh LABEL
L=$1; F=/run/kit/$L-boot.pcap
pkill -INT -F /run/kit/bootcap.pid 2>/dev/null; sleep 0.7
echo "$(hostname): $F $(stat -c %s $F) bytes, $(tcpdump -nn -r $F 2>/dev/null | wc -l) frames in total"
echo "IP packets sent by the gateway (src ${GW_IP}): $(tcpdump -nn -r $F 'src host ${GW_IP} and ip' 2>/dev/null | wc -l)"
echo "IP packets sent to the gateway (dst ${GW_IP}): $(tcpdump -nn -r $F 'dst host ${GW_IP} and ip' 2>/dev/null | wc -l)"
echo "first packets from the gateway, if any:"
tcpdump -nn -q -r $F 'src host ${GW_IP} and ip' 2>/dev/null | head -6 | cut -c1-150
echo "ARP frames (not IP; an inet table never filters them): $(tcpdump -nn -r $F 'arp' 2>/dev/null | wc -l)"
tcpdump -nn -r $F 'arp and arp host ${GW_IP}' 2>/dev/null | head -3 | cut -c1-150
