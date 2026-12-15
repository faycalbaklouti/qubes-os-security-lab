#!/bin/bash
# Strict Sphinx build (warnings are errors, as .readthedocs.yaml sets fail_on_warning) of main and of both branches.
set -u
L=/srv/qubes-lab/runs/completion-20261212/JQ-EXP-U28-DOC; cd $L
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
[ -x venv/bin/python3 ] || python3 -m venv venv
. venv/bin/activate
pip install -q -r qubes-doc/requirements.txt > logs/21-pip.txt 2>&1; echo "pip install rc=$?"
python3 --version; python3 -m sphinx --version; python3 -m pip list 2>/dev/null | grep -i -E "^(sphinx|docutils|sphinx-rtd-theme|sphinx-needs) "
for b in origin/main doc-connecttcp-port doc-emergency-restore-verify; do
  n=$(echo $b | tr / -); wt=$L/sphinx/wt-$n; out=$L/sphinx/out-$n
  rm -rf $out; mkdir -p $L/sphinx
  git -C qubes-doc worktree remove --force $wt 2>/dev/null
  git -C qubes-doc worktree add -q --detach $wt $b || { echo "worktree add failed for $b"; continue; }
  cd $wt || { echo "cd failed for $wt"; continue; }
  python3 -m sphinx -T -W --keep-going -b html -d $out/doctrees -D language=en . $out/html > $L/sphinx/build-$n.log 2>&1
  rc=$?
  echo "$b ($(git rev-parse --short HEAD)): sphinx -W exit $rc, WARNING/ERROR lines: $(grep -c -E 'WARNING|ERROR' $L/sphinx/build-$n.log), pages: $(find $out/html -name '*.html' | wc -l)"
  tail -1 $L/sphinx/build-$n.log
  cd $L
done
echo "[[BUILD-END $(date -u +%FT%TZ)]]"
