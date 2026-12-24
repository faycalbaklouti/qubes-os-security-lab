#!/bin/bash
# Writer gate. Writes "up|down <epoch> <writer model>" to ledger/fable.state and to each runner's /srv/lanes/.fable.state:
# the first model in WRITERS available on the gateway (checked via zero-token /v1/models to conserve OpenRouter balance).
# run_lane2.sh starts Claude writer lanes on that model; lane_exit_watch.sh and lane_queue.py hold non-prose Claude lanes
# while none is available (a state older than 30 min counts as unknown).
G=/home/user/sec/ledger/fable.state
SSHO="-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none"
WRITERS="ai-gateway/openrouter/anthropic/claude-sonnet-5.6 ai-gateway/openrouter/anthropic/claude-sonnet-5.5"
probe() {
  local mid="${1#ai-gateway/}"
  timeout 30 ssh -n $SSHO aws2 "python3 -c 'import json,os,urllib.request; k=json.load(open(\"/root/.omo/agent/auth.json\"))[\"ai-gateway\"][\"key\"]; d=json.loads(urllib.request.urlopen(urllib.request.Request(\"http://localhost:4002/v1/models\",headers={\"Authorization\":\"Bearer \"+k}),timeout=10).read().decode()); print(\"pong\" if any(m.get(\"id\")==\"$mid\" for m in d.get(\"data\",[])) else \"\")' 2>/dev/null" | grep -qi pong
}
{ read -r prev _ prevm < "$G"; } 2>/dev/null || true
# After a fall-back, require consecutive probes before moving back from a working route.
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
