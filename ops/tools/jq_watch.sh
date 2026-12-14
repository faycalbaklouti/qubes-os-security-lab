#!/bin/bash
S=/home/user/sec/ledger/jq_ready.state
touch "$S"
while true; do
  cur=$(timeout 120 ssh -o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none aws python3 - < /home/user/sec/ledger/jq_ready.py 2>/dev/null | sed '/^$/d' | sort -u)
  if [ -n "$cur" ]; then
    new=$(comm -13 <(sort -u "$S") <(printf '%s\n' "$cur"))
    if [ -n "$new" ]; then
      echo "JQ-READY $(printf '%s ' $new)"
      printf '%s\n' $new >> "$S"
    fi
  fi
  sleep 300
done
