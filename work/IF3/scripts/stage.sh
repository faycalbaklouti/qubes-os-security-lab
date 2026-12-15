#!/bin/bash
set -eu
W=/srv/e2e/if3/work; S=$W/stage
rm -rf $S; mkdir -p $S
P1=$S/proof/QubesOS__qubes-manager__issue-10996; P2=$S/proof/QubesOS__qubes-manager__issue-10433
mkdir -p $P1/shots $P1/logs $P1/patch $P1/scripts $P2/shots $P2/logs $P2/patch $P2/scripts $S/bundles $S/rpms $S/logs/dom0 $S/logs/unit $S/scripts
cp $W/shots/10996-before-0[1-5]-*.png $W/shots/10996-after-0[1-4]-*.png $P1/shots/
cp $W/shots/10996-regress-01-single-failure-dialog.png $W/shots/10996-regress-02-single-failure-closed.png $P1/shots/
cp $W/shots/10996-regress-03-normal-start-running.png $P1/shots/10996-regress-03-start-clicked.png
cp $W/shots/10996-regress-peek.png $P1/shots/10996-regress-04-running-shutdown-confirmation.png
cp $W/shots/10996-regress-04-normal-shutdown-halted.png $P1/shots/10996-regress-05-shut-down.png
cp $W/shots/10996-regress-05-settings-open.png $P1/shots/10996-regress-06-settings-open.png
cp $W/shots/10996-regress-06-rename-dialog.png $P1/shots/10996-regress-07-rename-dialog.png
cp $W/shots/10996-regress-07-rename-typed.png $P1/shots/10996-regress-08-rename-typed.png
cp $W/shots/10996-regress-08-renamed-settings-closed.png $P1/shots/10996-regress-09-renamed-settings-closed.png
cp $W/shots/10433-before-0[1-5]-*.png $W/shots/10433-after-0[1-4]-*.png $W/shots/10433-regress-0[1-4]-*.png $P2/shots/
cp $W/shots/index.txt $P1/logs/screenshot-times.txt; cp $W/shots/index.txt $P2/logs/screenshot-times.txt
D=$W/dom0-logs
cp $D/setup-10996.log $D/run-10996-before.log $D/10996-before-terminal.log $D/run-10996-after.log $D/10996-after-terminal.log $D/regress-10996.log $D/events.log $D/restore.log $P1/logs/
cp $D/run-10433-before.log $D/10433-before-terminal.log $D/run-10433-after.log $D/10433-after-terminal.log $D/regress-10433.log $D/events.log $D/restore.log $P2/logs/
cp $W/logs/baseline-main.log $W/logs/A-tests-only-on-main.log $W/logs/A-full-suite.log $W/logs/lint.log $W/logs/black-compare.log $W/logs/rpm-build.log $P1/logs/
cp $W/logs/baseline-main.log $W/logs/B-tests-only-on-main.log $W/logs/B-full-suite.log $W/logs/lint.log $W/logs/rpm-build.log $P2/logs/
cp $W/out/qubes-manager-10996-clear-threads.patch $P1/patch/; cp $W/out/qubes-manager-10433-name-dot.patch $P2/patch/
for P in $P1 $P2; do
  cp $W/ctr/Containerfile $W/in-ctr-test.sh $W/ci.sh $W/rpm-build.sh $W/rpm-all.sh $W/lint.sh $W/black-cmp.sh /srv/e2e/if3/shot.sh $D/u.sh $D/ev.sh $P/scripts/
done
cp /srv/e2e/if3/s8.sh /srv/e2e/if3/s1[1-9].sh /srv/e2e/if3/s2[0-2].sh /srv/e2e/if3/seq-10996-after.sh /srv/e2e/if3/seq-r[1-3]*.sh $P1/scripts/
cp /srv/e2e/if3/s1[6-9].sh /srv/e2e/if3/s2[0-1].sh /srv/e2e/if3/seq-b[1-4].sh /srv/e2e/if3/seq-restore.sh $P2/scripts/
cp $W/out/* $S/bundles/
cp $W/rpms/*.rpm $S/rpms/
cp $D/*.log $D/*.py $S/logs/dom0/ 2>/dev/null || true
cp $W/logs/*.log $S/logs/unit/
cp /srv/e2e/if3/*.sh $W/*.sh $W/ctr/Containerfile $S/scripts/ 2>/dev/null || true
rm -f $S/scripts/d0
( cd $S && find . -type f | sort | sed 's/^/  /' | head -200; du -sh . )
