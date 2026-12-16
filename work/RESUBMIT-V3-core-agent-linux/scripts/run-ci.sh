#!/bin/bash
# CI's test job of qubes-core-agent-linux (.gitlab-ci.yml checks:tests: ./run-tests, then the shellcheck line)
# for one commit, in a Fedora 44 image with qubes-linux-utils' qrexec-lib installed.
# Usage: run-ci.sh <repo> <commit> <label> [image]
set -u
repo=$1; commit=$2; label=$3; image=${4:-localhost/rccal-ci-f44b}
base=/srv/lanes/RESUBMIT-V3-core-agent-linux/ci
out=$base/logs; mkdir -p "$out"
tmp=$(mktemp -d "$base/src-XXXXXX")
git -C "$repo" archive "$commit" | tar -C "$tmp" -xf -
git -C "$repo" ls-tree -r --name-only "$commit" > "$tmp/.git-ls-files"
{
echo "## $(date -u +%FT%TZ) label=$label commit=$(git -C "$repo" rev-parse "$commit") tree=$(git -C "$repo" rev-parse "$commit^{tree}") image=$image"
podman run --rm --privileged -e LABEL="$label" -v "$tmp":/src:ro -v "$out":/out "$image" bash -c '
cp -a /src /b && cd /b
echo "## image: $(cat /etc/fedora-release); $(python3 -V 2>&1); ShellCheck $(shellcheck --version | sed -n 2p); $(rustc -V 2>/dev/null || echo no rustc)"
echo "## ./run-tests"
./run-tests > "/out/$LABEL.run-tests.log" 2>&1; rc=$?
grep -E "^(Ran |OK|FAILED)|^(ERROR|FAIL):|^test result:|^error(\[|:)|skipped|Error:" "/out/$LABEL.run-tests.log" | tail -40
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
