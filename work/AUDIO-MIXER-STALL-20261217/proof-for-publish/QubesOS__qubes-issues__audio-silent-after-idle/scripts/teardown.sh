#!/bin/bash
# Stop the meter, remove the loopback card and release the host lock.
. "$(dirname "$0")/lib.sh"
set -u

pkill -f "[m]eter.py hw:Loopback,1,0" && log "meter stopped"
if grep -q Loopback /proc/asound/cards; then
    echo snd_aloop.0 > /sys/bus/platform/drivers/snd_aloop/unbind 2>/dev/null
    for _ in $(seq 1 40); do
        rmmod snd_aloop 2>/dev/null && break
        sleep 0.5
    done
fi
log "loopback card present: $(grep -c Loopback /proc/asound/cards); module loaded: $(lsmod | grep -c '^snd_aloop')"
log "default sink now: $(as_user timeout 5 pactl get-default-sink)"
if [ "${1:-}" = release ]; then
    echo "$(date -u +%FT%TZ) $LANE END: snd-aloop removed ($(lsmod | grep -c '^snd_aloop') loaded), qubes left: $(qvm-ls --raw-list | grep -c '^e2e-audio-'), packages: $(rpm -q qubes-audio-daemon qubes-gui-daemon | tr '\n' ' ')(boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
    # The sleep that flock started inherits the lock, so stop it with flock.
    pkill -P "$(cat "$W/lock.pid")" 2>/dev/null
    kill "$(cat "$W/lock.pid")" 2>/dev/null
    sleep 1
    log "lock released; fuser: $(fuser /root/e2e/LOCK 2>&1)"
    rm -f "$W/lock.pid" "$W/lock.state"
fi
