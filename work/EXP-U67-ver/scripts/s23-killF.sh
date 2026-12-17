#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
sleep 2
for p in $(pgrep -f "runs/F-shipped-release-uefi-ctl-offset0/boot.iso"); do [ "$(cat /proc/$p/comm 2>/dev/null)" = qemu-system-x86 ] && kill $p && echo "killed qemu $p"; done
sleep 3
ps -eo pid,etimes,args | grep -E "[q]emu-system" | grep "EXP-U67-ver" | cut -c1-100
