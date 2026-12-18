#!/bin/bash
set -u
E=/srv/e2e/REV-1046-BEN-20261218
A=/srv/qubes-lab/runs/completion-20261212/REV-1046-BEN-20261218
ps -eo pid,args | grep "[q]emu-system" | grep -o -- "-name [^ ]*"
if ps -eo args | grep "[q]emu-system" | grep -q -- "-name qubes-r4[34] "; then echo "LAB STILL RUNNING"; exit 1; fi
test -f $A/results/lab-r43/restart-pr-b-n116.json && test -f $A/results/lab-r43/inproc-pr-b-n116.json && test -d $A/results/lab-r43/checks-pr-b-n116 || { echo "RESULTS INCOMPLETE"; exit 1; }
mkdir -p $A/results/lab-r43/setup-screens
cp $E/r43/shots/setup-3.png $E/r43/shots/setup-9.png $A/results/lab-r43/setup-screens/ 2>/dev/null
du -sh $E
rm -rf "$E"
ls -d $E 2>/dev/null || echo "LAB DIR REMOVED"
ls /srv/e2e/ ; ls /srv/e2e/p855/ | grep IN-USE
df -h /srv | tail -1
