#!/bin/bash
# Writer gate. Writes "up|down <epoch> <writer model>" to ledger/fable.state and to each runner's /srv/lanes/.fable.state:
# the first model in WRITERS that answers a probe with the model fallback off. run_lane2.sh starts lanes queued on Fable
# on that model; lane_exit_watch.sh and lane_queue.py hold them while none answers (a state older than 30 min counts as
# unknown). While Fable 5.2 access is constrained, WRITERS leaves it out (user, 15 Dec: "replacing its use with either
# Opus 5.5 or Fable 5.1"); put anthropic/claude-fable-5-2 back in front when the user says it is back.
G=/home/user/sec/ledger/fable.state
SSHO="-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none"
WRITERS="anthropic/claude-fable-5-1 anthropic/claude-opus-5-5 ai-gateway-anthropic/claude-opus-5-5"
probe() {
  timeout 75 ssh -n $SSHO aws2 "cd /tmp && OMO_REFUSAL_FALLBACK=0 timeout 60 /root/.omo/binary-runtime/5.1.107/omo -p --no-session --no-tools --no-model-fallback --model $1 --thinking low 'Reply with the single word pong.' 2>/dev/null | tail -n 10" | grep -qi pong
}
{ read -r prev _ prevm < "$G"; } 2>/dev/null || true
# After a fall-back, the first writer must answer STICKY probes in a row (about 9 minutes) before lanes start on it again:
# Fable 5.1 on Bedrock flapped on 15 Dec, and each short up-window sent fresh lanes into its next outage.
STICKY=3
first=${WRITERS%% *}
ok=0
while true; do
  st=down
  m=${prevm:--}
  if probe "$first"; then ok=$((ok + 1)); else ok=0; fi
  if [ "$ok" -gt 0 ] && { [ "${prevm:-}" = "$first" ] || [ "$ok" -ge "$STICKY" ]; }; then
    st=up; m=$first
  else
    for w in ${WRITERS#* }; do
      if probe "$w"; then st=up; m=$w; break; fi
    done
    if [ "$st" = down ] && [ "$ok" -gt 0 ]; then st=up; m=$first; fi
  fi
  echo "$st $(date +%s) $m" > "$G.tmp" && mv "$G.tmp" "$G"
  for h in aws2 lanes4; do
    timeout 30 ssh -n $SSHO "$h" "echo '$st $(date +%s) $m' > /srv/lanes/.fable.state.tmp && mv /srv/lanes/.fable.state.tmp /srv/lanes/.fable.state" 2>/dev/null
  done
  if [ "$st" != "$prev" ]; then
    echo "FABLE-$(echo "$st" | tr a-z A-Z) $(date -u +%FT%TZ) writer=$m"
    prev=$st
  elif [ "$st" = up ] && [ "$m" != "${prevm:-}" ]; then
    echo "FABLE-MODEL $(date -u +%FT%TZ) writer=$m"
  fi
  prevm=$m
  # Every 3 minutes in both states: with 10 minutes while up, lanes were resumed into an outage that had already begun (15 Dec 07:2x).
  sleep 180
done
