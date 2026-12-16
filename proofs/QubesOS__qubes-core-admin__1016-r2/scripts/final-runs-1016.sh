#!/bin/bash
set -u
S=<workdir>
cd $S/wt/c1016 && git fetch -q ../new1016 fix/getdate-timeout-and-singleflight && git reset -q --hard FETCH_HEAD && echo "c1016 at $(git rev-parse HEAD) tree $(git rev-parse 'HEAD^{tree}')"
bash $S/scripts/arms-1016b.sh > $S/PR-1016/logs/unit-arms-final.txt 2>&1; tail -1 $S/PR-1016/logs/unit-arms-final.txt
bash $S/scripts/lint-b.sh c1016; cp $S/logs/lint/lint-c1016.txt $S/PR-1016/logs/lint-final.txt
bash $S/scripts/full-tests-b.sh c1016
cd $S/logs/full-b && diff cmain.fails c1016.fails > /dev/null; echo "fails-diff rc=$?"
echo FINAL-RUNS-DONE
