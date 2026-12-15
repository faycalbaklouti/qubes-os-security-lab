#!/bin/bash
set -u
exec 2>&1
LABEL=$1
OUT=/out
head -2 /etc/os-release
cp -a /src /root/src && cd /root/src
git config --global --add safe.directory '*'
echo "tree $LABEL: commit $(git log -1 --format='%H %s'), tree $(git rev-parse 'HEAD^{tree}'), status [$(git status --short | tr '\n' ' ')]"
echo "$(black --version | head -1) | $(pylint-3 --version | tr '\n' ' ')"
black -l80 -v --diff --color --check --extend-exclude artifacts/ qrexec > $OUT/black-$LABEL.log 2>&1
echo "black -l80 -v --diff --color --check --extend-exclude artifacts/ qrexec ($LABEL): exit code $?, $(tail -n 1 $OUT/black-$LABEL.log)"
pylint-3 --ignore=artifacts qrexec > $OUT/pylint-$LABEL.log 2>&1
echo "pylint-3 --ignore=artifacts qrexec ($LABEL): exit code $?, $(grep -c '^qrexec/' $OUT/pylint-$LABEL.log) messages, $(grep 'rated at' $OUT/pylint-$LABEL.log)"
grep '^qrexec/' $OUT/pylint-$LABEL.log | sed 's/:[0-9]*:[0-9]*:/:/' | sort > $OUT/pylint-$LABEL.messages
cat $OUT/pylint-$LABEL.messages
echo "LINT_DONE $LABEL"
