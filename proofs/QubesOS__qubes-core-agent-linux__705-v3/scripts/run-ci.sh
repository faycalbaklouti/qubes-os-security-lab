#!/bin/bash
# Run what the repository's CI runs (./run-tests and its shellcheck line) on one commit,
# in the Fedora 44 CI image built by lane RESUBMIT-CODE-core-agent-linux-w2b.
set -u
repo=$1; commit=$2; label=$3
base=/srv/lanes/RESUBMIT-V3-core-agent-linux-2/tmp/work/ci
out=$base/logs; mkdir -p "$out"
tmp=$(mktemp -d "$base/src-XXXXXX")
git -C "$repo" archive "$commit" | tar -C "$tmp" -xf -
git -C "$repo" ls-tree -r --name-only "$commit" > "$tmp/.git-ls-files"
{
echo "## $(date -u +%FT%TZ) label=$label commit=$(git -C "$repo" rev-parse "$commit") tree=$(git -C "$repo" rev-parse "$commit^{tree}")"
podman run --rm --privileged -v "$tmp":/src:ro localhost/rccal-ci-f44b bash -c '
cp -a /src /b && cd /b
echo "## image: $(cat /etc/fedora-release); $(python3 -V 2>&1); ShellCheck $(shellcheck --version | sed -n 2p)"
echo "## ./run-tests"
./run-tests > /tmp/run-tests.log 2>&1; rc=$?
grep -E "^(Ran |OK|FAILED)|^(ERROR|FAIL):|skipped|^test_.*(ok|FAIL|ERROR)$" /tmp/run-tests.log | tail -60
echo "run-tests exit: $rc"
echo "## shellcheck -e SC1117 \$(grep -l ^#!/bin/\(ba\)\?sh \$(git ls-files))"
files=$(grep -l "^#!/bin/\(ba\)\?sh" $(cat .git-ls-files))
shellcheck -e SC1117 $files > /tmp/sc.log 2>&1; rc=$?
tail -40 /tmp/sc.log
echo "shellcheck exit: $rc; files checked: $(echo "$files" | wc -w)"
'
} > "$out/$label.txt" 2>&1
rm -rf "$tmp"
cat "$out/$label.txt"
