#!/bin/bash
# final patch set on qubes-doc main: applies in sequence, strict Sphinx build (warnings are errors, as on Read the Docs)
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver; cd $W; . venv/bin/activate
L=/srv/qubes-lab/runs/completion-20261212/EXP-U28/patches
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
git -C qubes-doc fetch -q origin; echo "qubes-doc origin/main: $(git -C qubes-doc rev-parse origin/main) $(git -C qubes-doc log -1 --format=%cI origin/main)"
wt=$W/sphinx/wt-final
git -C qubes-doc worktree remove --force $wt 2>/dev/null; git -C qubes-doc worktree add -q --detach $wt origin/main
cd $wt
for p in $L/0001-firewall-limit-the-qubes.ConnectTCP-examples-to-the-.patch $W/patches-v2/v2-emergency-restore-verify-first.patch $W/patches-v2/v2-restore-old-templates.patch $L/0002-rpc-policy-show-the-example-in-the-R4.1-policy-forma.patch $W/patches-v2/v2-firewall-settings-note.patch $W/patches-v2/v2-verify-iso-validity.patch; do
  git -c user.name=verifier -c user.email=verifier@invalid am -q $p && echo "applied: $(basename $p)" || { echo "FAILED to apply $(basename $p)"; git am --abort; }
done
git log --format="%h %an %s" origin/main..HEAD | cat
git diff --stat origin/main..HEAD | cat
cd $W/sphinx; rm -rf strict-final
( cd wt-final && python -m sphinx -T -W --keep-going -b html -d ../strict-final/doctrees -D language=en . ../strict-final/html > ../strict-final.log 2>&1; echo "final set strict build exit $? ; warnings: $(grep -c -E 'WARNING|ERROR' ../strict-final.log)"; tail -2 ../strict-final.log )
pip list 2>/dev/null | grep -i -E "^(sphinx|docutils) "; python3 --version
echo "[[FINAL-BUILD-END $(date -u +%FT%TZ)]]"
