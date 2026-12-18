#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
for d in FINDINGS-INPUT-DIV-20261218 ARCH-XORG26-20261218 FORUM-TB-FREEZE-20261218-ver; do echo "=================== $d"; ls $R/$d | head -30; echo "----- SUMMARY head"; head -c 6000 $R/$d/SUMMARY.md; echo; done
echo "=================== coverage page writer"
cd /srv/qubes-lab/tracker && git show --stat --format='%h %cI %s%n%b' a3b2a6ec8 | head -20
grep -l -s 'coverage-status-2026-12-18' $R/*/SUMMARY.md 2>/dev/null | head
ls -d $R/COVERAGE* $R/*COVERAGE* 2>/dev/null | head
