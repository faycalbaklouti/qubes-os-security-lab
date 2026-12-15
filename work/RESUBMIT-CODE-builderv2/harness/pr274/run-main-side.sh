#!/bin/sh
# Runs in dom0, detached: the arms whose trees the council can't change (main plus the test, stock main)
cd /root/completion-20261212/RESUBMIT-CODE-builderv2 || exit 1
sh arms.sh ci basetest > run-ci-basetest.log 2>&1; echo "CI_DONE=$?"
sh arms.sh e2e stock > run-e2e-stock.log 2>&1; echo "E2E_DONE=$?"
sh arms.sh regress stock > run-regress-stock.log 2>&1; echo "REGRESS_DONE=$?"
echo ALL_MAIN_SIDE_DONE
