#!/bin/bash
L=/root/completion-20261212/EXP-U27
. $L/tools/lib.sh; . $L/tools/tests.sh; . $L/tools/tests2.sh
until grep -q "DONE t1_stale_blast e2e-u27-c1 3" $R/progress.log; do sleep 5; done
qvm-prefs e2e-u27-c1 netvm e2e-u27-fwa; restrict e2e-u27-c1; openfw e2e-u27-vc
$L/tools/run.sh t2_cycle pause e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
restrict e2e-u27-c1
$L/tools/run.sh t2_cycle pausetighten e2e-u27-fwa e2e-u27-c1
restrict e2e-u27-c1
$L/tools/run.sh t2_cycle kill e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$L/tools/run.sh t2_cycle shutdown e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$L/tools/run.sh t2_cycle panic e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
echo "$(date -u +%FT%TZ) DONE batch2" >> $R/progress.log
