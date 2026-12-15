#!/bin/bash
# The whole proof run, in order; progress in /root/proof/logs/PROGRESS.
. /root/proof/scripts/lib.sh
F=fedora-44-xfce; DB=debian-13-xfce; S=$D/scripts
NEW="test_080_agent_applies_add_options test_090_cli_reload_fails_on_unreadable_options"
step() { echo "$(date -u +%FT%TZ) START $*" >> $D/logs/PROGRESS; "$@" >> $D/logs/driver.out 2>&1; echo "$(date -u +%FT%TZ) END rc=$? $*" >> $D/logs/PROGRESS; }
bash $S/state.sh > $D/logs/state-start.log 2>&1

step bash $S/tpl-install.sh $F stock 1-stock
step bash $S/tpl-install.sh $DB stock 1-stock
step bash $S/run-tests.sh $F 1-stock
step bash $S/run-tests.sh $DB 1-stock
step bash $S/scenario.sh $F stock errors
step bash $S/scenario.sh $DB stock

step bash $S/tpl-install.sh $F eonly 2-eonly
step bash $S/tpl-install.sh $DB eonly 2-eonly
step bash $S/run-tests.sh $F 2-eonly $NEW
step bash $S/run-tests.sh $DB 2-eonly $NEW
step bash $S/scenario.sh $F eonly

step bash $S/tpl-install.sh $F fix 3-fix
step bash $S/tpl-install.sh $DB fix 3-fix
step bash $S/run-tests.sh $F 3-fix
step bash $S/run-tests.sh $DB 3-fix
step bash $S/scenario.sh $F fix errors
step bash $S/scenario.sh $DB fix errors

step bash $S/tpl-install.sh $F stock 4-stock-again
step bash $S/tpl-install.sh $DB stock 4-stock-again
step bash $S/run-tests.sh $F 4-stock-again $NEW
step bash $S/run-tests.sh $DB 4-stock-again $NEW

bash $S/state.sh > $D/logs/state-end.log 2>&1
echo "$(date -u +%FT%TZ) PROOF_DONE" >> $D/logs/PROGRESS
