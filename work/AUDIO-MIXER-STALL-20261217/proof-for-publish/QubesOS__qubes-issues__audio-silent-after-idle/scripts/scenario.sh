#!/bin/bash
# One playback scenario: tone, idle, tone again, as a user pausing a video.
# Usage: scenario.sh NAME QUBE IDLE_SECONDS [TONE_SECONDS] [HOOK]
# HOOK, if given, is run in the background when the second tone starts
# (for example: "sleep 8; mixer_open 8") to test what wakes a silent stream.
# SECOND_QUBE in the environment plays the second tone from another qube.
. "$(dirname "$0")/lib.sh"
set -u
NAME=$1 Q=$2 IDLE=$3 TONE=${4:-6} HOOK=${5:-}
Q2=${SECOND_QUBE:-$Q}
OUT=$L/$NAME

for q in $(printf '%s\n' "$Q" "$Q2" | sort -u); do make_tone "$q" "$TONE"; done

play() {
    mark "$1"
    qvm-run -q -u user "$2" "paplay /home/user/tone$TONE.wav"
    mark "$1 end"
}

scenario_start
log "$NAME: idle gap ${IDLE}s, tone ${TONE}s, first from $Q, second from $Q2"
play first "$Q"
checkpoint after-first
sleep "$IDLE"
checkpoint after-idle
HOOKPID=
if [ -n "$HOOK" ]; then
    bash -c ". $W/lib.sh; $HOOK" >> "$OUT/hook.log" 2>&1 &
    HOOKPID=$!
fi
play second "$Q2"
[ -n "$HOOKPID" ] && wait "$HOOKPID"
scenario_finish
