#!/bin/bash
# Which nodes each candidate wake action resumes, starting from the state the
# user reports (qube silent, its stream corked, the sink suspended).
# Usage: wake-probe.sh NAME
. "$(dirname "$0")/lib.sh"
set -u
NAME=$1
OUT=$L/$NAME
mkdir -p "$OUT"
SINK=$(as_user timeout 5 pactl get-default-sink)
SRC=$(as_user timeout 5 pactl get-default-source)

settle() {
    for _ in $(seq 1 40); do
        as_user timeout 5 pactl list short sinks | grep -q SUSPENDED && return
        sleep 1
    done
}

probe() {
    local label=$1
    shift
    settle
    { echo "== $(ts) $label: before"; pwstate; } >> "$OUT/wake.txt"
    "$@" &
    local pid=$!
    sleep 2
    { echo "== $(ts) $label: during"; pwstate; pwgraph | grep '^R'; } >> "$OUT/wake.txt"
    wait "$pid"
    log "$NAME: $label done"
}

log "$NAME: sink $SINK, source $SRC, boot_id $(cat /proc/sys/kernel/random/boot_id)"
probe "pactl list" as_user timeout 3 pactl list > /dev/null
probe "pactl subscribe" as_user timeout 3 pactl subscribe > /dev/null
probe "sink monitor capture" as_user sh -c "timeout 3 pw-record --target $SINK -P '{ stream.capture.sink = true }' - > /dev/null"
probe "source capture" as_user sh -c "timeout 3 parec -d $SRC > /dev/null"
probe "pactl suspend-sink 0" as_user sh -c "timeout 5 pactl suspend-sink $SINK 0; sleep 3"
probe "pavucontrol Playback tab" mixer_open 4 1
probe "pavucontrol Output Devices tab" mixer_open 4 3
