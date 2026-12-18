#!/bin/bash
# The workaround under test: WirePlumber keeps dom0's sound card open between
# sounds instead of suspending it after 5 s of silence.  Usage: workaround.sh apply|undo
. "$(dirname "$0")/lib.sh"
set -u
CONF=/home/user/.config/wireplumber/wireplumber.conf.d/51-no-suspend.conf
case $1 in
apply)
    runuser -u user -- mkdir -p "$(dirname "$CONF")"
    runuser -u user -- tee "$CONF" > /dev/null <<'EOF'
monitor.alsa.rules = [
  {
    matches = [ { node.name = "~alsa_output.*" } ]
    actions = { update-props = { session.suspend-timeout-seconds = 0 } }
  }
]
EOF
    ;;
undo)
    rm -f "$CONF"
    ;;
esac
# WirePlumber probes the card again when it starts and fails to create its
# nodes while the meter holds the loopback capture device, so stop the meter.
pkill -f "[m]eter.py hw:Loopback,1,0"
sleep 1
as_user systemctl --user restart wireplumber
sleep 6
bash "$W/setup.sh" > /dev/null 2>&1
log "workaround $1: $(as_user systemctl --user is-active wireplumber), conf $(test -e "$CONF" && echo present || echo absent), sinks: $(as_user timeout 5 pactl list short sinks | awk '{printf "%s %s; ", $2, $NF}')"
