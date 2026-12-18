#!/bin/bash
# The idle test on a PipeWire null sink instead of an ALSA device, measured
# through a passive capture of its monitor, which does not keep it running.
# Usage: nullsink.sh NAME QUBE IDLE_SECONDS
. "$(dirname "$0")/lib.sh"
set -u
NAME=$1 Q=$2 IDLE=$3
OLD=$(as_user timeout 5 pactl get-default-sink)
MOD=$(as_user timeout 5 pactl load-module module-null-sink sink_name=e2e_null rate=48000 channels=2)
as_user timeout 5 pactl set-default-sink e2e_null
log "$NAME: null sink module $MOD, default sink was $OLD"
sleep 3
as_user pw-record --target e2e_null -P '{ stream.capture.sink = true node.passive = true }' \
    --format s32 --rate 48000 --channels 2 - 2>> "$L/null-record.err" |
    python3 "$W/meter.py" - 0.25 >> "$L/null-meter.log" &
sleep 2
METER_LOG=$L/null-meter.log bash "$W/scenario.sh" "$NAME" "$Q" "$IDLE" 6
pkill -f "[p]w-record --target e2e_null"
as_user timeout 5 pactl set-default-sink "$OLD"
as_user timeout 5 pactl unload-module "$MOD"
log "$NAME: null sink removed, default sink $(as_user timeout 5 pactl get-default-sink)"
