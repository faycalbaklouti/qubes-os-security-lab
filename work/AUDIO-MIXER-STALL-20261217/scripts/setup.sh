#!/bin/bash
# Take the host lock, add an ALSA loopback card as a stand-in for a real sound
# card, and start the out-of-band meter on its capture side.
. "$(dirname "$0")/lib.sh"
set -u

if [ -s "$W/lock.pid" ] && kill -0 "$(cat "$W/lock.pid")" 2>/dev/null; then
    log "lock holder already running (pid $(cat "$W/lock.pid"))"
else
    rm -f "$W/lock.state"
    nohup flock /root/e2e/LOCK sh -c "echo acquired > $W/lock.state; exec sleep 14400" >/dev/null 2>&1 &
    echo $! > "$W/lock.pid"
    until [ -s "$W/lock.state" ]; do sleep 0.5; done
    log "lock held by pid $(cat "$W/lock.pid"); fuser: $(fuser /root/e2e/LOCK 2>&1)"
    echo "$(date -u +%FT%TZ) $LANE START: ALSA loopback card (modprobe snd-aloop) as a stand-in sound card in dom0, throwaway qubes e2e-audio-*, no package change yet (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
fi

if ! grep -q Loopback /proc/asound/cards; then
    modprobe snd-aloop pcm_substreams=1 index=0
    log "modprobe snd-aloop: $?"
fi
for _ in $(seq 1 50); do
    as_user timeout 5 pactl list short sinks | grep -q alsa_output && break
    sleep 0.5
done
SINK=$(as_user timeout 5 pactl list short sinks | awk '/alsa_output/ {print $2; exit}')
log "ALSA sink: ${SINK:-none}"
as_user timeout 5 pactl set-default-sink "$SINK"
log "default sink: $(as_user timeout 5 pactl get-default-sink)"
sleep 8
log "sinks after settle: $(as_user timeout 5 pactl list short sinks | tr '\t\n' ' ;')"

if ! pgrep -f "[m]eter.py hw:Loopback,1,0" >/dev/null; then
    nohup python3 "$W/meter.py" hw:Loopback,1,0 0.25 >> "$L/meter.log" 2>> "$L/meter.err" &
    log "meter started"
fi
sleep 2
log "meter tail: $(tail -n 2 "$L/meter.log" | tr '\n' ' ')"
log "pcm status: $(grep -h -E 'state|format|rate' /proc/asound/Loopback/pcm0p/sub0/hw_params /proc/asound/Loopback/pcm0p/sub0/status 2>/dev/null | tr '\n' ' ')"
