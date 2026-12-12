#!/bin/bash
# Full PR flow, same steps as the stock run.
cd /srv/qubes-lab/runs/completion-20261212/P-fix-prs/aemvm
V=pr
bash driver.sh stock stop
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
bash driver.sh $V run final-state phase-collect.sh
echo RUN-PR-DONE
