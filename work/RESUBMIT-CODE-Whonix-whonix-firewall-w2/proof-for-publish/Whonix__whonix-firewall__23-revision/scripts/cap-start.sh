#!/bin/bash
GW_IP=$(cat /run/kit/gw-ip)
# sys-firewall: capture everything on the vif that leads to test-gw (${GW_IP}). usage: cap-start.sh TRIAL
T=$1; mkdir -p /run/kit
VIF=$(ip -o route get ${GW_IP} | sed -n 's/.* dev \([^ ]*\).*/\1/p')
setsid nohup tcpdump -Z root -ni "$VIF" -U -s 128 -w /run/kit/$T.pcap >/dev/null 2>&1 < /dev/null &
echo $! > /run/kit/cap.pid
sleep 1.5; echo "$(hostname): tcpdump on $VIF (link to test-gw): $(kill -0 $(cat /run/kit/cap.pid) 2>/dev/null && echo running || echo FAILED)"
