#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
r=$V/runs/C-selfbuilt-debug-offset4095
tr -d '\r' < $r/serial.log | sed -n '/flushing/,$p' | head -80
q=$(pgrep -f "runs/C-selfbuilt-debug-offset4095/boot.iso" | while read p; do [ "$(cat /proc/$p/comm)" = qemu-system-x86 ] && echo $p; done | head -1)
echo "qemu pid for C: $q"
[ -n "$q" ] && kill $q && echo "killed qemu $q"
