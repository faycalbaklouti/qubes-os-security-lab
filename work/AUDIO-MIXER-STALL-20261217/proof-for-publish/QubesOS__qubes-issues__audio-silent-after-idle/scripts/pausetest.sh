#!/bin/bash
# A qube paused with qvm-pause in the middle of playback and resumed 20 s
# later: does its sound come back?  Usage: pausetest.sh NAME QUBE
. "$(dirname "$0")/lib.sh"
set -u
NAME=$1 Q=$2
OUT=$L/$NAME
make_tone "$Q" 40
scenario_start
qvm-run -q -u user "$Q" 'paplay /home/user/tone40.wav' &
PLAY=$!
mark first
sleep 8
mark "first end"
qvm-pause "$Q"
log "$NAME: $Q paused"
sleep 20
checkpoint paused
qvm-unpause "$Q"
log "$NAME: $Q resumed"
mark second
sleep 8
mark "second end"
wait "$PLAY"
scenario_finish
