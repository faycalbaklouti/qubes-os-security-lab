#!/bin/sh
# Applies each patch with plain git am, and with git am -3, to a tree made only from git archive of
# the upstream commit, and compares the resulting tree with the tested one. Needs repo-xeniface and
# repo-xenvif from setup-repos.sh.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
ID="-c user.name=tester -c user.email=tester@example.invalid"
WORK=$(mktemp -d)
test_one() {
    name=$1; basesha=$2; patch=$3; wanttree=$4
    d=$WORK/$name
    mkdir -p "$d" && cd "$d" || exit 9
    git init -q .
    git -C "$ROOT/repo-$name" archive "$basesha" | tar -x -C "$d"
    git add -A
    git $ID commit -q -m base
    basetree=$(git rev-parse 'HEAD^{tree}')
    upstreamtree=$(git -C "$ROOT/repo-$name" rev-parse "$basesha^{tree}")
    echo "[$name] isolated base tree $basetree upstream tree $upstreamtree $( [ "$basetree" = "$upstreamtree" ] && echo MATCH || echo DIFFERENT)"
    git apply --check "$patch" && echo "[$name] git apply --check: OK" || echo "[$name] git apply --check: FAIL"
    git $ID am -q "$patch"; rc=$?
    echo "[$name] plain git am rc=$rc tree=$(git rev-parse 'HEAD^{tree}') want=$wanttree $( [ "$(git rev-parse 'HEAD^{tree}')" = "$wanttree" ] && echo TREE-MATCH || echo TREE-DIFFERENT)"
    git reset -q --hard HEAD~1
    git $ID am -3 -q "$patch"; rc3=$?
    echo "[$name] git am -3 rc=$rc3 tree=$(git rev-parse 'HEAD^{tree}')"
    git diff --check HEAD~1 HEAD; echo "[$name] git diff --check rc=$?"
    echo "[$name] added removed file:"
    git diff --numstat HEAD~1 HEAD | sed "s/^/[$name]   /"
    echo "[$name] the same, ignoring whitespace:"
    git diff -w --numstat HEAD~1 HEAD | sed "s/^/[$name]   /"
}
test_one xeniface e2ae4b01e4079a612253576080d02bb62c097ba9 "$ROOT/patches/xeniface/0001-xeniface-Don-t-release-granted-memory-if-a-revoke-fa.patch" d37788ecd53d6d4a299961f18ec174b180302647
test_one xenvif c042e3b5beb149ab176bfffe785321388632540f "$ROOT/patches/xenvif/0001-xenvif-Don-t-reuse-pages-that-the-backend-still-maps.patch" eb582c9aa313d12522d6dbd6f186a6d9196c4e81
rm -rf "$WORK"
