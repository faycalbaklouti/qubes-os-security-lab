#!/bin/bash
set -u
LANE=$1
MODEL=$2
THINK=$3
VMODEL=$4
VTHINK=$5
RUNS=/srv/qubes-lab/runs/completion-20261212
/srv/lanes/run_lane.sh "$LANE" "$MODEL" "$THINK"
status=$(ssh -o BatchMode=yes -o ConnectTimeout=20 aws "head -n 1 $RUNS/$LANE/STATUS 2>/dev/null")
case "$status" in
  done*) ;;
  *) echo "lane $LANE ended with status '${status:-none}', verifier not started" > "/srv/lanes/$LANE/chain.note"; exit 0 ;;
esac
VER="$LANE-ver"
mkdir -p "/srv/lanes/$VER"
sed "s/{LANE}/$LANE/g" /srv/lanes/verify-template.md > "/srv/lanes/$VER/prompt.md"
/srv/lanes/run_lane.sh "$VER" "$VMODEL" "$VTHINK"
