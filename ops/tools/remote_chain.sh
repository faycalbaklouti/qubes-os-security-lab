#!/bin/bash
set -eu
if [ $# -lt 6 ]; then
  echo "usage: remote_chain.sh LANE MODEL THINKING VERIFIER_MODEL VERIFIER_THINKING PROMPT_FILE [INPUT_FILE ...]" >&2
  exit 2
fi
LANE=$1
MODEL=$2
THINK=$3
VMODEL=$4
VTHINK=$5
PROMPT=$6
shift 6
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
case "$LANE" in *[!A-Za-z0-9._-]*|'') echo "bad lane name" >&2; exit 2 ;; esac
if ! ssh "${SSHO[@]}" aws2 "test ! -e /srv/lanes/$LANE/started.at && test ! -e /srv/lanes/$LANE-ver/started.at && mkdir -p /srv/lanes/$LANE /srv/lanes/$LANE-ver && echo '$MODEL $THINK $VMODEL $VTHINK' > /srv/lanes/$LANE/lane.conf && echo '$VMODEL $VTHINK' > /srv/lanes/$LANE-ver/lane.conf"; then
  echo "NOT-STARTED $LANE: it or $LANE-ver already started (or aws2 unreachable); nothing changed"
  exit 1
fi
cat /home/user/sec/ledger/briefs/REMOTE-LANE-HEADER.md "$PROMPT" | ssh "${SSHO[@]}" aws2 "cat > /srv/lanes/$LANE/prompt.md"
for f in "$@"; do
  scp -q "${SSHO[@]}" "$f" "aws2:/srv/lanes/$LANE/$(basename "$f")"
done
ssh "${SSHO[@]}" aws2 "setsid nohup /srv/lanes/run_chain2.sh '$LANE' '$MODEL' '$THINK' '$VMODEL' '$VTHINK' > /srv/lanes/$LANE.chain.log 2>&1 < /dev/null &"
for l in "$LANE" "$LANE-ver"; do
  grep -qx "$l" /home/user/sec/ledger/lane_status.watch || echo "$l" >> /home/user/sec/ledger/lane_status.watch
done
echo "REMOTE-CHAIN-STARTED $LANE ($MODEL $THINK) then $LANE-ver ($VMODEL $VTHINK)"
