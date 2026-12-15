#!/bin/bash
S=/home/user/sec/ledger/lane_exit.state
# Resumes that failed (host full, unreachable): retried every pass, reported once.
F=/home/user/sec/ledger/lane_exit.failed
NOTE=/home/user/sec/ledger/briefs/GENERIC-RESUME.md
SSHO="-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none"
# Infrastructure outages (provider 503s, a full disk, the bridge) cost attempts too, so the budget is generous.
MAX_ATTEMPTS=8
# ledger/fable_gate.sh writes this; a Fable lane is not resumed while Fable is down (a state older than 30 min counts as unknown).
GATE=/home/user/sec/ledger/fable.state
fable_down() { local st ts; { read -r st ts < "$GATE"; } 2>/dev/null || return 1; [ "$st" = down ] && [ $(( $(date +%s) - ${ts:-0} )) -lt 1800 ]; }
HOSTS="aws2 lanes4"
# Fable lanes resumed per 2-minute pass: after an outage dozens wait at once, and a provider just back answers a stampede with errors that spend the lanes' attempts.
FABLE_RESUME_CAP=${FABLE_RESUME_CAP:-8}
touch "$S" "$F"
while true; do
  fable_resumed=0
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
      # Verifiers write nothing that is submitted, and Opus is the same family as Fable, so they move to Opus instead of waiting.
      case "$model" in *fable*) if fable_down; then case "$lane" in *-ver|*-XFAM) model=anthropic/claude-opus-5-5 think=max ;; *) continue ;; esac; fi ;; esac
      case "$model" in *fable*) [ "$fable_resumed" -ge "$FABLE_RESUME_CAP" ] && continue ;; esac
      if [ -n "$model" ] && [ "$attempts" -lt "$MAX_ATTEMPTS" ]; then
        # stdin from /dev/null: the ssh calls in remote_resume.sh would otherwise read the rest of "$cur" and end this loop after one lane
        if out=$(LANE_HOST="$host" bash /home/user/sec/ledger/remote_resume.sh "$lane" "$model" "$think" "$NOTE" $vmodel $vthink 2>&1 < /dev/null); then
          echo "$key" >> "$S"
          case "$model" in *fable*) fable_resumed=$((fable_resumed + 1)) ;; esac
          echo "LANE-AUTO-RESUMED $lane ($host) attempt=$((attempts + 1)) previous_exit=$code"
        elif ! grep -qxF "$key" "$F"; then
          echo "$key" >> "$F"
          echo "LANE-EXIT-NO-STATUS $lane ($host) exit=$code started=$started auto-resume failed (retrying every pass): $(echo "$out" | tail -n 1 | cut -c1-160)"
        fi
      else
        echo "$key" >> "$S"
        echo "LANE-EXIT-NO-STATUS $lane ($host) exit=$code started=$started attempts=$attempts conf=${model:-none}"
      fi
    done <<< "$cur"
  done
  sleep 120
done
