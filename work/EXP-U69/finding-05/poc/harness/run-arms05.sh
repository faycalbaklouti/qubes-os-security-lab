#!/bin/bash
cd /srv/e2e/EXP-U69/lab2
bash mkvm.sh > /srv/e2e/EXP-U69/logs/mkvm5.log 2>&1 || { echo "mkvm failed"; tail -20 /srv/e2e/EXP-U69/logs/mkvm5.log; exit 1; }
grep MKVM_DONE /srv/e2e/EXP-U69/logs/mkvm5.log
L=/srv/qubes-lab/runs/completion-20261212/EXP-U69/finding-05/poc/logs
for spec in "arm1-stock stock" "arm2-fix05 fix05" "arm3-stock-again stock"; do
	set -- $spec
	rm -rf $L/$1
	echo "=== $(date -u +%FT%TZ) start $1"
	bash run-lab.sh finding-05 $1 badtx-test.sh $1 $2 | tail -16
done
echo ALL_ARMS05_DONE
