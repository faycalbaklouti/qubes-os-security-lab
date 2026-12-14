#!/bin/bash
set -u
LANE=$1
MODEL=$2
THINK=$3
VMODEL=$4
VTHINK=$5
RUNS=/srv/qubes-lab/runs/completion-20261212
lane_done() { ssh -o BatchMode=yes -o ConnectTimeout=20 aws "head -n 1 $RUNS/$1/STATUS 2>/dev/null" | tr A-Z a-z; }
case "$(lane_done "$LANE")" in
  done*|blocked*) ;;
  *) /srv/lanes/run_lane2.sh "$LANE" "$MODEL" "$THINK" ;;
esac
status=$(lane_done "$LANE")
case "$status" in
  done*) ;;
  *) echo "lane $LANE ended with status '${status:-none}', verifier not started" > "/srv/lanes/$LANE/chain.note"; exit 0 ;;
esac
VER="$LANE-ver"
case "$(lane_done "$VER")" in done*|blocked*) exit 0 ;; esac
mkdir -p "/srv/lanes/$VER"
[ -s "/srv/lanes/$VER/prompt.md" ] || sed "s/{LANE}/$LANE/g" /srv/lanes/verify-template.md > "/srv/lanes/$VER/prompt.md"
/srv/lanes/run_lane2.sh "$VER" "$VMODEL" "$VTHINK"
