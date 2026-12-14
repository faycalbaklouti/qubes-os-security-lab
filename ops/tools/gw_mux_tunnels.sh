#!/bin/bash
set -u
HOST=${1:-aws2}
PORTS=${2:-4011 4012 4013 4014}
LOCAL_PORT=${3:-4002}
PIDS=()
cleanup() {
  for p in "${PIDS[@]}"; do
    kill "$p" 2>/dev/null || true
  done
  wait 2>/dev/null || true
}
trap cleanup EXIT INT TERM
for rport in $PORTS; do
  (
    while true; do
      ssh -N -o BatchMode=yes -o ExitOnForwardFailure=yes -o ServerAliveInterval=15 -o ServerAliveCountMax=3 \
        -o ControlMaster=no -o ControlPath=none -o TCPKeepAlive=yes \
        -R "127.0.0.1:${rport}:127.0.0.1:${LOCAL_PORT}" "$HOST" 2>/dev/null
      rc=$?
      echo "MUX-TUNNEL-DOWN host=$HOST rport=$rport $(date -u +%FT%TZ) rc=$rc"
      sleep 3
    done
  ) &
  PIDS+=($!)
done
wait
