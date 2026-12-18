#!/bin/bash
# What each candidate wake action does to the HDA card, starting from the
# state after idle (qube silent, its stream corked, the sink suspended, the
# codec runtime-suspended): which PipeWire nodes run, and whether the card's
# playback and capture PCMs open and the codec powers up.
# Usage: wake-probe-hda.sh NAME
. "$(dirname "$0")/lib-hda.sh"
set -u
NAME=$1
OUT=$L/$NAME
mkdir -p "$OUT"
SINK=$(as_user timeout 5 pactl get-default-sink)
SRC=$(as_user timeout 5 pactl get-default-source)

settle() {
    for _ in $(seq 1 40); do
        as_user timeout 5 pactl list short sinks | grep -q SUSPENDED &&
            grep -q suspended "$CODEC/power/runtime_status" && return
        sleep 1
    done
}

probe() {
    local label=$1
    shift
    settle
    { echo "== $(ts) $label: before"; echo "    $(cardstate)"; pwstate; } >> "$OUT/wake.txt"
    "$@" &
    local pid=$!
    sleep 2
    { echo "== $(ts) $label: during"; echo "    $(cardstate)"; pwstate; } >> "$OUT/wake.txt"
    wait "$pid"
    log "$NAME: $label done"
}

log "$NAME: sink $SINK, source $SRC, boot_id $(cat /proc/sys/kernel/random/boot_id)"
probe "pactl list" as_user timeout 3 pactl list > /dev/null
probe "pactl subscribe" as_user timeout 3 pactl subscribe > /dev/null
probe "sink monitor capture" as_user sh -c "timeout 3 pw-record --target $SINK -P '{ stream.capture.sink = true }' - > /dev/null"
probe "source capture (user note step 2)" as_user sh -c "timeout 3 arecord -q -D pipewire -d 3 -f S16_LE -c 2 -r 48000 /dev/null"
probe "pactl suspend-sink 0" as_user sh -c "timeout 5 pactl suspend-sink $SINK 0; sleep 3"
probe "amixer Master toggle (user note step 3)" sh -c "amixer -q -c 0 set Master toggle; amixer -q -c 0 set Master toggle; sleep 3"
probe "pavucontrol Playback tab" mixer_open 4 1
probe "pavucontrol Output Devices tab" mixer_open 4 3
