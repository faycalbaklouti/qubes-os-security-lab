#!/bin/bash
# Check the approved bundle without touching it: heads, tree, parent, author, trailers, diff against the
# reviewed patch, upstream freshness and the fork branch. Runs on the lab host in this lane's scratch dir.
set -u
R=/srv/qubes-lab/runs/completion-20261212
B=$R/EXP-U38-FABLE-PATCH/bundles/qubes-manager-escape-rich-text.bundle
PATCH=$R/EXP-U38-FABLE-PATCH/bundles/0001-Show-text-from-other-qubes-as-plain-text.patch
W=$R/EXP-U38-FABLE-BODY/scratch/bundlecheck
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rm -rf "$W"; mkdir -p "$W"; cd "$W" || exit 1
git init -q .
echo "bundle sha256: $(sha256sum "$B" | cut -c1-64)"
echo "--- list-heads"; git bundle list-heads "$B"
git fetch -q /srv/qubes-lab/repos/qubes-manager +refs/remotes/origin/main:refs/remotes/upstream/main 2>/dev/null \
  || git fetch -q /srv/qubes-lab/repos/qubes-manager +main:refs/remotes/upstream/main
echo "local mirror main: $(git rev-parse refs/remotes/upstream/main)"
echo "--- verify"; git bundle verify -q "$B" && echo "bundle verify: ok"
git fetch -q "$B" +refs/heads/fix/escape-rich-text-qube-strings:refs/bundle/head
echo "head:   $(git rev-parse refs/bundle/head)"
echo "tree:   $(git rev-parse 'refs/bundle/head^{tree}')"
echo "parent: $(git rev-parse 'refs/bundle/head^')"
echo "commits on top of main: $(git rev-list --count refs/remotes/upstream/main..refs/bundle/head)"
git log -1 --format='author: %an <%ae>%ncommitter: %cn <%ce>%nsubject: %s' refs/bundle/head
echo "trailer lines (Co-authored-by, Signed-off-by): $(git cat-file commit refs/bundle/head | grep -c -i -E '^(co-authored-by|signed-off-by):')"
echo "gpgsig header lines: $(git cat-file commit refs/bundle/head | grep -c '^gpgsig')"
git diff 'refs/bundle/head^' refs/bundle/head > bundle.diff
sed -n '/^diff --git/,$p' "$PATCH" | sed '$d' | sed '$d' > patch.diff
if cmp -s bundle.diff patch.diff; then echo "diff equals the reviewed patch: yes"; else echo "diff equals the reviewed patch: NO"; diff bundle.diff patch.diff | head -20; fi
git diff --shortstat 'refs/bundle/head^' refs/bundle/head
echo "--- upstream and fork (anonymous)"
echo "github main: $(git ls-remote https://github.com/QubesOS/qubes-manager refs/heads/main | cut -f1)"
echo "fork branch: [$(git ls-remote https://github.com/faycalbaklouti/qubes-manager refs/heads/fix/escape-rich-text-qube-strings 2>&1 | cut -f1)]"
cd /; rm -rf "$W"; echo "scratch removed: $([ -e "$W" ] && echo no || echo yes)"
