#!/bin/bash
# Whether the sound card's playback device stays open 15 s after a sound, with
# and without the no-suspend rule (an open device keeps an HDA codec powered).
. "$(dirname "$0")/lib.sh"
set -u
make_tone e2e-audio-a 2
for step in apply undo; do
    bash "$W/workaround.sh" "$step"
    qvm-run -q -u user e2e-audio-a 'paplay /home/user/tone2.wav'
    sleep 15
    { echo "== $(ts) after workaround $step, 15 s after a sound"
      pwstate | grep alsa_output
      head -4 /proc/asound/Loopback/pcm0p/sub0/status; } >> "$L/workaround.txt"
done
