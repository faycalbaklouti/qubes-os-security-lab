#!/bin/bash
# After arm 1 and the Fedora scenario on 1.1.0: the shipping tree's suite first (Fedora, then the Fedora
# scenario with longer waits, then Debian), the fix commit's own suite on Debian last.
. /root/proof/scripts/lib.sh
F=fedora-44-xfce; DB=debian-13-xfce; S=$D/scripts
step() { echo "$(date -u +%FT%TZ) START $*" >> $D/logs/PROGRESS; "$@" >> $D/logs/driver.out 2>&1; echo "$(date -u +%FT%TZ) END rc=$? $*" >> $D/logs/PROGRESS; }
step bash $S/cleanup-tests.sh
step bash $S/dom0-pkg.sh tests
step bash $S/tpl-install.sh $F tests 3-tests
step bash $S/tpl-install.sh $DB tests 3-tests
step bash $S/run-tests.sh $F 3-tests
step bash $S/scenario.sh $F tests errors
step bash $S/run-tests.sh $DB 3-tests

step bash $S/dom0-pkg.sh fix
step bash $S/tpl-install.sh $DB fix 2-fix
step bash $S/run-tests.sh $DB 2-fix

bash $S/state.sh > $D/logs/state-end.log 2>&1
echo "$(date -u +%FT%TZ) PROOF_DONE" >> $D/logs/PROGRESS
