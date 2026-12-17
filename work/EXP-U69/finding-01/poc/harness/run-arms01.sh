#!/bin/bash
cd /srv/e2e/EXP-U69/lab2
bash mkvm.sh > /srv/e2e/EXP-U69/logs/mkvm3.log 2>&1 || { echo "mkvm failed"; tail -20 /srv/e2e/EXP-U69/logs/mkvm3.log; exit 1; }
grep MKVM_DONE /srv/e2e/EXP-U69/logs/mkvm3.log
L=/srv/qubes-lab/runs/completion-20261212/EXP-U69/finding-01/poc/logs
for spec in "arm1-widen300 widen 300 30 25" "arm2-fixwiden300 fixwiden 300 30 25" "arm3-widen300-again widen 300 30 25" "arm0-stock stock 0 30 25"; do
	set -- $spec
	rm -rf $L/$1
	echo "=== $(date -u +%FT%TZ) start $1"
	bash run-lab.sh finding-01 $1 zc-race.sh $1 $2 $3 $4 $5 | tail -6
done
echo ALL_ARMS01_DONE
