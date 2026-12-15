#!/bin/bash
set -u
cd /srv/e2e/u53
LOG=/srv/e2e/u53/gaps_pipeline.log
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

log "GAPS_PIPELINE_START"
gap gap-stock-utf8 --dvm e2e-exp-u53-dvm
gap gap-tb-patched-clean --dvm e2e-exp-u53-tb-dvm
gap gap-esr-patched-clean --dvm e2e-exp-u53-esr-dvm
step gap-swap-fedora-patched bash /srv/e2e/u53/run_dom0_script.sh swapf swap_fedora_dom0.sh patched
gap gap-patched-utf8 --dvm e2e-exp-u53-dvm
step gap-swap-fedora-stock bash /srv/e2e/u53/run_dom0_script.sh swapf swap_fedora_dom0.sh stock
gap gap-revert-utf8 --dvm e2e-exp-u53-dvm
log "GAPS_PIPELINE_DONE"
