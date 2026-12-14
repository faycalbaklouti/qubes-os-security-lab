#!/bin/bash
STATE=/home/user/sec/ledger/lane_status.state
LIST=/home/user/sec/ledger/lane_status.watch
touch "$STATE"
while true; do
  WATCH=$(tr '\n' ' ' < "$LIST")
  cur=$(timeout 90 ssh -o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none aws \
    "R=/srv/qubes-lab/runs/completion-20261212; for L in $WATCH; do [ -f \$R/\$L/STATUS ] && echo \"\$L \$(head -n 1 \$R/\$L/STATUS | cut -c1-120)\"; done" 2>/dev/null)
  if [ -n "$cur" ]; then
    while IFS= read -r line; do
      lane=${line%% *}
      status=${line#* }
      case "${status,,}" in done*|blocked*) ;; *) continue ;; esac
      if ! grep -q "^$lane " "$STATE"; then
        echo "LANE-STATUS $line"
        echo "$line" >> "$STATE"
      fi
    done <<< "$cur"
  fi
  sleep 120
done
