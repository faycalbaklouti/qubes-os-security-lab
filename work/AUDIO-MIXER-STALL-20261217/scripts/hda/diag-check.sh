#!/bin/bash
# The user note's "save the state" block, run as the dom0 user exactly as
# written, and then a corrected block that reads runtime PM from sysfs instead
# of the codec's proc file. Each starts from a suspended codec and records the
# codec's runtime-PM state just before and just after, to see which wakes it.
. "$(dirname "$0")/lib-hda.sh"
set -u
OUT=$L/diag-check
mkdir -p "$OUT"

settle() {
    for _ in $(seq 1 40); do
        grep -q suspended "$CODEC/power/runtime_status" && return
        sleep 1
    done
}

run_block() {
    settle
    echo "$(ts) $1 before: $(cardstate)" >> "$OUT/states.log"
    runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user bash -c "cd; $2"
    echo "$(ts) $1 right after: $(cardstate)" >> "$OUT/states.log"
}

ORIGINAL='f=~/audio-stall-$(date +%H%M%S).txt
{ wpctl status
  grep -H . /proc/asound/card*/pcm*p/sub0/status; sleep 1; grep -H . /proc/asound/card*/pcm*p/sub0/status
  grep -H -A2 "State of AFG node" /proc/asound/card*/codec#*
  cat /sys/module/snd_hda_intel/parameters/power_save
  grep -a -E "^ *[0-9]{10}\.[0-9]{6} " ~/.xsession-errors | tail -n 30
  journalctl --user -u pipewire -u pipewire-pulse -u wireplumber --since -30min --no-pager | tail -n 40
} > "$f" 2>&1; echo "saved $f"; cp "$f" /tmp/diag-original.txt'

CORRECTED='f=~/audio-stall-$(date +%H%M%S).txt
{ wpctl status
  grep -H . /proc/asound/card*/pcm*p/sub0/status; sleep 1; grep -H . /proc/asound/card*/pcm*p/sub0/status
  grep -H . /sys/bus/hdaudio/devices/*/power/runtime_status /sys/class/sound/card*/device/power/runtime_status
  cat /sys/module/snd_hda_intel/parameters/power_save
  grep -a -E "^ *[0-9]{10}\.[0-9]{6} " ~/.xsession-errors | tail -n 30
  journalctl --user -u pipewire -u pipewire-pulse -u wireplumber --since -30min --no-pager | tail -n 40
} > "$f" 2>&1; echo "saved $f"; cp "$f" /tmp/diag-corrected.txt'

run_block "original block" "$ORIGINAL"
run_block "corrected block" "$CORRECTED"
cp /tmp/diag-original.txt /tmp/diag-corrected.txt "$OUT/"
rm -f /home/user/audio-stall-*.txt /tmp/diag-original.txt /tmp/diag-corrected.txt
