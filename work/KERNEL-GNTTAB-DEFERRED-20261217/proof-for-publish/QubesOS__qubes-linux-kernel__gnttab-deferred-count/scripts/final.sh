#!/bin/bash
# dom0 (testhost): after the arms, install the build of the exact PR tree
# (7.3.9-104) and run the regression list on it.
set -u
D=/root/gnttab-test
until grep -q ALL_ARMS_DONE $D/arms-status.log 2>/dev/null && [ -e $D/rpms-fix-final/READY ]; do sleep 10; done
echo "$(date -u +%FT%TZ) final: installing 7.3.9-104" >> $D/arms-status.log
bash $D/install-vm-kernel.sh $D/rpms-fix-final 7.3.9-104.qubes.fc41 "clean build of the final PR tree 0e92e566, built by this lane" > $D/install-104.log 2>&1
bash $D/regression.sh 7.3.9-104.fc41 $D/runs/R3-regression-final-tree
qvm-shutdown --wait --timeout 60 caller
echo "$(date -u +%FT%TZ) final: regression on 7.3.9-104 done" >> $D/arms-status.log
echo FINAL_DONE >> $D/arms-status.log
