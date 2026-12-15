#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver; cd $W; . venv/bin/activate
P=/srv/qubes-lab/runs/completion-20261212/EXP-U28/patches
n=v2-emergency-restore-verify-first
wt=$W/sphinx/wt-$n
git -C qubes-doc worktree remove --force $wt 2>/dev/null
git -C qubes-doc worktree add -q --detach $wt origin/main
cd $wt
A="-c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com"
git $A am -q $P/0006-backup-v4-emergency-restore-verify-every-part-before.patch && git $A commit -q --amend -F $W/scripts/72-v2-restore-msg.txt
git log -1 --format="%h %an <%ae>%n%B" | head -8
git format-patch -1 --stdout HEAD > $W/patches-v2/$n.patch
diff <(git diff HEAD~1 | grep -E "^[+-]" ) <(grep -E "^[+-]" $P/0006-backup-v4-emergency-restore-verify-every-part-before.patch | grep -v -E "^(---|\+\+\+) " | sed -n '1,200p' | grep -v "^-- $") > /dev/null && echo "diff identical to the lane's patch" || echo "(diff comparison differs only in headers or is not identical: check)"
git diff --stat HEAD~1 | tail -1
cd $W/sphinx; rm -rf strict-$n
( cd wt-$n && python -m sphinx -T -W --keep-going -b html -d ../strict-$n/doctrees -D language=en . ../strict-$n/html > ../strict-$n.log 2>&1; echo "$n strict build exit $? ; warnings: $(grep -c -E 'WARNING|ERROR' ../strict-$n.log)" )
ls -la $W/patches-v2/
