#!/bin/bash
# usage: bootcap-stop.sh LABEL
L=$1; F=/run/u15/$L-boot.pcap
pkill -INT -F /run/u15/bootcap.pid 2>/dev/null; sleep 0.7
echo "$(hostname): $F $(stat -c %s $F) bytes, $(tcpdump -nn -r $F 2>/dev/null | wc -l) frames in total"
echo "IP packets sent by the gateway (src 10.137.0.10): $(tcpdump -nn -r $F 'src host 10.137.0.10 and ip' 2>/dev/null | wc -l)"
echo "IP packets sent to the gateway (dst 10.137.0.10): $(tcpdump -nn -r $F 'dst host 10.137.0.10 and ip' 2>/dev/null | wc -l)"
echo "first packets from the gateway, if any:"
tcpdump -nn -q -r $F 'src host 10.137.0.10 and ip' 2>/dev/null | head -6 | cut -c1-150
echo "ARP frames (not IP; an inet table never filters them): $(tcpdump -nn -r $F 'arp' 2>/dev/null | wc -l)"
tcpdump -nn -r $F 'arp and arp host 10.137.0.10' 2>/dev/null | head -3 | cut -c1-150
