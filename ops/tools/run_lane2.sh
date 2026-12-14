#!/bin/bash
set -u
LANE=$1
MODEL=$2
THINK=${3:-high}
D=/srv/lanes/$LANE
cd "$D" || exit 1
date -u +%FT%TZ > started.at
/srv/lanes/run_lane_rpc.py "$LANE" "$MODEL" "$THINK"
echo $? > exit.code
date -u +%FT%TZ > ended.at
