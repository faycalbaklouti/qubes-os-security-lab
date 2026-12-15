#!/bin/bash
set -u
cd /srv/e2e/u53
LOG=/srv/e2e/u53/pipeline.log
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$LOG"; }

step() {
  local name=$1
  shift
  log "STEP_START $name"
  "$@" > "/srv/e2e/u53/step-$name.log" 2>&1 < /dev/null
  local rc=$?
  log "STEP_END $name rc=$rc"
  tail -n 3 "/srv/e2e/u53/step-$name.log" | sed 's/^/    /' | tee -a "$LOG" > /dev/null
  return 0
}

phase() {
  local name=$1
  shift
  step "$name" python3 /srv/e2e/u53/u53_e2e.py "$name" "$@"
}

log "PIPELINE_START waiting for principal-tb-stock"
while kill -0 "$(cat bg-principal-tb-stock.pid)" 2>/dev/null; do sleep 10; done
log "principal-tb-stock finished: $(tail -n 1 bg-principal-tb-stock.log)"

phase principal-esr-stock --dvm e2e-exp-u53-esr-dvm
step swap-fedora-patched bash /srv/e2e/u53/run_dom0_script.sh swapf swap_fedora_dom0.sh patched
phase patched-ascii --dvm e2e-exp-u53-dvm
phase patched-utf8 --dvm e2e-exp-u53-dvm
step tbpkg-patched bash /srv/e2e/u53/run_dom0_script.sh tbpkg tb_pkg_dom0.sh patched
phase principal-tb-patched --dvm e2e-exp-u53-tb-dvm
step swap-esr-patched bash /srv/e2e/u53/run_dom0_script.sh swape swap_esr_dom0.sh patched
phase principal-esr-patched --dvm e2e-exp-u53-esr-dvm
step swap-fedora-stock bash /srv/e2e/u53/run_dom0_script.sh swapf swap_fedora_dom0.sh stock
phase revert-utf8 --dvm e2e-exp-u53-dvm
log "PIPELINE_DONE"
