#!/bin/bash
# Stop the lane's nested HDA lab on the lab host: stop the meter and the WAV
# capture, copy every log into the lane dir, remove the test qube, power the
# VM off, then delete its directory (overlay, firmware vars, WAV, throwaway key).
set -u
D=/srv/e2e/AUDIO-MIXER-STALL-hda
LOGS=/srv/qubes-lab/runs/completion-20261212/AUDIO-MIXER-STALL-20261217/logs/lab-hda
HMP="python3 /srv/qubes-lab/runs/completion-20261212/AUDIO-MIXER-STALL-20261217/scripts/hda/hmp.py"
dom0() { ssh -n -F "$D/ssh_config" hda "$@"; }

[ -s "$D/wavmeter.pid" ] && kill "$(cat "$D/wavmeter.pid")" 2>/dev/null && echo "meter stopped"
$HMP "info capture"
$HMP "stopcapture 0" && echo "capture stopped"
ls -la "$D/hda-out.wav" && sha256sum "$D/hda-out.wav" | tee "$LOGS/hda-out.wav.sha256"

mkdir -p "$LOGS/dom0" "$LOGS/vm"
dom0 "tar cf - -C /root/e2e/AUDIO-MIXER-STALL-20261217 logs" | tar xf - -C "$LOGS/dom0"
dom0 "qvm-shutdown --wait --timeout 90 e2e-audio-a; qvm-remove -f e2e-audio-a; qvm-ls --raw-list | tr '\n' ' '"
echo
dom0 "systemctl poweroff" || true
for _ in $(seq 1 90); do
    kill -0 "$(cat "$D/qemu.pid" 2>/dev/null)" 2>/dev/null || break
    sleep 2
done
if kill -0 "$(cat "$D/qemu.pid" 2>/dev/null)" 2>/dev/null; then
    $HMP "quit" || kill "$(cat "$D/qemu.pid")"
    sleep 3
fi
pgrep -af "[A]UDIO-MIXER-STALL-hda" || echo "VM process gone"
cp "$D/qemu.log" "$D/boot.info" "$D/serial.log" "$LOGS/vm/"
rm -rf "$D"
ls -d "$D" 2>/dev/null || echo "VM directory removed"
ss -ltn | grep -q ':22617 ' && echo "port 22617 still open" || echo "port 22617 free"
stat -c 'base image %n mtime=%y' /srv/qubes-lab/runs/amd1bm/install/vm/qubes-bm.raw
