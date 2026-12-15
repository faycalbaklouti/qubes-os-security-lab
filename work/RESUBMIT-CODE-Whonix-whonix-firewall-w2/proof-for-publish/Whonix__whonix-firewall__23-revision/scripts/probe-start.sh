#!/bin/bash
# usage: probe-start.sh LABEL TRIAL  -- start the probe as uid 1000 (user), which the firewall does not allow out
systemctl reset-failed kitprobe 2>/dev/null
rm -f /run/kit/out/stop-$2 /run/kit/out/probe-$2.json
systemd-run --quiet --uid=1000 --unit kitprobe python3 /run/kit/probe.py $1 /run/kit/out/stop-$2 /run/kit/out/probe-$2.json
sleep 0.5; echo "probe $1 (uid 1000) in $(hostname): $(systemctl is-active kitprobe)"
