#!/bin/bash
set -eu
if [ $# -lt 4 ]; then
  echo "usage: remote_resume.sh LANE MODEL THINKING NOTE_FILE [VERIFIER_MODEL VERIFIER_THINKING]" >&2
  echo "Restarts a remote lane that exited without STATUS as an RPC session; with a verifier model it also runs LANE-ver." >&2
  exit 2
fi
LANE=$1
MODEL=$2
THINK=$3
NOTE=$4
VMODEL=${5:-}
VTHINK=${6:-}
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
HOST=${LANE_HOST:-$(bash /home/user/sec/ledger/lane_host.sh "$LANE")}
case "$LANE" in *[!A-Za-z0-9._-]*|'') echo "bad lane name" >&2; exit 2 ;; esac
if ! idle=$(ssh "${SSHO[@]}" "$HOST" "bash /srv/lanes/lane_idle.sh $LANE" 2>&1); then
  echo "not resumed: ${idle:-lane dir missing}"
  exit 1
fi
# Move the lane's earlier STATUS aside: the driver ends a session that finds a done/blocked STATUS at its first idle
# check, and the exit watcher skips lanes that have one, so a stale STATUS would hide the resumed run.
ssh "${SSHO[@]}" aws "S=/srv/qubes-lab/runs/completion-20261212/$LANE/STATUS; [ ! -e \$S ] || mv \$S \$S.prev-\$(date -u +%Y%m%dT%H%M%SZ)" \
  || { echo "not resumed: could not move the old STATUS aside on aws"; exit 1; }
# The runner's own copy too: lanes that write STATUS in their runner dir have it synced to aws, which would bring the old
# done/blocked line back while the resumed run is still working (seen on REV-193-MARMAREK-A2, 16 Dec).
ssh "${SSHO[@]}" "$HOST" "S=/srv/lanes/$LANE/STATUS; [ ! -e \$S ] || mv \$S \$S.prev-\$(date -u +%Y%m%dT%H%M%SZ)" \
  || { echo "not resumed: could not move the old STATUS aside on $HOST"; exit 1; }
ssh "${SSHO[@]}" "$HOST" "d=/srv/lanes/$LANE; [ -e \$d/end.reason ] || grep -a '^## driver end: ' \$d/out.jsonl 2>/dev/null | tail -n 1 | sed 's/^## driver end: //' > \$d/end.reason; n=\$(ls -d \$d/attempt-* 2>/dev/null | wc -l) && a=\$d/attempt-\$((n+1)) && mkdir \$a && for f in out.jsonl err.log started.at exit.code ended.at end.reason chain.note; do [ -e \$d/\$f ] && mv \$d/\$f \$a/; done; cp \$d/prompt.md \$a/prompt.md"
{ cat "/home/user/sec/ledger/attempts/$LANE.prompt.md" 2>/dev/null || ssh "${SSHO[@]}" "$HOST" "cat /srv/lanes/$LANE/prompt.md"; printf '\n\nRESUME NOTE FROM THE ORCHESTRATOR\n'; cat "$NOTE"; } > "/tmp/resume-$LANE.md"
ssh "${SSHO[@]}" "$HOST" "cat > /srv/lanes/$LANE/prompt.md" < "/tmp/resume-$LANE.md"
rm -f "/tmp/resume-$LANE.md"
if [ -n "$VMODEL" ]; then
  ssh "${SSHO[@]}" "$HOST" "setsid nohup /srv/lanes/run_chain2.sh '$LANE' '$MODEL' '$THINK' '$VMODEL' '$VTHINK' > /srv/lanes/$LANE.chain.log 2>&1 < /dev/null &"
else
  ssh "${SSHO[@]}" "$HOST" "setsid nohup /srv/lanes/run_lane2.sh '$LANE' '$MODEL' '$THINK' > /dev/null 2>&1 < /dev/null &"
fi
echo "REMOTE-RESUMED $LANE ($HOST: $MODEL $THINK)${VMODEL:+ then $LANE-ver ($VMODEL $VTHINK)}"
