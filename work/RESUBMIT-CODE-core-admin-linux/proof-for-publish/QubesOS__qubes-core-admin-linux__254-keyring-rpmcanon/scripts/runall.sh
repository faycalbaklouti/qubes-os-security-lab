#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: all phases in order, in the lab dom0, each into its own log:
# stock 4.3.26 -> main -> #254 head -> the revision -> main again
W=/root/completion-20261212/RESUBMIT-CODE-core-admin-linux
cd "$W" || exit 1
phase() {
    local label=$1; shift
    echo "$(date -u +%FT%TZ) start $label" >> logs/PROGRESS
    "$@"
    echo "$(date -u +%FT%TZ) end $label" >> logs/PROGRESS
}
phase stock-fake bash -c "bash e2e-v3.sh stock fake > logs/e2e-stock-fake.log 2>&1"
phase main bash -c "bash install-build.sh main > logs/install-main.log 2>&1 &&
    bash e2e-v3.sh main fake > logs/e2e-main-fake.log 2>&1;
    bash e2e-v3.sh main real > logs/e2e-main-real.log 2>&1"
phase prhead bash -c "bash install-build.sh prhead > logs/install-prhead.log 2>&1 &&
    bash e2e-v3.sh prhead fake > logs/e2e-prhead-fake.log 2>&1"
phase new bash -c "bash install-build.sh new > logs/install-new.log 2>&1 &&
    bash e2e-v3.sh new fake > logs/e2e-new-fake.log 2>&1;
    bash e2e-v3.sh new real > logs/e2e-new-real.log 2>&1"
phase main-again bash -c "bash install-build.sh main > logs/install-main-again.log 2>&1 &&
    bash e2e-v3.sh main-again fake > logs/e2e-main-again-fake.log 2>&1"
echo "$(date -u +%FT%TZ) ALLDONE" >> logs/PROGRESS
