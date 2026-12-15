#!/bin/bash
# After proof-extra.sh: the two new tests of the final commit 527089fb (tree d63c4ac4), on the build of that
# commit and on the shipped package. Since the tested commit fd31f51 only the last assertion of test_090
# changed (it now shows the stderr of ssh-add); src/ is the same in both commits.
. /root/proof/scripts/lib.sh
S=$D/scripts
F=fedora-44-xfce; DB=debian-13-xfce
NEW="test_080_agent_applies_add_options test_090_cli_reload_fails_on_unreadable_options"
step() { echo "$(date -u +%FT%TZ) START $*" >> $D/logs/PROGRESS; "$@" >> $D/logs/driver.out 2>&1; echo "$(date -u +%FT%TZ) END rc=$? $*" >> $D/logs/PROGRESS; }
{
hdr "dom0: the test package built from the final commit"
cd $D/pkgs && sha256sum -c SHA256SUMS
rpm -Uvh --force qubes-split-ssh-dom0-1.1.0-1.final.fc41.noarch.rpm 2>&1 | tail -1
rpm -q qubes-split-ssh-dom0; rpm -V qubes-split-ssh-dom0 && echo "rpm -V clean"
sha256sum /usr/lib/python3.13/site-packages/splitssh/tests.py
grep -n '"The agent has no identities", out' /usr/lib/python3.13/site-packages/splitssh/tests.py
} > $D/logs/install-dom0-final.log 2>&1
step bash $S/tpl-install.sh $F final 5-final
step bash $S/tpl-install.sh $DB final 5-final
step bash $S/run-tests.sh $F 5-final $NEW
step bash $S/run-tests.sh $DB 5-final $NEW
step bash $S/tpl-install.sh $F stock 6-stock-final-tests
step bash $S/tpl-install.sh $DB stock 6-stock-final-tests
step bash $S/run-tests.sh $F 6-stock-final-tests $NEW
step bash $S/run-tests.sh $DB 6-stock-final-tests $NEW
bash $S/state.sh > $D/logs/state-end3.log 2>&1
echo "$(date -u +%FT%TZ) PROOF_FINAL_DONE" >> $D/logs/PROGRESS
