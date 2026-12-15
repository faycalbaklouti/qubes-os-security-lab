#!/bin/bash
# EXP-U32 (runs on the lab host): run the given step commands one after another and log them; ends with PHASE_DONE.
# Usage: phase.sh <name> '<step command>' ...    (steps run from /srv/e2e/u32, output in logs/phase-<name>.log)
set -u
NAME=${1:?name}; shift
cd /srv/e2e/u32
exec > "logs/phase-$NAME.log" 2>&1
echo "PHASE_START $NAME $(date -u +%FT%TZ) host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
for step in "$@"; do
  echo "PHASE_STEP $(date -u +%FT%TZ) $step"
  bash -c "$step"
  echo "PHASE_STEP_EXIT $? $(date -u +%FT%TZ)"
done
echo "PHASE_DONE $NAME $(date -u +%FT%TZ)"
