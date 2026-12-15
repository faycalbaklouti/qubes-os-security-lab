#!/usr/bin/env bash
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE"
export WIN_QUBE=e2e-u33f-win STORAGE_QUBE=e2e-u33f-blk
NAME=$1; shift
mkdir -p logs
{
  echo "ARM_START $NAME host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  flock -w 3600 /root/e2e/LOCK bash -c "$*"
  echo "ARM_END $NAME rc=$? $(date -u +%FT%TZ)"
} >> logs/matrix.log 2>&1
