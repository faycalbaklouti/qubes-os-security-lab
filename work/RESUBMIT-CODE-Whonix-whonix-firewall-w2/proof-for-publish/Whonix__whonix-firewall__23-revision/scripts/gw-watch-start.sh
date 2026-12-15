#!/bin/bash
# usage: gw-watch-start.sh TRIAL  -- timestamped nft ruleset events, and a count of workstation probes arriving on the vif
T=$1
rm -f /run/kit/out/stop-$T
VIF=$(ls /sys/class/net | grep -m1 '^vif')
systemctl reset-failed kitmon kitvif 2>/dev/null
systemd-run --quiet --unit kitmon sh -c "stdbuf -oL nft monitor | python3 /run/kit/ts.py > /run/kit/out/mon-$T.log"
[ -n "$VIF" ] && systemd-run --quiet --unit kitvif python3 /run/kit/vifcount.py "$VIF" /run/kit/out/stop-$T /run/kit/out/vif-$T.json
sleep 1
echo "nft monitor: $(systemctl is-active kitmon); workstation-probe counter on ${VIF:-none}: $(systemctl is-active kitvif)"
