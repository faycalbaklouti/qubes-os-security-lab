#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
T=/srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube
O=$R/RESUBMIT-CODE-mgmt-salt/records/prev-proof
mkdir -p $O
cp -r $T/scripts $O/ ; cp $T/build-rpms.sh $O/ ; cp $T/logs/all.log $T/logs/after.log $T/logs/lab-boot.log $T/logs/lab-settings.log $T/logs/setup.log $T/logs/restore.log $T/logs/build-info.txt $T/logs/pylint-compare.txt $O/ 2>&1
cp $R/EXP-U17-REV2/SUMMARY.md $O/EXP-U17-REV2-SUMMARY.md
ls -la $R/EXP-U17-REV2/rpms $R/EXP-U17-REV2/work | head -30
tar czf $O.tgz -C $R/RESUBMIT-CODE-mgmt-salt/records prev-proof && ls -la $O.tgz
