#!/bin/bash
# R1-254-REWORK: all phases in order, in the lab dom0, each into its own log:
# stock 4.3.26 -> main -> bd41250 (R1's held revision) -> rework -> main again -> bd41250 again
W=/root/completion-20261212/R1-254-REWORK
cd "$W" || exit 1
phase() {  # label, then the commands of the phase
    local label=$1; shift
    echo "$(date -u +%FT%TZ) start $label" >> logs/PROGRESS
    "$@"
    echo "$(date -u +%FT%TZ) end $label" >> logs/PROGRESS
}
phase stock-fake bash -c "bash e2e-v2.sh stock fake > logs/e2e-stock-fake.log 2>&1"
phase main bash -c "bash install-build.sh main > logs/install-main.log 2>&1 &&
    bash e2e-v2.sh main fake > logs/e2e-main-fake.log 2>&1;
    bash e2e-v2.sh main real > logs/e2e-main-real.log 2>&1"
phase bd41250 bash -c "bash install-build.sh bd41250 > logs/install-bd41250.log 2>&1 &&
    bash e2e-v2.sh bd41250 fake > logs/e2e-bd41250-fake.log 2>&1"
phase rework bash -c "bash install-build.sh rework > logs/install-rework.log 2>&1 &&
    bash e2e-v2.sh rework fake > logs/e2e-rework-fake.log 2>&1;
    bash e2e-v2.sh rework real > logs/e2e-rework-real.log 2>&1"
phase main-again bash -c "bash install-build.sh main > logs/install-main-again.log 2>&1 &&
    bash e2e-v2.sh main-again fake > logs/e2e-main-again-fake.log 2>&1"
phase bd41250-again bash -c "bash install-build.sh bd41250 > logs/install-bd41250-again.log 2>&1 &&
    bash e2e-v2.sh bd41250-again fake > logs/e2e-bd41250-again-fake.log 2>&1"
echo "$(date -u +%FT%TZ) ALLDONE" >> logs/PROGRESS
