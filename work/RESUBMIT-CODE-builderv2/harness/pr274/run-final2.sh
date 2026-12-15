#!/bin/sh
# Runs in dom0, detached: the arms on the final trees, one disposable at a time, removing leftover disposables between arms
cd /root/completion-20261212/RESUBMIT-CODE-builderv2 || exit 1
clean() {
    for d in $(qvm-ls --raw-data --fields name,tags | grep disp-created-by-work-qubesos | cut -d'|' -f1); do qvm-kill "$d" 2>/dev/null; qvm-remove -f "$d" >/dev/null 2>&1; echo "removed leftover $d after $1"; done
    echo "free memory after $1: $(xl info free_memory)"
}
sh arms.sh unit "basetest3 fixed3 nohandler3" > run-unit-final3.log 2>&1; echo "UNIT3_DONE=$?"; clean unit
sh arms.sh build "fixed3" > run-build-fixed3.log 2>&1; echo "BUILD3_DONE=$?"; clean build
sh arms.sh ci "basetest3 fixed3" > run-ci-final3.log 2>&1; echo "CI3_DONE=$?"; clean ci
echo ALL_FINAL3_DONE
