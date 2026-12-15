#!/bin/bash
LANE=${1:-}
MAP=/home/user/sec/ledger/lane_hosts.map
[ -f "$MAP" ] && h=$(awk -v l="$LANE" '$1==l{h=$2} END{print h}' "$MAP")
echo "${h:-aws2}"
