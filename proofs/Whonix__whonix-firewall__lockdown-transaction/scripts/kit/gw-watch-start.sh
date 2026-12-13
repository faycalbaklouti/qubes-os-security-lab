#!/bin/bash
# usage: gw-watch-start.sh TRIAL  -- timestamped nft ruleset events, and a count of workstation probes arriving on the vif
T=$1
rm -f /run/u15/out/stop-$T
VIF=$(ls /sys/class/net | grep -m1 '^vif')
systemctl reset-failed u15mon u15vif 2>/dev/null
systemd-run --quiet --unit u15mon sh -c "stdbuf -oL nft monitor | python3 /run/u15/ts.py > /run/u15/out/mon-$T.log"
[ -n "$VIF" ] && systemd-run --quiet --unit u15vif python3 /run/u15/vifcount.py "$VIF" /run/u15/out/stop-$T /run/u15/out/vif-$T.json
sleep 1
echo "nft monitor: $(systemctl is-active u15mon); workstation-probe counter on ${VIF:-none}: $(systemctl is-active u15vif)"
