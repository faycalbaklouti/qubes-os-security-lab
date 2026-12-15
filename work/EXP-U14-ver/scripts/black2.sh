#!/bin/bash
R=qubes-desktop-linux-manager
cd / && rm -rf /tmp/src && git clone -q /w/src/$R /tmp/src && cd /tmp/src && git checkout -q u14ver/main
F=$(git diff --name-only origin/main..HEAD | tr '\n' ' ')
echo "## $R u14ver/main: $(black --version | head -1) on: $F"
cat pyproject.toml 2>/dev/null | grep -n -A4 "tool.black" | head -8
grep -rn "black" .gitlab-ci.yml ci/*.yml 2>/dev/null | head -5
black -q --check --diff $F 2>&1; echo "black exit $?"
echo "## pylint (repo rc) on the changed files"
python3 -m pylint --rcfile=.pylintrc $F 2>&1 | tail -12
git checkout -q origin/main; echo "## pylint on origin/main, same files"; python3 -m pylint --rcfile=.pylintrc $F 2>&1 | tail -4
