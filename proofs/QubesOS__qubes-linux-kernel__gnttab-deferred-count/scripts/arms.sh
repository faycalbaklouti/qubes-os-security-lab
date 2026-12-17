#!/bin/bash
# dom0 (testhost): the formal diagnostic arms, the panic demos and the
# regression checks, one after another.
set -u
D=/root/gnttab-test
R=$D/runs
S=$D/arms-status.log
log() { echo "$(date -u +%FT%TZ) $*" >> "$S"; }
until grep -q ARM_DONE $R/A2-diag-fixed-100ms/run.log 2>/dev/null; do sleep 5; done
log "A2 done"

arm() {
    local name=$1 k=$2
    log "$name start ($k)"
    SRC=caller bash $D/diag-arm.sh "$k" 20000 600 2 "$R/$name-src" &
    SRC=caller-b bash $D/diag-arm.sh "$k" 20000 600 2 "$R/$name-src2" &
    if [ -n "${3:-}" ]; then
        SRC=caller-d bash $D/panic-demo.sh "$3" 20000 600 2 "$R/$4" &
    fi
    wait
    log "$name done: $(grep -h 'gnttab WARN lines' $R/$name-src/run.log $R/$name-src2/run.log | tr '\n' ' ')"
}
arm B1-diag-stock 7.3.9-101.fc41 7.3.9-101.fc41 P1-panic-diag-stock
arm B2-diag-fixed 7.3.9-103.fc41 7.3.9-103.fc41 P2-panic-diag-fixed
arm B3-diag-stock-again 7.3.9-101.fc41
for q in caller-b caller-d; do qvm-shutdown --wait --timeout 60 $q; done
log "regression base start"
bash $D/regression.sh 7.3.9-1.fc41 $R/R1-regression-base
log "regression base done"
log "regression fix start"
bash $D/regression.sh 7.3.9-102.fc41 $R/R2-regression-fix
log "regression fix done"
log ALL_ARMS_DONE
