#!/bin/bash
set -u
L=/srv/lanes/RESUBMIT-CODE-doc
python --version
git config --global --add safe.directory '*'
python -m pip install --exists-action=w --no-cache-dir -r $L/qubes-doc/requirements.txt > $L/logs/ci-pip.txt 2>&1; echo "pip install exit $?"
python -m sphinx --version
for n in "$@"; do
  wt=$L/sphinx/wt-$n; out=$L/sphinx/out-$n
  rm -rf $out
  cd $wt || { echo "$n: no worktree"; continue; }
  python -m sphinx -T -W --keep-going -b html -d $out/doctrees -D language=en . $out/html > $L/logs/ci-build-$n.txt 2>&1
  rc=$?
  echo "$n ($(git rev-parse --short HEAD), tree $(git rev-parse --short 'HEAD^{tree}')): sphinx -W exit $rc, WARNING/ERROR lines: $(grep -c -E 'WARNING|ERROR' $L/logs/ci-build-$n.txt), html pages: $(find $out/html -name '*.html' | wc -l)"
  tail -2 $L/logs/ci-build-$n.txt | head -1
done
