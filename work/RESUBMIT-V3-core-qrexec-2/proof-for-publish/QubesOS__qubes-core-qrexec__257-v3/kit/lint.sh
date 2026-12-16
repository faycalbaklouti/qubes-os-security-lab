#!/bin/bash
# usage: ci/lint.sh <commit-ish> <label>: the shared .lint job (black -l80, pylint-3) on qrexec/
set -u
L=.
rev=$1; label=$2
t=/var/tmp/trees/lint-$label; rm -rf "$t"; mkdir -p "$t"
git -C $L/repo archive "$rev" | tar -x -C "$t"
log=$L/logs/$label-lint.log
echo "== $(date -u +%FT%TZ) tree $(git -C $L/repo rev-parse "$rev^{tree}") commit $(git -C $L/repo rev-parse "$rev")" > "$log"
timeout 900 podman run --rm --network=none -v "$t":/mnt/src:ro,Z --user tester localhost/qrexec-lint bash -c '
  export PATH=$PATH:$HOME/.local/bin; cp -a /mnt/src /tmp/src && cd /tmp/src
  black --version | head -1; pylint-3 --version | head -2 | tr "\n" " "; echo
  black -l80 -v --diff --color --check --extend-exclude artifacts/ qrexec 2>&1 | tail -3; echo "BLACK_EXIT=${PIPESTATUS[0]}"
  pylint-3 --ignore=artifacts qrexec 2>&1 | tail -15; echo "PYLINT_EXIT=${PIPESTATUS[0]}"' >> "$log" 2>&1
echo "$label lint: $(grep -E '^(BLACK|PYLINT)_EXIT=' "$log" | tr '\n' ' ') log=$log"
