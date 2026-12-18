#!/bin/bash
# Helpers for the AUDIO-MIXER-STALL-20261217 emulated-HDA runs, in the nested
# lab's dom0 (run as root). The sampler reads only sysfs runtime-PM files,
# PCM status files and pw-dump, never /proc/asound/card*/codec#*: printing
# that file powers the codec up, so reading it would wake what we observe.
LANE=AUDIO-MIXER-STALL-20261217
W=/root/e2e/$LANE
L=$W/logs
mkdir -p "$L"
CARD=/proc/asound/card0
CODEC=/sys/bus/hdaudio/devices/hdaudioC0D0
CTL=$(readlink -f /sys/class/sound/card0/device)

ts() { date -u +%H:%M:%S.%3N; }
log() { echo "[$(ts)] $*" | tee -a "$L/run.log"; }
# pw-dump, pactl and pw-record are not in a stock dom0: they come from Fedora
# 41's pipewire-utils and pulseaudio-utils, unpacked here and not installed.
TOOLS=/var/tmp/$LANE/tools/usr/bin
as_user() {
    runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 DISPLAY=:0 \
        XAUTHORITY=/home/user/.Xauthority PATH="$TOOLS:/usr/bin:/bin" "$@"
}

# Driver-side state of the card: codec and controller runtime PM, and the
# playback and capture PCM states (closed, or the ALSA state when open).
cardstate() {
    printf 'codec=%s ctl=%s pcm-play=%s pcm-cap=%s' \
        "$(cat "$CODEC/power/runtime_status")" "$(cat "$CTL/power/runtime_status")" \
        "$(awk 'NR == 1 {print $NF}' "$CARD/pcm0p/sub0/status")" \
        "$(awk 'NR == 1 {print $NF}' "$CARD/pcm0c/sub0/status")"
}

# Node states from pw-dump, a native PipeWire client that links nothing.
pwstate() {
    as_user timeout 10 pw-dump 2>/dev/null | python3 -c '
import json, sys
for o in json.load(sys.stdin):
    if o.get("type") != "PipeWire:Interface:Node":
        continue
    info = o.get("info") or {}
    p = info.get("props") or {}
    mc = p.get("media.class", "")
    if mc.startswith(("Audio/Sink", "Audio/Source", "Stream/Output/Audio", "Stream/Input/Audio")):
        print("    node %-4s %-36s %-20s state=%s" % (o["id"], p.get("node.name", "")[:36], mc, info.get("state")))
'
}

# Sink states and each playback stream's Corked flag, from pactl.
pastate() {
    as_user timeout 10 pactl list short sinks | awk '{print "    sink " $2 " " $NF}'
    as_user timeout 10 pactl list sink-inputs | awk '
        /^Sink Input #/ {id = $3}
        /^\tCorked: / {corked = $2}
        /application.name = / {print "    input " id " corked=" corked " " $3}'
}

checkpoint() {
    { echo "== $(ts) $2"; echo "    $(cardstate)"; pwstate; pastate; } >> "$L/$1/states.txt"
}

sampler() {
    while :; do
        echo "$(ts) $(cardstate) $(pwstate | awk '{printf "%s:%s ", $3, $5}')"
        sleep 1
    done
}

# The dom0 audio mixer as the volume applet opens it, for SECONDS, on an
# optional tab (1 Playback, 3 Output Devices).
mixer_open() {
    log "mixer: pavucontrol on :0 for $1 s${2:+, tab $2}"
    as_user timeout "$1" pavucontrol ${2:+--tab=$2} > /dev/null 2>&1
    log "mixer: closed"
}

xse_mark() { stat -c %s /home/user/.xsession-errors; }

scenario_start() {
    mkdir -p "$L/$1"
    xse_mark > "$L/$1/xse.mark"
    qvm-run -q -p -u user e2e-audio-a 'date +%s' > "$L/$1/qube.since"
    log "$1: start, boot_id $(cat /proc/sys/kernel/random/boot_id), power_save=$(cat /sys/module/snd_hda_intel/parameters/power_save)"
    nohup bash -c ". $W/lib-hda.sh; sampler" > "$L/$1/sampler.log" 2>&1 &
    echo $! > "$L/$1/sampler.pid"
    checkpoint "$1" before
}

scenario_finish() {
    checkpoint "$1" end
    kill "$(cat "$L/$1/sampler.pid")" 2>/dev/null
    tail -c +$(( $(cat "$L/$1/xse.mark") + 1 )) /home/user/.xsession-errors \
        | grep -a -E '^ *[0-9]{10}\.[0-9]{6} ' > "$L/$1/pacat.log"
    qvm-run -q -p -u user e2e-audio-a "journalctl --user -o short-precise --since @$(cat "$L/$1/qube.since") --no-pager | grep -E 'pipewire|wireplumber' | tail -n 60" > "$L/$1/qube-journal.log" 2>&1
    journalctl -o short-precise --since "@$(cat "$L/$1/qube.since")" --no-pager \
        | grep -i -E 'snd|hda|pipewire|wireplumber' | tail -n 60 > "$L/$1/dom0-journal.log"
}

# A 440 Hz tone of SECONDS in the qube's home at -12 dBFS, for paplay.
make_tone() {
    qvm-run -q -u user "$1" "test -s /home/user/tone$2.wav || python3 -c '
import math, struct, wave
w = wave.open(\"/home/user/tone$2.wav\", \"wb\")
w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000)
fr = b\"\".join(struct.pack(\"<hh\", v, v) for v in (int(8000 * math.sin(2 * math.pi * 440 * i / 48000)) for i in range(48000)))
w.writeframes(fr * $2)
w.close()'"
}
