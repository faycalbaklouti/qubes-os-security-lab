#!/bin/bash
# After proof.sh: the scenarios on the shipped package again, now with the -t 60 check at 130 s.
# The earlier runs (check at 70 s, too early: the service adds keys one runuser call at a time
# during boot) are kept in logs/earlier-70s/.
. /root/proof/scripts/lib.sh
S=$D/scripts
step() { echo "$(date -u +%FT%TZ) START $*" >> $D/logs/PROGRESS; "$@" >> $D/logs/driver.out 2>&1; echo "$(date -u +%FT%TZ) END rc=$? $*" >> $D/logs/PROGRESS; }
mkdir -p $D/logs/earlier-70s
mv $D/logs/scenario-fedora-44-xfce-stock.log $D/logs/scenario-debian-13-xfce-stock.log $D/logs/earlier-70s/
# The last arm of proof.sh (4-stock-again) left the shipped 1.1.0 in both templates.
step bash $S/scenario.sh fedora-44-xfce stock errors
step bash $S/scenario.sh debian-13-xfce stock errors
bash $S/state.sh > $D/logs/state-end2.log 2>&1
echo "$(date -u +%FT%TZ) PROOF_EXTRA_DONE" >> $D/logs/PROGRESS
