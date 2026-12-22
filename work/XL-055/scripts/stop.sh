#!/bin/bash
NAME=${1:?}
D="/tmp/xl055-vm/$NAME"
if [ -f "$D/qemu.pid" ]; then
  pid=$(cat "$D/qemu.pid" 2>/dev/null || true)
  if [ -n "$pid" ]; then
    kill "$pid" 2>/dev/null || true
    sleep 1
    kill -9 "$pid" 2>/dev/null || true
  fi
fi
rm -rf "$D"
