#!/bin/sh
# Runs in dom0, detached: the arms on the final trees, one disposable at a time, after the regression rerun
cd /root/completion-20261212/RESUBMIT-CODE-builderv2 || exit 1
while ! grep -q ALL_REGRESS_R2_DONE regress-r2.out 2>/dev/null; do sleep 15; done
sh arms.sh unit "basetest2 fixed2 reverted2" > run-unit-final.log 2>&1; echo "UNIT_DONE=$?"
sh arms.sh e2e "stock fixed2 reverted2" > run-e2e-final.log 2>&1; echo "E2E_DONE=$?"
sh arms.sh regress "fixed2" > run-regress-fixed2.log 2>&1; echo "REGRESS_DONE=$?"
sh arms.sh build "fixed2" > run-build-fixed2.log 2>&1; echo "BUILD_DONE=$?"
sh arms.sh ci "basetest2 fixed2" > run-ci-final.log 2>&1; echo "CI_DONE=$?"
echo ALL_FINAL_DONE
