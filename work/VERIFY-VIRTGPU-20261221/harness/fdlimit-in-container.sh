#!/bin/bash
set -u
echo "container_boot_id=$(cat /proc/sys/kernel/random/boot_id) utc=$(date -u +%FT%TZ)"
dnf -q -y install virglrenderer >/dev/null 2>&1
SRV=$CARGO_TARGET_DIR/release/qubes-virtgpu-host
for caps in cross-domain drm,cross-domain; do
  rm -f /tmp/gpu.sock
  ( ulimit -S -n 1024; echo "before exec: soft=$(ulimit -S -n) hard=$(ulimit -H -n)"; exec "$SRV" -c "$caps" -s /tmp/gpu.sock ) >/tmp/srv.log 2>&1 &
  pid=$!
  for _ in $(seq 1 100); do [ -S /tmp/gpu.sock ] && break; sleep 0.1; done
  echo "=== capsets=$caps pid=$pid socket=$([ -S /tmp/gpu.sock ] && echo yes || echo no)"
  head -n 1 /tmp/srv.log
  grep 'Max open files' /proc/$pid/limits 2>/dev/null || { echo "server exited early:"; cat /tmp/srv.log; }
  kill $pid 2>/dev/null; wait $pid 2>/dev/null
done
