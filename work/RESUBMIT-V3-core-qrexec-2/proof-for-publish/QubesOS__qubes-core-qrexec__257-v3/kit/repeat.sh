#!/bin/bash
# usage: ci/repeat.sh <commit-ish> <label> <count> <pytest node id>: one test run <count> times in one container
set -u
L=.
rev=$1; label=$2; n=$3; t=$4
d=/var/tmp/trees/$label; rm -rf "$d"; mkdir -p "$d"
git -C $L/repo archive "$rev" | tar -x -C "$d"
log=$L/logs/$label-repeat.log
echo "== $(date -u +%FT%TZ) tree $(git -C $L/repo rev-parse "$rev^{tree}") commit $(git -C $L/repo rev-parse "$rev"), $t x $n" > "$log"
timeout -k 10 1500 podman run --rm --name qrexec-$label-repeat --network=none -v "$d":/mnt/src:ro,Z --user tester localhost/qrexec-ci-f41 bash -c "cp -a /mnt/src /tmp/src && cd /tmp/src && xvfb-run ./run-tests -q $t > /tmp/first.log 2>&1; tail -1 /tmp/first.log; p=0; f=0; for i in \$(seq $n); do if python3 -m pytest -q -o 'python_files=*.py' $t > /tmp/r.log 2>&1; then p=\$((p + 1)); else f=\$((f + 1)); grep -E 'Error|FAILED' /tmp/r.log | tail -2; fi; done; echo \"$n runs: \$p passed, \$f failed\"" >> "$log" 2>&1
podman rm -f qrexec-$label-repeat >/dev/null 2>&1
echo "$label: $(tail -1 "$log")"
