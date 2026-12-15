#!/bin/sh
set -u
SSH="ssh -n -o BatchMode=yes -o ConnectTimeout=20 -o ControlMaster=no -o ControlPath=none aws2"
ITEM=RESUBMIT-PROSE-core-qrexec-263
pending="$*"
n=0
while [ -n "$pending" ]; do
  left=""
  for r in $pending; do
    log=$($SSH "grep -q COUNCIL_EXIT /tmp/rpcq263/round-$r.log 2>/dev/null && cat /tmp/rpcq263/round-$r.log" 2>/dev/null)
    if [ -n "$log" ]; then
      echo "ROUND $r DONE $(date -u +%H:%M:%S)"
      echo "$log" | sed "s/^/ROUND $r: /"
    else
      left="$left $r"
    fi
  done
  pending=$(echo $left)
  [ -z "$pending" ] && break
  n=$((n + 1))
  if [ $((n % 50)) -eq 0 ]; then
    files=$($SSH "ls /srv/lanes/council/$ITEM/round-*/ 2>/dev/null | grep -c -E '^(openai|ai-gateway|anthropic)'" 2>/dev/null)
    echo "HEARTBEAT $(date -u +%H:%M:%S) rounds pending: $pending, critiques written: ${files:-?}"
  fi
  sleep 30
done
echo "WATCH END $(date -u +%H:%M:%S)"
