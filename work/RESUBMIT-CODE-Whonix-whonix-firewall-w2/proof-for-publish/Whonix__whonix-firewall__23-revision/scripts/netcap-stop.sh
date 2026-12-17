#!/bin/bash
UP=$(ip -o route get <public-ip> | sed -n 's/.* dev \([^ ]*\).*/\1/p')
# usage: netcap-stop.sh TRIAL
T=$1; F=/run/kit/$T-uplink.pcap
kill -INT $(cat /run/kit/cap.pid) 2>/dev/null; sleep 0.7
echo "sys-net uplink ($UP): probe packets seen: $(tcpdump -nn -r $F 2>/dev/null | wc -l)"
tcpdump -nn -tt -r $F 2>/dev/null | sed -n '1,3p'
