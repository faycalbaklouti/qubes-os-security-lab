#!/bin/bash
# Same steps for both packages: run.sh <stock|pr>
cd /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e
V=$1
bash driver.sh $V start
bash driver.sh $V install
bash driver.sh $V boot boot1
bash driver.sh $V boot boot2
bash driver.sh $V replug
bash driver.sh $V run symlink-seal symlink-seal.sh
bash driver.sh $V run prep-tpms-symlink prep-tpms-symlink.sh
bash driver.sh $V boot boot3-tpms-symlink
bash driver.sh $V replug
bash driver.sh $V run undo-tpms-symlink undo-tpms-symlink.sh
bash driver.sh $V run prep-label prep-label.sh
bash driver.sh $V boot boot4-label
bash driver.sh $V replug
bash driver.sh $V run seal-old-cache seal-old-cache.sh
bash driver.sh $V run final-state phase-collect.sh
bash driver.sh $V stop
echo RUN-$V-DONE
