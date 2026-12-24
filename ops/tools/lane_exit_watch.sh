#!/bin/bash
S=/home/user/sec/ledger/lane_exit.state
# Resumes that failed (host full, unreachable): retried every pass, reported once.
F=/home/user/sec/ledger/lane_exit.failed
NOTE=/home/user/sec/ledger/briefs/GENERIC-RESUME.md
SSHO="-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none"
# Counted attempts: earlier runs that ended for a reason of the lane's own. Runs that ended in a provider error
# streak, a stalled or wedged session (end.reason, which remote_resume.sh takes from the run's `## driver end` line
# when it archives the run) or an operator stop (exit 143) don't count,
# because a flapping provider otherwise used up the budget of dozens of lanes (Fable, 15 Dec); MAX_RUNS caps all runs.
MAX_ATTEMPTS=8
MAX_RUNS=20
# Hold Claude launches while both routes are down. Older reports count as unknown.
GATE=/home/user/sec/ledger/fable.state
fable_down() {
  local st ts age
  { read -r st ts _ < "$GATE"; } 2>/dev/null || return 1
  [[ $st == down && $ts =~ ^[0-9]+$ ]] || return 1
  age=$(( $(date +%s) - 10#$ts ))
  (( age >= 0 && age < 1800 ))
}
HOSTS="aws2 lanes4"
# Fable lanes resumed per 2-minute pass: after an outage dozens wait at once, and a provider just back answers a stampede with errors.
FABLE_RESUME_CAP=${FABLE_RESUME_CAP:-8}
# Lanes are resumed in the order of the first glob they match in this file (owed replies, corrections, security
# writers, verifiers), across both runners, so a provider's short up-windows go to them; other lanes come last.
PRIO=/home/user/sec/ledger/resume-priority.globs
rank() { local g i=0; while read -r g; do case "$g" in ''|'#'*) continue ;; esac; [[ "$1" == $g ]] && { echo $i; return; }; i=$((i + 1)); done < "$PRIO"; echo 999; }
touch "$S" "$F"
while true; do
  fable_resumed=0
  all=""
  for host in $HOSTS; do
    cur=$(timeout 120 ssh $SSHO "$host" \
      'for f in /srv/lanes/*/exit.code; do [ -f "$f" ] || continue; d=${f%/exit.code}; n=0; t=0; for a in $d/attempt-*; do [ -d "$a" ] || continue; t=$((t+1)); [ "$(cat $a/exit.code 2>/dev/null)" = 143 ] && continue; grep -qE "in a row ended in an error|busy with no session events|after a nudge" $a/end.reason 2>/dev/null && continue; n=$((n+1)); done
       writer=0; [ ! -e "$d/writer" ] && [ ! -e "$d/prose-writer" ] || writer=1
       echo "$(basename $d) $(cat $f) $(cat $d/started.at 2>/dev/null) $n $t $writer $(cat $d/lane.conf 2>/dev/null)"; done' 2>/dev/null)
    [ -n "$cur" ] && all+=$(echo "$cur" | sed "s/^/$host /")$'\n'
  done
  lanes=$(echo "$all" | awk 'NF {print $2}' | tr '\n' ' ')
  done_list=$(timeout 120 ssh $SSHO aws \
    "R=/srv/qubes-lab/runs/completion-20261212; for L in $lanes; do head -n 1 \$R/\$L/STATUS 2>/dev/null | grep -i -q -E '^(done|blocked)' && echo \$L; done; echo __STATUS_READ_OK__" 2>/dev/null)
  # Without the lab host's answer every finished lane would look STATUS-less and be resumed (16 Dec, aws outage): skip the pass.
  if ! grep -qx '__STATUS_READ_OK__' <<< "$done_list"; then
    sleep 120
    continue
  fi
  ranked=$(while read -r host lane rest; do [ -n "$lane" ] && echo "$(rank "$lane") $host $lane $rest"; done <<< "$all" | sort -n -s -k1,1)
  while read -r _ host lane code started attempts runs writer model think vmodel vthink; do
    [ -z "$lane" ] && continue
    echo "$done_list" | grep -qx "$lane" && continue
    key="$lane $started"
    grep -qxF "$key" "$S" && continue
    if [ "$writer" = 1 ]; then
      if fable_down; then
        continue
      fi
      case "$model" in
        ai-gateway-anthropic/claude-sonnet-5-6|ai-gateway-anthropic/claude-sonnet-5-5|anthropic/claude-sonnet-5-6|anthropic/claude-sonnet-5-5) ;;
        anthropic/claude-fable-5-2|ai-gateway-anthropic/claude-fable-5-2|anthropic/claude-opus-5-5|ai-gateway-anthropic/claude-opus-5-5|ai-gateway/openrouter/anthropic/claude-sonnet-5.6|openrouter/anthropic/claude-sonnet-5.6)
          model=ai-gateway-anthropic/claude-sonnet-5-6; think=high ;;
        ai-gateway/openrouter/anthropic/claude-sonnet-5.5|openrouter/anthropic/claude-sonnet-5.5)
          model=ai-gateway-anthropic/claude-sonnet-5-5; think=high ;;
        *)
          echo "$key" >> "$S"
          echo "LANE-EXIT-NO-STATUS $lane ($host) exit=$code started=$started rejected-writer-model=${model:-none}"
          continue ;;
      esac
    else
      case "$model" in
        openai/gpt-6.3-astra|ai-gateway/gemini/gemini-4-neon|ai-gateway/gemini/gemini-4-carbon) ;;
        ai-gateway-google/gemini-4-neon|google/gemini-4-neon) model=ai-gateway/gemini/gemini-4-neon; think=xhigh ;;
        ai-gateway-google/gemini-4-carbon|google/gemini-4-carbon) model=ai-gateway/gemini/gemini-4-carbon; think=high ;;
        ai-gateway-responses/openai/gpt-6.3-astra|ai-gateway/openai/gpt-6.3-astra|gpt-6.3-astra) model=openai/gpt-6.3-astra ;;
        anthropic/claude-fable-5-2|ai-gateway-anthropic/claude-fable-5-2|anthropic/claude-opus-5-5|ai-gateway-anthropic/claude-opus-5-5|anthropic/claude-sonnet-5-6|ai-gateway-anthropic/claude-sonnet-5-6|anthropic/claude-sonnet-5-5|ai-gateway-anthropic/claude-sonnet-5-5|ai-gateway/openrouter/anthropic/claude-sonnet-5.6|openrouter/anthropic/claude-sonnet-5.6|ai-gateway/openrouter/anthropic/claude-sonnet-5.5|openrouter/anthropic/claude-sonnet-5.5|openai/gpt-6.2-sol|ai-gateway-responses/openai/gpt-6.2-sol)
          model=openai/gpt-6.3-astra; think=high ;;
        *)
          echo "$key" >> "$S"
          echo "LANE-EXIT-NO-STATUS $lane ($host) exit=$code started=$started rejected-nonwriter-model=${model:-none}"
          continue ;;
      esac
    fi
    case "$model" in *fable*) [ "$fable_resumed" -ge "$FABLE_RESUME_CAP" ] && continue ;; esac
    if [ -n "$model" ] && [ "$attempts" -lt "$MAX_ATTEMPTS" ] && [ "$runs" -lt "$MAX_RUNS" ]; then
      # stdin from /dev/null: the ssh calls in remote_resume.sh would otherwise read the rest of "$ranked" and end this loop after one lane
      if out=$(LANE_HOST="$host" bash /home/user/sec/ledger/remote_resume.sh "$lane" "$model" "$think" "$NOTE" $vmodel $vthink 2>&1 < /dev/null); then
        echo "$key" >> "$S"
        case "$model" in *fable*) fable_resumed=$((fable_resumed + 1)) ;; esac
        echo "LANE-AUTO-RESUMED $lane ($host) run=$((runs + 1)) counted=$attempts/$MAX_ATTEMPTS previous_exit=$code"
      elif ! grep -qxF "$key" "$F"; then
        echo "$key" >> "$F"
        echo "LANE-EXIT-NO-STATUS $lane ($host) exit=$code started=$started auto-resume failed (retrying every pass): $(echo "$out" | tail -n 1 | cut -c1-160)"
      fi
    else
      echo "$key" >> "$S"
      echo "LANE-EXIT-NO-STATUS $lane ($host) exit=$code started=$started counted=$attempts/$MAX_ATTEMPTS runs=$runs/$MAX_RUNS conf=${model:-none}"
    fi
  done <<< "$ranked"
  sleep 120
done
