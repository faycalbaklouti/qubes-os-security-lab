#!/bin/bash
# usage: probe-start.sh LABEL TRIAL  -- start the probe as uid 1000 (user), which the firewall does not allow out
systemctl reset-failed u15probe 2>/dev/null
rm -f /run/u15/out/stop-$2 /run/u15/out/probe-$2.json
systemd-run --quiet --uid=1000 --unit u15probe python3 /run/u15/probe.py $1 /run/u15/out/stop-$2 /run/u15/out/probe-$2.json
sleep 0.5; echo "probe $1 (uid 1000) in $(hostname): $(systemctl is-active u15probe)"
