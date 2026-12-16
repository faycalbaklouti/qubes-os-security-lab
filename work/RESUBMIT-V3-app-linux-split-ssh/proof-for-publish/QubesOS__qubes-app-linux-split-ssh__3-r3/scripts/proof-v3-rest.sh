#!/bin/bash
# The rest of the run after the full Fedora suite on the shipped package, shortened to fit the lab:
# the revert arm is the shipped package again, so arm 1 stands for it; Debian runs the fix commit's own suite.
. /root/proof/scripts/lib.sh
F=fedora-44-xfce; DB=debian-13-xfce; S=$D/scripts
NEW="test_080_agent_applies_add_options test_090_cli_reload_fails_on_unreadable_options test_100_agent_fails_on_unreadable_options"
step() { echo "$(date -u +%FT%TZ) START $*" >> $D/logs/PROGRESS; "$@" >> $D/logs/driver.out 2>&1; echo "$(date -u +%FT%TZ) END rc=$? $*" >> $D/logs/PROGRESS; }
step bash $S/cleanup-tests.sh
step bash $S/run-tests.sh $DB 1-stock $NEW
step bash $S/scenario.sh $F stock errors

step bash $S/dom0-pkg.sh fix
step bash $S/tpl-install.sh $DB fix 2-fix
step bash $S/run-tests.sh $DB 2-fix

step bash $S/dom0-pkg.sh tests
step bash $S/tpl-install.sh $F tests 3-tests
step bash $S/tpl-install.sh $DB tests 3-tests
step bash $S/run-tests.sh $F 3-tests
step bash $S/run-tests.sh $DB 3-tests
step bash $S/scenario.sh $F tests errors

bash $S/state.sh > $D/logs/state-end.log 2>&1
echo "$(date -u +%FT%TZ) PROOF_DONE" >> $D/logs/PROGRESS
