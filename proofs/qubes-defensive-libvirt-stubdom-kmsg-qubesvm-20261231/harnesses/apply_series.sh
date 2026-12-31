#!/bin/bash
# Clone each repository at its base commit, apply the bundled patches with
# git am and compare the resulting tree with trees.json.
set -euo pipefail
for repo in qubes-core-admin qubes-vmm-xen-stubdom-linux qubes-core-libvirt qubes-vmm-xen; do
    base="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["base"])' "$OUT/trees.json" "$repo")"
    tree="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["tree"])' "$OUT/trees.json" "$repo")"
    git clone -q "$REPOS_DIR/$repo" "$RUN/$repo"
    git -C "$RUN/$repo" checkout -q "$base"
    git -C "$RUN/$repo" config user.name verify
    git -C "$RUN/$repo" config user.email verify@example.invalid
    git -C "$RUN/$repo" am -q "$OUT"/patches/"$repo"/*.patch
    got="$(git -C "$RUN/$repo" rev-parse 'HEAD^{tree}')"
    if [ "$got" != "$tree" ]; then
        echo "FAIL $repo: tree $got, expected $tree"
        exit 1
    fi
    echo "OK $repo: $(ls "$OUT/patches/$repo" | wc -l) patches applied on $base, tree $tree"
done
