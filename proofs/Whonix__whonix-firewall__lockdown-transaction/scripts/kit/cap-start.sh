#!/bin/bash
# sys-firewall: capture everything on the vif that leads to sys-whonix (10.137.0.10). usage: cap-start.sh TRIAL
T=$1; mkdir -p /run/u15
VIF=$(ip -o route get 10.137.0.10 | sed -n 's/.* dev \([^ ]*\).*/\1/p')
setsid nohup tcpdump -Z root -ni "$VIF" -U -s 128 -w /run/u15/$T.pcap >/dev/null 2>&1 < /dev/null &
echo $! > /run/u15/cap.pid
sleep 1.5; echo "$(hostname): tcpdump on $VIF (link to sys-whonix): $(kill -0 $(cat /run/u15/cap.pid) 2>/dev/null && echo running || echo FAILED)"
