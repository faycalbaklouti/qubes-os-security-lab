#!/bin/bash
for R in qubes-desktop-linux-manager qubes-manager; do
  cd / && rm -rf /tmp/src && git clone -q /w/src/$R /tmp/src && cd /tmp/src && git checkout -q u14ver/main
  F=$(git diff --name-only origin/main..HEAD | tr '\n' ' ')
  echo "## $R u14ver/main: $(black --version | head -1) on: $F"
  grep -n "line-length\|\[tool.black\]" pyproject.toml 2>/dev/null | head -3
  black -q --check --diff $F 2>&1; echo "black exit $?"
  git stash -q 2>/dev/null; git checkout -q origin/main; black -q --check $F >/dev/null 2>&1; echo "black exit on origin/main for the same files: $?"
done
