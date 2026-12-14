#!/bin/bash
set -u
LANE=$1
MODEL=$2
THINK=${3:-high}
D=/srv/lanes/$LANE
cd "$D" || exit 1
mkdir -p "$D/tmp"
export TMPDIR="$D/tmp"
date -u +%FT%TZ > started.at
/root/.omo/binary-runtime/5.1.107/omo -p --mode json --model "$MODEL" --thinking "$THINK" "$(cat prompt.md)" > out.jsonl 2> err.log
echo $? > exit.code
date -u +%FT%TZ > ended.at
