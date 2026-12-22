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
HOST=${LANE_HOST:-aws2}
case "$LANE" in *[!A-Za-z0-9._-]*|'') echo "bad lane name" >&2; exit 2 ;; esac
for f in "$@"; do
  case "${f##*/}" in prose-writer) echo "reserved lane marker: prose-writer" >&2; exit 2 ;; esac
done
# A lane exists once across both runners: a second copy on the other runner wrote into the same lab-host lane dir (15 Dec).
# When the other runner can't be reached (ssh exit 255), our own launch record decides: lanes4 went away on 15 Dec
# and blocked every new aws2 lane. LANE_RUNNERS lists the runners that exist (lanes4 is gone: 15 s timeout per start).
for h in ${LANE_RUNNERS:-aws2}; do
  [ "$h" = "$HOST" ] && continue
  rc=0
  ssh -n "${SSHO[@]}" "$h" "test ! -e /srv/lanes/$LANE/prompt.md && test ! -e /srv/lanes/$LANE/started.at" || rc=$?
  if [ "$rc" = 255 ] && ! grep -qx "$LANE $h" /home/user/sec/ledger/lane_hosts.map; then
    echo "WARN $LANE: $h is unreachable and lane_hosts.map never placed $LANE there; starting on $HOST" >&2
  elif [ "$rc" != 0 ]; then
    echo "NOT-STARTED $LANE: it already exists on $h (or $h is unreachable and lane_hosts.map places it there); nothing changed"
    exit 1
  fi
done
if ! ssh "${SSHO[@]}" "$HOST" "test ! -e /srv/lanes/$LANE/started.at && test ! -e /srv/lanes/$LANE/prompt.md && mkdir -p /srv/lanes/$LANE && echo '$MODEL $THINK' > /srv/lanes/$LANE/lane.conf"; then
  echo "NOT-STARTED $LANE: already started (or $HOST unreachable); nothing changed"
  exit 1
fi
echo "$LANE $HOST" >> /home/user/sec/ledger/lane_hosts.map
if [ "${PROSE_WRITER_LANE:-0}" = 1 ] || [ "${WRITER_LANE:-0}" = 1 ]; then
  marker=/srv/lanes/$LANE/prose-writer
  if [ "${PROSE_WRITER_LANE:-0}" = 1 ]; then
    mark="touch /srv/lanes/$LANE/writer $marker"
  else
    mark="test ! -e $marker && touch /srv/lanes/$LANE/writer"
  fi
  ssh "${SSHO[@]}" "$HOST" "$mark"
fi
scp -q "${SSHO[@]}" "$PROMPT" "$HOST:/srv/lanes/$LANE/prompt.md"
for f in "$@"; do
  scp -q "${SSHO[@]}" "$f" "$HOST:/srv/lanes/$LANE/$(basename "$f")"
done
ssh "${SSHO[@]}" "$HOST" "setsid nohup /srv/lanes/run_lane2.sh '$LANE' '$MODEL' '$THINK' > /dev/null 2>&1 < /dev/null &"
grep -qx "$LANE" /home/user/sec/ledger/lane_status.watch || echo "$LANE" >> /home/user/sec/ledger/lane_status.watch
echo "REMOTE-LANE-STARTED $LANE $MODEL $THINK ($HOST)"
