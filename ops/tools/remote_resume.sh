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
case "$LANE" in *[!A-Za-z0-9._-]*|'') echo "bad lane name" >&2; exit 2 ;; esac
if ! idle=$(ssh "${SSHO[@]}" aws2 "bash /srv/lanes/lane_idle.sh $LANE" 2>&1); then
  echo "not resumed: ${idle:-lane dir missing}"
  exit 1
fi
ssh "${SSHO[@]}" aws2 "d=/srv/lanes/$LANE; test -f \$d/exit.code && n=\$(ls -d \$d/attempt-* 2>/dev/null | wc -l) && a=\$d/attempt-\$((n+1)) && mkdir \$a && mv \$d/out.jsonl \$d/err.log \$d/started.at \$d/exit.code \$a/ && { mv \$d/ended.at \$d/chain.note \$a/ 2>/dev/null || true; } && cp \$d/prompt.md \$a/prompt.md"
{ cat "/home/user/sec/ledger/attempts/$LANE.prompt.md" 2>/dev/null || ssh "${SSHO[@]}" aws2 "cat /srv/lanes/$LANE/prompt.md"; printf '\n\nRESUME NOTE FROM THE ORCHESTRATOR\n'; cat "$NOTE"; } > "/tmp/resume-$LANE.md"
ssh "${SSHO[@]}" aws2 "cat > /srv/lanes/$LANE/prompt.md" < "/tmp/resume-$LANE.md"
rm -f "/tmp/resume-$LANE.md"
if [ -n "$VMODEL" ]; then
  ssh "${SSHO[@]}" aws2 "setsid nohup /srv/lanes/run_chain2.sh '$LANE' '$MODEL' '$THINK' '$VMODEL' '$VTHINK' > /srv/lanes/$LANE.chain.log 2>&1 < /dev/null &"
else
  ssh "${SSHO[@]}" aws2 "setsid nohup /srv/lanes/run_lane2.sh '$LANE' '$MODEL' '$THINK' > /dev/null 2>&1 < /dev/null &"
fi
echo "REMOTE-RESUMED $LANE ($MODEL $THINK)${VMODEL:+ then $LANE-ver ($VMODEL $VTHINK)}"
