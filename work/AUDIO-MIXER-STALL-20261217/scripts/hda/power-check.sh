#!/bin/bash
# Does the emulated codec change power state? Plays a short sound from dom0,
# then for 30 s records the codec's runtime-PM state every 0.5 s and every HDA
# verb the driver sends (ftrace), so the trace shows the power-state commands
# and the codec's answers. At the end it reads the codec's proc file once and
# records the runtime-PM state before and after that read.
. "$(dirname "$0")/lib-hda.sh"
set -u
OUT=$L/power-check
mkdir -p "$OUT"
T=/sys/kernel/tracing

echo 0 > $T/tracing_on
echo > $T/trace
echo 8192 > $T/buffer_size_kb
for e in hda/hda_send_cmd hda/hda_get_response hda/snd_hdac_stream_start \
         hda/snd_hdac_stream_stop hda_controller/azx_pcm_open \
         hda_controller/azx_pcm_close hda_controller/azx_pcm_trigger \
         hda_controller/azx_pcm_prepare hda_intel/azx_runtime_suspend \
         hda_intel/azx_runtime_resume; do
    echo 1 > $T/events/$e/enable
done
echo 1 > $T/tracing_on

log "power-check: boot_id $(cat /proc/sys/kernel/random/boot_id), power_save=$(cat /sys/module/snd_hda_intel/parameters/power_save), power_save_controller=$(cat /sys/module/snd_hda_intel/parameters/power_save_controller), codec control=$(cat "$CODEC/power/control") autosuspend=$(cat "$CODEC/power/autosuspend_delay_ms") ms, controller control=$(cat "$CTL/power/control")"
( for _ in $(seq 1 60); do echo "$(ts) $(cardstate)"; sleep 0.5; done ) > "$OUT/cardstate.log" &
SAMPLER=$!
sleep 1
log "power-check: aplay -D pipewire Front_Center.wav"
as_user aplay -q -D pipewire /usr/share/sounds/alsa/Front_Center.wav
log "power-check: aplay done"
wait "$SAMPLER"
cp $T/trace "$OUT/trace-idle.txt"

echo > $T/trace
echo "$(ts) before reading codec#0: $(cardstate)" > "$OUT/procread.log"
cat "$CARD/codec#0" > "$OUT/codec0.txt"
echo "$(ts) right after reading codec#0: $(cardstate)" >> "$OUT/procread.log"
sleep 3
echo "$(ts) 3 s after reading codec#0: $(cardstate)" >> "$OUT/procread.log"
cp $T/trace "$OUT/trace-procread.txt"
echo 0 > $T/tracing_on
log "power-check: done"
