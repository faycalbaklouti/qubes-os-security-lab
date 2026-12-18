#!/bin/bash
# The two workarounds in the user note, checked on the HDA driver: 15 s after
# a sound from the qube, is the card's playback PCM still open and the codec
# still powered (runtime PM active), with each workaround on and then off?
# 1. WirePlumber keeps the sink open: session.suspend-timeout-seconds = 0.
# 2. The HDA driver keeps the codec powered: power_save=0.
. "$(dirname "$0")/lib-hda.sh"
set -u
OUT=$L/workaround
mkdir -p "$OUT"
CONF=/home/user/.config/wireplumber/wireplumber.conf.d/51-no-suspend.conf
PS=/sys/module/snd_hda_intel/parameters/power_save

after_sound() {
    qvm-run -q -u user e2e-audio-a 'paplay /home/user/tone6.wav'
    sleep 15
    { echo "== $(ts) $1, 15 s after a sound"
      echo "    $(cardstate)"
      pwstate | grep alsa_output; } >> "$OUT/workaround.txt"
}

wireplumber_restart() {
    as_user systemctl --user restart wireplumber
    sleep 8
    log "workaround: wireplumber $(as_user systemctl --user is-active wireplumber), conf $(test -e "$CONF" && echo present || echo absent), sinks: $(as_user timeout 5 pactl list short sinks | awk '{printf "%s %s; ", $2, $NF}')"
}

runuser -u user -- mkdir -p "$(dirname "$CONF")"
runuser -u user -- tee "$CONF" > /dev/null <<'EOF'
monitor.alsa.rules = [
  {
    matches = [ { node.name = "~alsa_output.*" } ]
    actions = { update-props = { session.suspend-timeout-seconds = 0 } }
  }
]
EOF
wireplumber_restart
after_sound "no-suspend rule on"
rm -f "$CONF"
rmdir -p --ignore-fail-on-non-empty "$(dirname "$CONF")"
wireplumber_restart
after_sound "no-suspend rule removed"

log "workaround: power_save $(cat $PS) -> 0"
echo 0 > $PS
after_sound "power_save=0"
echo 1 > $PS
log "workaround: power_save back to $(cat $PS)"
after_sound "power_save=1 again"
