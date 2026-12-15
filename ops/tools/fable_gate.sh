#!/bin/bash
# Writes "up|down <epoch>" to ledger/fable.state from a Fable probe with the model fallback off. lane_exit_watch.sh
# and lane_queue.py hold Fable lanes while it says down, and ignore a state older than 30 minutes.
G=/home/user/sec/ledger/fable.state
SSHO="-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none"
PROBE="cd /tmp && timeout 120 /root/.omo/binary-runtime/5.1.107/omo -p --no-model-fallback --model anthropic/claude-fable-5-2 --thinking low 'Reply with the single word pong.' 2>/dev/null | tail -n 3"
prev=$(cut -d' ' -f1 "$G" 2>/dev/null)
while true; do
  out=$(timeout 150 ssh -n $SSHO aws2 "$PROBE")
  if echo "$out" | grep -qi pong; then st=up; else st=down; fi
  echo "$st $(date +%s)" > "$G.tmp" && mv "$G.tmp" "$G"
  for h in aws2 lanes4; do
    timeout 30 ssh -n $SSHO "$h" "echo '$st $(date +%s)' > /srv/lanes/.fable.state.tmp && mv /srv/lanes/.fable.state.tmp /srv/lanes/.fable.state" 2>/dev/null
  done
  if [ "$st" != "$prev" ]; then
    echo "FABLE-$(echo "$st" | tr a-z A-Z) $(date -u +%FT%TZ)"
    prev=$st
  fi
  # Every 3 minutes in both states: with 10 minutes while up, lanes were resumed into an outage that had already begun (15 Dec 07:2x).
  sleep 180
done
