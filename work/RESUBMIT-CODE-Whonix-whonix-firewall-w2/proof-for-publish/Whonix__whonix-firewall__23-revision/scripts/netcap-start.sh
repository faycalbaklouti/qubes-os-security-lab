#!/bin/bash
UP=$(ip -o route get <public-ip> | sed -n 's/.* dev \([^ ]*\).*/\1/p')
# sys-net: capture probe packets on the uplink NIC (after NAT). usage: netcap-start.sh TRIAL
T=$1; mkdir -p /run/kit
setsid nohup tcpdump -Z root -ni "$UP" -U -s 128 -w /run/kit/$T-uplink.pcap dst net 192.0.2.0/24 >/dev/null 2>&1 < /dev/null &
echo $! > /run/kit/cap.pid
sleep 1.5; echo "sys-net: tcpdump on $UP (uplink), filter 'dst net 192.0.2.0/24': $(kill -0 $(cat /run/kit/cap.pid) 2>/dev/null && echo running || echo FAILED)"
