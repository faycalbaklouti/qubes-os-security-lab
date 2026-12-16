#!/bin/bash
# The whole run, in order; progress in /root/proof/logs/PROGRESS.
# Arms: 1 shipped 1.1.0 (base), 2 build of the fix commit with its own 8 tests,
# 3 build of the tests commit with all 11 tests, 4 shipped 1.1.0 again with the new tests (revert).
. /root/proof/scripts/lib.sh
F=fedora-44-xfce; DB=debian-13-xfce; S=$D/scripts
NEW="test_080_agent_applies_add_options test_090_cli_reload_fails_on_unreadable_options test_100_agent_fails_on_unreadable_options"
step() { echo "$(date -u +%FT%TZ) START $*" >> $D/logs/PROGRESS; "$@" >> $D/logs/driver.out 2>&1; echo "$(date -u +%FT%TZ) END rc=$? $*" >> $D/logs/PROGRESS; }
bash $S/state.sh > $D/logs/state-start.log 2>&1
step bash $S/setup.sh

step bash $S/dom0-pkg.sh tests
step bash $S/tpl-install.sh $F stock 1-stock
step bash $S/tpl-install.sh $DB stock 1-stock
step bash $S/run-tests.sh $F 1-stock
step bash $S/run-tests.sh $DB 1-stock
step bash $S/scenario.sh $F stock errors

step bash $S/dom0-pkg.sh fix
step bash $S/tpl-install.sh $F fix 2-fix
step bash $S/tpl-install.sh $DB fix 2-fix
step bash $S/run-tests.sh $F 2-fix
step bash $S/run-tests.sh $DB 2-fix

step bash $S/dom0-pkg.sh tests
step bash $S/tpl-install.sh $F tests 3-tests
step bash $S/tpl-install.sh $DB tests 3-tests
step bash $S/run-tests.sh $F 3-tests
step bash $S/run-tests.sh $DB 3-tests
step bash $S/scenario.sh $F tests errors
step bash $S/scenario.sh $DB tests errors

step bash $S/tpl-install.sh $F stock 4-stock-again
step bash $S/tpl-install.sh $DB stock 4-stock-again
step bash $S/run-tests.sh $F 4-stock-again $NEW
step bash $S/run-tests.sh $DB 4-stock-again $NEW

bash $S/state.sh > $D/logs/state-end.log 2>&1
echo "$(date -u +%FT%TZ) PROOF_DONE" >> $D/logs/PROGRESS
