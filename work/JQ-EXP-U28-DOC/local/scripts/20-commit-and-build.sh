#!/bin/bash
# Commit the two qubes-doc changes on fresh branches from main and build the docs the way Read the Docs does (Sphinx, warnings are errors).
set -u
L=/srv/qubes-lab/runs/completion-20261212/JQ-EXP-U28-DOC; V=/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver
cd $L
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
[ -d qubes-doc ] || git clone -q $V/qubes-doc qubes-doc
cd qubes-doc
git remote set-url origin https://github.com/QubesOS/qubes-doc.git
git fetch -q origin main && echo "origin/main: $(git rev-parse origin/main)"
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
mkdir -p $L/patches
git checkout -q -B doc-connecttcp-port origin/main
cp $L/planned/firewall.rst user/security-in-qubes/firewall.rst
git commit -q -a -F $L/planned/doc-connecttcp-port.msg
echo "doc-connecttcp-port: commit $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree})"; git diff --stat origin/main..HEAD | cat
git format-patch -q -1 -o $L/patches/connecttcp HEAD
git checkout -q -B doc-emergency-restore-verify origin/main
cp $L/planned/backup-emergency-restore-v4.rst user/how-to-guides/backup-emergency-restore-v4.rst
git commit -q -a -F $L/planned/doc-emergency-restore-verify.msg
echo "doc-emergency-restore-verify: commit $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree})"; git diff --stat origin/main..HEAD | cat
git format-patch -q -1 -o $L/patches/emergency-restore HEAD
git checkout -q --detach origin/main
. $V/venv/bin/activate
python3 --version; pip list 2>/dev/null | grep -i -E "^(sphinx|docutils) "
for b in origin/main doc-connecttcp-port doc-emergency-restore-verify; do
  n=$(echo $b | tr / -); wt=$L/sphinx/wt-$n; rm -rf $L/sphinx/out-$n; mkdir -p $L/sphinx
  git worktree remove --force $wt 2>/dev/null; git worktree add -q --detach $wt $b
  ( cd $wt && python -m sphinx -T -W --keep-going -b html -d $L/sphinx/out-$n/doctrees -D language=en . $L/sphinx/out-$n/html > $L/sphinx/build-$n.log 2>&1; echo "$b ($(git -C $wt rev-parse --short HEAD)): sphinx -W exit $?, WARNING/ERROR lines: $(grep -c -E 'WARNING|ERROR' $L/sphinx/build-$n.log)"; tail -1 $L/sphinx/build-$n.log )
done
echo "[[BUILD-END $(date -u +%FT%TZ)]]"
