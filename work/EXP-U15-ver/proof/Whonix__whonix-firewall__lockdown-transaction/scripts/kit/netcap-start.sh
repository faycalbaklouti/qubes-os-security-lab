#!/bin/bash
# sys-net: capture probe packets on the uplink NIC (after NAT). usage: netcap-start.sh TRIAL
T=$1; mkdir -p /run/u15
setsid nohup tcpdump -Z root -ni eth0 -U -s 128 -w /run/u15/$T-uplink.pcap dst net 192.0.2.0/24 >/dev/null 2>&1 < /dev/null &
echo $! > /run/u15/cap.pid
sleep 1.5; echo "sys-net: tcpdump on eth0 (uplink), filter 'dst net 192.0.2.0/24': $(kill -0 $(cat /run/u15/cap.pid) 2>/dev/null && echo running || echo FAILED)"
