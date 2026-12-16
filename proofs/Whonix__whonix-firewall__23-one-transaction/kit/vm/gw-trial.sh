#!/bin/bash
## Runs in test-gw as root. usage: gw-trial.sh TRIAL  -- one failing restart of whonix-firewall with the nft monitor and
## the gateway probe running, the results, then the recovery (typo fixed, normal restart, Tor check), in one qrexec call.
T=$1
bash /run/kit/gw-watch-start.sh "$T"
bash /run/kit/probe-start.sh GW "$T"
sleep 3
echo "##### [$(date -u +%FT%T.%3NZ)] the failing restart"
bash /run/kit/gw-fail-reload.sh
sleep 2
echo "##### [$(date -u +%FT%T.%3NZ)] stop the probe; what the gateway saw"
bash /run/kit/probe-stop.sh "$T"
bash /run/kit/gw-results.sh "$T"
echo "##### [$(date -u +%FT%T.%3NZ)] fix the typo, restart (normal reload), Tor"
bash /run/kit/gw-recover.sh
