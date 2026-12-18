#!/bin/bash
# AUDIO-MIXER-STALL-20261217: throwaway nested Qubes OS 4.3.2 VM with QEMU's
# emulated Intel HDA (ICH9 controller, hda-duplex codec), for the "qube audio
# silent after idle" test. Runs on the lab host as ubuntu.
# The disk is a copy-on-write overlay over the amd1bm R4.3.2 install image,
# which QEMU opens read-only as the backing file and never changes.
# Audio goes to the "none" backend, so the codec has a working input side too
# (the wav backend has no input), and HMP wavcapture (hmp.py) records the
# codec's output into a WAV file.
set -euo pipefail
D=/srv/e2e/AUDIO-MIXER-STALL-hda
BASE=/srv/qubes-lab/runs/amd1bm/install/vm/qubes-bm.raw
PORT=22617
mkdir -p "$D"
cd "$D"
if [ -s qemu.pid ] && kill -0 "$(cat qemu.pid)" 2>/dev/null; then
    echo "already running (pid $(cat qemu.pid))"
    exit 1
fi
if pgrep -f "[q]ubes-bm.raw,format=raw" > /dev/null; then
    echo "REFUSED: another VM opens the base image read-write"
    exit 1
fi
[ -f overlay.qcow2 ] || qemu-img create -q -f qcow2 -F raw -b "$BASE" overlay.qcow2
[ -f OVMF_VARS.fd ] || cp /srv/qubes-lab/runs/amd1bm/install/vm/OVMF_VARS.fd OVMF_VARS.fd
{
    echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
    qemu-system-x86_64 --version | head -n 1
    stat -c 'base %n size=%s mtime=%y' "$BASE"
    qemu-img info -U overlay.qcow2 | head -n 6
} >> boot.info
qemu-system-x86_64 -name AUDIO-MIXER-STALL-hda -no-user-config -nodefaults \
    -machine q35,accel=kvm,mem-merge=off -cpu host,+vmx -smp 8 -m 16G \
    -global ICH9-LPC.disable_s3=1 \
    -drive if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
    -drive if=pflash,format=raw,unit=1,file="$D/OVMF_VARS.fd" \
    -drive file="$D/overlay.qcow2",format=qcow2,if=none,id=t,cache=unsafe,discard=unmap \
    -device nvme,drive=t,serial=qubestarget \
    -nic user,model=igb,hostfwd=tcp:127.0.0.1:$PORT-:22 \
    -audiodev none,id=snd0,out.frequency=48000,out.channels=2,out.format=s16,in.frequency=48000,in.channels=2,in.format=s16 \
    -device ich9-intel-hda,id=hda0 -device hda-duplex,bus=hda0.0,audiodev=snd0 \
    -vga std -display none -vnc unix:"$D/vnc.sock" \
    -chardev socket,id=ser0,path="$D/serial.sock",server=on,wait=off,logfile="$D/serial.log" -serial chardev:ser0 \
    -qmp unix:"$D/qmp.sock",server=on,wait=off \
    -D "$D/qemu.log" -msg timestamp=on \
    -trace hda_audio_running -trace hda_audio_format -trace hda_audio_overrun \
    -pidfile "$D/qemu.pid" -daemonize
echo "QEMU_PID=$(cat qemu.pid)" | tee -a boot.info
