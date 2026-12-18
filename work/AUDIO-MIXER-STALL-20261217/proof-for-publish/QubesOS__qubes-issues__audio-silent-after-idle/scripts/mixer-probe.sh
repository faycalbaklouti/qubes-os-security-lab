#!/bin/bash
# What opening the dom0 mixer changes while a qube plays: the graph (new
# nodes, quantum, rate) and whether the sound keeps reaching the device.
# Usage: mixer-probe.sh NAME QUBE [TAB]
. "$(dirname "$0")/lib.sh"
set -u
NAME=$1 Q=$2 TAB=${3:-}
OUT=$L/$NAME

make_tone "$Q" 20
scenario_start
{ echo "== $(ts) before"; pwgraph; } >> "$OUT/graph.txt"
qvm-run -q -u user "$Q" 'paplay /home/user/tone20.wav' &
PLAY=$!
mark first
sleep 5
{ echo "== $(ts) playing, mixer closed"; pwgraph; } >> "$OUT/graph.txt"
mark "first end"
mark second
mixer_open 8 "$TAB" &
sleep 4
{ echo "== $(ts) playing, mixer open"; pwgraph; pwstate; } >> "$OUT/graph.txt"
wait $!
mark "second end"
sleep 2
{ echo "== $(ts) playing, mixer closed again"; pwgraph; } >> "$OUT/graph.txt"
wait $PLAY
scenario_finish
