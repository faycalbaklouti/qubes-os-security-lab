#!/bin/bash
set -u
cd /srv/e2e/u53
LOG=/srv/e2e/u53/gaps2_pipeline.log
rm -f "$LOG"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$LOG"; }

step() {
  local name=$1
  shift
  log "STEP_START $name"
  "$@" > "/srv/e2e/u53/step-$name.log" 2>&1 < /dev/null
  local rc=$?
  log "STEP_END $name rc=$rc"
  tail -n 4 "/srv/e2e/u53/step-$name.log" | sed 's/^/    /' | tee -a "$LOG" > /dev/null
  return 0
}

gap() {
  local name=$1
  shift
  step "$name" python3 /srv/e2e/u53/u53_gaps.py "$name" "$@"
}

log "GAPS2_PIPELINE_START"
step gap2-swap-fedora-patched bash /srv/e2e/u53/run_dom0_script.sh swapf swap_fedora_dom0.sh patched
gap gap-patched-utf8 --dvm e2e-exp-u53-dvm
step gap2-swap-fedora-stock bash /srv/e2e/u53/run_dom0_script.sh swapf swap_fedora_dom0.sh stock
gap gap-revert-utf8 --dvm e2e-exp-u53-dvm
log "GAPS2_PIPELINE_DONE"
