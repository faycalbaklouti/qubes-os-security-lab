#!/bin/bash
# Shared helpers for the AUDIO-MIXER-STALL-20261217 lab runs in dom0 (run as root).
LANE=AUDIO-MIXER-STALL-20261217
W=/root/e2e/$LANE
V=/var/tmp/$LANE
B=$V/tools/usr/bin
L=$W/logs
mkdir -p "$L"

ts() { date -u +%H:%M:%S.%3N; }
log() { echo "[$(ts)] $*" | tee -a "$L/run.log"; }
as_user() {
    runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 DISPLAY=:0 \
        XAUTHORITY=/home/user/.Xauthority PATH="$B:/usr/bin:/bin" "$@"
}

# Node and link states from pw-dump, a native PipeWire client that links
# nothing, so reading them does not change what the graph schedules.
pwstate() {
    as_user timeout 10 pw-dump 2>/dev/null | python3 -c '
import json, sys
objs = json.load(sys.stdin)
for o in objs:
    if o.get("type") != "PipeWire:Interface:Node":
        continue
    info = o.get("info") or {}
    p = info.get("props") or {}
    mc = p.get("media.class", "")
    if not mc.startswith(("Audio/Sink", "Stream/Output/Audio", "Stream/Input/Audio", "Audio/Source")):
        continue
    print("    node %-4s %-28s %-22s state=%s" % (o["id"], p.get("node.name", "")[:28], mc, info.get("state")))
'
}

# Sink states and every playback stream's Corked flag, from pactl, which
# opens no stream of its own.
pastate() {
    as_user timeout 10 pactl list short sinks | awk '{print "    sink " $2 " " $NF}'
    as_user timeout 10 pactl list sink-inputs | awk '
        /^Sink Input #/ {id = $3}
        /^\tSink: / {sink = $2}
        /^\tCorked: / {corked = $2}
        /application.name = / {print "    input " id " sink=" sink " corked=" corked " " $3}'
}

# Drivers and followers with their quantum and rate, as pw-top shows them.
pwgraph() {
    as_user timeout 8 pw-top -b -n 2 2>/dev/null | awk 'NR > 1 && $0 !~ /^S +ID/' | tail -n 14
}

# The dom0 audio mixer, as the volume applet's "Audio mixer..." opens it,
# on the real display for SECONDS, optionally on a given tab (1 Playback,
# 3 Output Devices).
mixer_open() {
    log "mixer: pavucontrol on :0 for $1 s${2:+, tab $2}"
    as_user timeout "$1" pavucontrol ${2:+--tab=$2} > /dev/null 2>&1
    log "mixer: closed"
}

# One timestamped line per second with every audio node's state, until killed.
sampler() {
    while :; do
        echo "$(ts) $(pwstate | awk '{printf "%s:%s ", $3, $5}')"
        sleep 1
    done
}

# Byte offset of the daemon log (pacat-simple-vchan writes to the session log).
xse_mark() { stat -c %s /home/user/.xsession-errors; }
xse_since() { tail -c +$(( $1 + 1 )) /home/user/.xsession-errors | grep -a -E '^ *[0-9]{10}\.[0-9]{6} ' ; }

# A 440 Hz tone of SECONDS in QUBE's home, at -12 dBFS, for paplay.
make_tone() {
    qvm-run -q -u user "$1" "test -s /home/user/tone$2.wav || python3 -c '
import math, struct, wave
w = wave.open(\"/home/user/tone$2.wav\", \"wb\")
w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000)
fr = b\"\".join(struct.pack(\"<hh\", v, v) for v in (int(8000 * math.sin(2 * math.pi * 440 * i / 48000)) for i in range(48000)))
w.writeframes(fr * $2)
w.close()'"
}

# Scenario bookkeeping shared by scenario.sh and scenario-gst.sh; they set
# NAME, Q and OUT, and call scenario_start before playing.  METER_LOG picks
# another meter's log (the null-sink run).
METER=${METER_LOG:-$L/meter.log}
mark() { echo "=== $(ts) MARK $NAME $1" >> "$METER"; log "$NAME: $1"; }
checkpoint() { { echo "== $(ts) $1"; pwstate; pastate; } >> "$OUT/states.txt"; }
scenario_start() {
    mkdir -p "$OUT"
    XSE_MARK=$(xse_mark)
    QSINCE=$(qvm-run -q -p -u user "$Q" 'date +%s')
    log "$NAME: start, boot_id $(cat /proc/sys/kernel/random/boot_id)"
    sampler > "$OUT/sampler.log" 2>&1 &
    SAMPLER=$!
    checkpoint before
}
scenario_finish() {
    checkpoint end
    kill "$SAMPLER" 2>/dev/null
    xse_since "$XSE_MARK" > "$OUT/pacat.log"
    qvm-run -q -p -u user "$Q" "journalctl --user -o short-precise --since @$QSINCE --no-pager | grep -E 'pipewire|wireplumber' | tail -n 60" > "$OUT/qube-journal.log" 2>&1
    awk -v n="$NAME" '$0 ~ "MARK "n" first$" {p=1} p' "$METER" > "$OUT/meter.log"
    for seg in first second; do
        s=$(awk -v g="$seg" '$0 ~ "MARK .* "g"$" {p=1; next} $0 ~ "MARK .* "g" end$" {p=0} p' "$OUT/meter.log" | grep -c SOUND)
        t=$(awk -v g="$seg" '$0 ~ "MARK .* "g"$" {p=1; next} $0 ~ "MARK .* "g" end$" {p=0} p' "$OUT/meter.log" | grep -c rms=)
        log "$NAME: $seg: $s of $t quarter-second windows had sound"
    done
}
