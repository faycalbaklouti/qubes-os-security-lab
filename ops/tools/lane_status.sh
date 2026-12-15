#!/bin/bash
# Keyed by lane and STATUS mtime, so a resumed lane is reported again when it finishes. lane_status.state holds the
# older lane-only keys: the first pass records what it already reported with the same text, without an event.
OLD=/home/user/sec/ledger/lane_status.state
STATE=/home/user/sec/ledger/lane_status.state2
LIST=/home/user/sec/ledger/lane_status.watch
touch "$OLD"
first=1
[ -s "$STATE" ] && first=0
touch "$STATE"
while true; do
  WATCH=$(tr '\n' ' ' < "$LIST")
  cur=$(timeout 90 ssh -o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none aws \
    "R=/srv/qubes-lab/runs/completion-20261212; for L in $WATCH; do [ -f \$R/\$L/STATUS ] && echo \"\$L \$(stat -c %Y \$R/\$L/STATUS) \$(head -n 1 \$R/\$L/STATUS | cut -c1-120)\"; done" 2>/dev/null)
  if [ -n "$cur" ]; then
    while IFS= read -r line; do
      lane=${line%% *}
      rest=${line#* }
      mtime=${rest%% *}
      status=${rest#* }
      case "${status,,}" in done*|blocked*) ;; *) continue ;; esac
      grep -qxF "$lane $mtime" "$STATE" && continue
      echo "$lane $mtime" >> "$STATE"
      [ $first = 1 ] && grep -qxF "$lane $status" "$OLD" && continue
      echo "LANE-STATUS $lane $status"
    done <<< "$cur"
    first=0
  fi
  sleep 120
done
