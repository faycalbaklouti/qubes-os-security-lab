#!/bin/bash
# run 1 (runs on the lab host): run the given step commands one after another and log them; ends with PHASE_DONE.
# Usage: phase.sh <name> '<step command>' ...    (steps run from /lab, output in logs/phase-<name>.log)
set -u
NAME=${1:?name}; shift
cd /lab
exec > "logs/phase-$NAME.log" 2>&1
echo "PHASE_START $NAME $(date -u +%FT%TZ) host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
for step in "$@"; do
  critical=0
  case "$step" in '!'*) critical=1; step=${step#!} ;; esac
  echo "PHASE_STEP $(date -u +%FT%TZ) $step"
  bash -c "$step"
  rc=$?
  echo "PHASE_STEP_EXIT $rc $(date -u +%FT%TZ)"
  if [ "$critical" = 1 ] && [ "$rc" -ne 0 ]; then
    echo "PHASE_ABORT $NAME $(date -u +%FT%TZ) (critical step failed)"
    exit 1
  fi
done
echo "PHASE_DONE $NAME $(date -u +%FT%TZ)"
