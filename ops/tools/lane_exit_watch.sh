#!/bin/bash
S=/home/user/sec/ledger/lane_exit.state
touch "$S"
while true; do
  cur=$(timeout 120 ssh -o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none aws2 \
    'for f in /srv/lanes/*/exit.code; do d=${f%/exit.code}; echo "$(basename $d) $(cat $f) $(cat $d/started.at 2>/dev/null)"; done' 2>/dev/null)
  if [ -n "$cur" ]; then
    lanes=$(echo "$cur" | awk '{print $1}' | tr '\n' ' ')
    done_list=$(timeout 120 ssh -o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none aws \
      "R=/srv/qubes-lab/runs/completion-20261212; for L in $lanes; do head -n 1 \$R/\$L/STATUS 2>/dev/null | grep -q -E '^(done|blocked)' && echo \$L; done" 2>/dev/null)
    while read -r lane code started; do
      [ -z "$lane" ] && continue
      echo "$done_list" | grep -qx "$lane" && continue
      key="$lane $started"
      grep -qxF "$key" "$S" && continue
      echo "LANE-EXIT-NO-STATUS $lane exit=$code started=$started"
      echo "$key" >> "$S"
    done <<< "$cur"
  fi
  sleep 120
done
