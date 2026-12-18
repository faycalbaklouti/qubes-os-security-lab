#!/bin/bash
# One idle-gap run on the emulated-HDA nested lab, driven from the lab host so
# the marks, the WAV meter and QEMU's codec trace share one clock: a 6 s tone
# from a qube, IDLE seconds of silence, then the tone again. HOOK, if given,
# runs in dom0 in the background when the second tone starts.
# Usage: scenario-hda.sh NAME IDLE [HOOK]
set -u
NAME=$1 IDLE=$2 HOOK=${3:-}
D=/srv/e2e/AUDIO-MIXER-STALL-hda
R=/root/e2e/AUDIO-MIXER-STALL-20261217
LOGS=/srv/qubes-lab/runs/completion-20261212/AUDIO-MIXER-STALL-20261217/logs/lab-hda
OUT=$LOGS/$NAME
METER=$LOGS/wavmeter.log
mkdir -p "$OUT"

dom0() { ssh -n -F "$D/ssh_config" hda "$@"; }
ts() { date -u +%H:%M:%S.%3N; }
mark() {
    echo "=== $(ts) MARK $NAME $1" >> "$METER"
    echo "[$(ts)] $NAME: $1" | tee -a "$OUT/run.log"
}
play() {
    mark "$1"
    dom0 "qvm-run -q -u user e2e-audio-a 'paplay /home/user/tone6.wav'"
    mark "$1 end"
}

TRACE_AT=$(stat -c %s "$D/qemu.log")
dom0 ". $R/lib-hda.sh; make_tone e2e-audio-a 6; scenario_start $NAME" | tee -a "$OUT/run.log"
echo "[$(ts)] $NAME: idle gap ${IDLE}s, host boot_id $(cat /proc/sys/kernel/random/boot_id), dom0 boot_id $(dom0 cat /proc/sys/kernel/random/boot_id)" | tee -a "$OUT/run.log"
play first
dom0 ". $R/lib-hda.sh; checkpoint $NAME after-first"
sleep "$IDLE"
dom0 ". $R/lib-hda.sh; checkpoint $NAME after-idle"
HOOKPID=
if [ -n "$HOOK" ]; then
    dom0 ". $R/lib-hda.sh; $HOOK" >> "$OUT/hook.log" 2>&1 &
    HOOKPID=$!
fi
play second
[ -n "$HOOKPID" ] && wait "$HOOKPID"
dom0 ". $R/lib-hda.sh; scenario_finish $NAME"
dom0 "cd $R/logs/$NAME && tar cf - ." | tar xf - -C "$OUT"
tail -c +$(( TRACE_AT + 1 )) "$D/qemu.log" > "$OUT/qemu-trace.log"
awk -v n="$NAME" '$0 ~ "MARK "n" first$" {p = 1} p' "$METER" > "$OUT/meter.log"
for seg in first second; do
    s=$(awk -v g="$seg" '$0 ~ "MARK .* "g"$" {p = 1; next} $0 ~ "MARK .* "g" end$" {p = 0} p' "$OUT/meter.log" | grep -c SOUND)
    t=$(awk -v g="$seg" '$0 ~ "MARK .* "g"$" {p = 1; next} $0 ~ "MARK .* "g" end$" {p = 0} p' "$OUT/meter.log" | grep -c -E 'rms=|nodata')
    echo "[$(ts)] $NAME: $seg: $s of $t quarter-second windows had sound" | tee -a "$OUT/run.log"
done
