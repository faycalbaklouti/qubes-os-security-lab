#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
for p in $(pgrep -f "runs/E-shipped-release-uefi-offset4095/boot.iso"); do [ "$(cat /proc/$p/comm 2>/dev/null)" = qemu-system-x86 ] && kill $p && echo "killed qemu $p"; done
sleep 3
ps -eo pid,etimes,args | grep -E "[q]emu-system" | grep "EXP-U67-ver" | cut -c1-100
