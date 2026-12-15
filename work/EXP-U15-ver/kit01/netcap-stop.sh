#!/bin/bash
# usage: netcap-stop.sh TRIAL
T=$1; F=/run/u15/$T-uplink.pcap
kill -INT $(cat /run/u15/cap.pid) 2>/dev/null; sleep 0.7
echo "sys-net uplink (eth0): probe packets seen: $(tcpdump -nn -r $F 2>/dev/null | wc -l)"
tcpdump -nn -tt -r $F 2>/dev/null | sed -n '1,3p'
