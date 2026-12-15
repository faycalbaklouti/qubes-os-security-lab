#!/bin/bash
# The lint command of the repository guide, on main and on the branch, and bash -n on every script.
set -u
SRC=${1:?checkout}; BASE=${2:-origin/main}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
echo "## $(date -u +%FT%TZ) host=$(hostname) shellcheck version: $(shellcheck --version | awk '/^version:/{print $2}')"
echo "## command of the repository guide: shellcheck qubes-dist-upgrade.sh scripts/*.sh"
for side in branch main; do
    ref=HEAD; [ $side = main ] && ref=$BASE
    mkdir -p "$W/$side"; git -C "$SRC" archive "$ref" | tar x -C "$W/$side"
    echo "## $side $(git -C "$SRC" rev-parse --short "$ref") tree $(git -C "$SRC" rev-parse "$ref^{tree}")"
    (cd "$W/$side" && shellcheck -f gcc qubes-dist-upgrade.sh scripts/*.sh > "$W/$side.txt" 2>&1; echo "exit status $?  findings: $(wc -l < "$W/$side.txt")")
done
echo "## findings on main"; cat "$W/main.txt"
echo "## findings on the branch"; cat "$W/branch.txt"
echo "## the two lists without line and column numbers"
if diff <(sed -E 's/:[0-9]+:[0-9]+:/:/' "$W/main.txt") <(sed -E 's/:[0-9]+:[0-9]+:/:/' "$W/branch.txt"); then echo "identical: the change adds no finding"; fi
echo "## bash -n"
(cd "$W/branch" && for f in qubes-dist-upgrade.sh scripts/*.sh; do bash -n "$f" && echo "ok $f"; done)
