#!/bin/bash
# Browser-like playback: one stream in the qube plays, is paused (corked) for
# PAUSE_S and resumed, through GStreamer's pulsesink.
# Usage: scenario-gst.sh NAME QUBE PLAY_S PAUSE_S PLAY_S [HOOK]
# HOOK, if given, is run in the background when the stream resumes.
. "$(dirname "$0")/lib.sh"
set -u
NAME=$1 Q=$2 P1=$3 PAUSE=$4 P2=$5 HOOK=${6:-}
OUT=$L/$NAME

qvm-run -q -p -u user "$Q" 'cat > /home/user/gstplayer.py' < "$W/gstplayer.py"
scenario_start
log "$NAME: play ${P1}s, pause ${PAUSE}s, play ${P2}s"
qvm-run -q -p -u user "$Q" "python3 /home/user/gstplayer.py $P1 $PAUSE $P2" |
while read -r label; do
    mark "$label"
    case $label in
        "first end") checkpoint after-first ;;
        second)
            checkpoint after-pause
            if [ -n "$HOOK" ]; then
                bash -c ". $W/lib.sh; $HOOK" >> "$OUT/hook.log" 2>&1 &
            fi
            ;;
    esac
done
scenario_finish
