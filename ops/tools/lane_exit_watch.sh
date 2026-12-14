#!/bin/bash
S=/home/user/sec/ledger/lane_exit.state
NOTE=/home/user/sec/ledger/briefs/GENERIC-RESUME.md
SSHO="-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none"
MAX_ATTEMPTS=4
HOSTS="aws2 lanes4"
touch "$S"
while true; do
  for host in $HOSTS; do
    cur=$(timeout 120 ssh $SSHO "$host" \
      'for f in /srv/lanes/*/exit.code; do [ -f "$f" ] || continue; d=${f%/exit.code}; echo "$(basename $d) $(cat $f) $(cat $d/started.at 2>/dev/null) $(ls -d $d/attempt-* 2>/dev/null | wc -l) $(cat $d/lane.conf 2>/dev/null)"; done' 2>/dev/null)
    [ -z "$cur" ] && continue
    lanes=$(echo "$cur" | awk '{print $1}' | tr '\n' ' ')
    done_list=$(timeout 120 ssh $SSHO aws \
      "R=/srv/qubes-lab/runs/completion-20261212; for L in $lanes; do head -n 1 \$R/\$L/STATUS 2>/dev/null | grep -i -q -E '^(done|blocked)' && echo \$L; done" 2>/dev/null)
    while read -r lane code started attempts model think vmodel vthink; do
      [ -z "$lane" ] && continue
      echo "$done_list" | grep -qx "$lane" && continue
      key="$lane $started"
      grep -qxF "$key" "$S" && continue
      echo "$key" >> "$S"
      if [ -n "$model" ] && [ "$attempts" -lt "$MAX_ATTEMPTS" ]; then
        if out=$(LANE_HOST="$host" bash /home/user/sec/ledger/remote_resume.sh "$lane" "$model" "$think" "$NOTE" $vmodel $vthink 2>&1); then
          echo "LANE-AUTO-RESUMED $lane ($host) attempt=$((attempts + 1)) previous_exit=$code"
        else
          echo "LANE-EXIT-NO-STATUS $lane ($host) exit=$code started=$started auto-resume failed: $(echo "$out" | tail -n 1 | cut -c1-160)"
        fi
      else
        echo "LANE-EXIT-NO-STATUS $lane ($host) exit=$code started=$started attempts=$attempts conf=${model:-none}"
      fi
    done <<< "$cur"
  done
  sleep 120
done
