#!/bin/bash
# wait-mux-log.sh <lab> <dom0 file> <regex> [interval]: print the matching line once it shows up in a dom0 file (via the lab's mux)
LAB=$1 F=$2 RE=$3 IV=${4:-30}
while :; do
  out=$(timeout 60 ssh -F /srv/e2e/$LAB/vm/mux/ssh_config dom0 "grep -E '$RE' $F | tail -1" 2>/dev/null)
  [ -n "$out" ] && { echo "DOM0_LOG_MATCH $out"; exit 0; }
  sleep $IV
done
