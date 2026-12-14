#!/bin/bash
set -eu
if [ $# -lt 4 ]; then
  echo "usage: remote_lane.sh LANE MODEL THINKING PROMPT_FILE [INPUT_FILE ...]" >&2
  exit 2
fi
LANE=$1
MODEL=$2
THINK=$3
PROMPT=$4
shift 4
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
case "$LANE" in *[!A-Za-z0-9._-]*|'') echo "bad lane name" >&2; exit 2 ;; esac
if ! ssh "${SSHO[@]}" aws2 "test ! -e /srv/lanes/$LANE/started.at && mkdir -p /srv/lanes/$LANE && echo '$MODEL $THINK' > /srv/lanes/$LANE/lane.conf"; then
  echo "NOT-STARTED $LANE: already started (or aws2 unreachable); nothing changed"
  exit 1
fi
if [ "${WRITER_LANE:-0}" = 1 ]; then ssh "${SSHO[@]}" aws2 "touch /srv/lanes/$LANE/writer"; fi
scp -q "${SSHO[@]}" "$PROMPT" "aws2:/srv/lanes/$LANE/prompt.md"
for f in "$@"; do
  scp -q "${SSHO[@]}" "$f" "aws2:/srv/lanes/$LANE/$(basename "$f")"
done
ssh "${SSHO[@]}" aws2 "setsid nohup /srv/lanes/run_lane2.sh '$LANE' '$MODEL' '$THINK' > /dev/null 2>&1 < /dev/null &"
grep -qx "$LANE" /home/user/sec/ledger/lane_status.watch || echo "$LANE" >> /home/user/sec/ledger/lane_status.watch
echo "REMOTE-LANE-STARTED $LANE $MODEL $THINK"
