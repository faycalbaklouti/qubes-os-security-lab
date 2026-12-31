#!/bin/bash
# Check out each repository at its base commit twice: "base" keeps the base
# tree, "head" gets the bundled patches applied with git am and must match
# the tree hash in trees.json. Then build two Xen trees from the Xen release
# tarball, one with the base patch series and one with the patched series.
set -euo pipefail
for repo in qubes-vmm-xen qubes-vmm-xen-stubdom-linux; do
    base="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["base"])' "$OUT/trees.json" "$repo")"
    tree="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["tree"])' "$OUT/trees.json" "$repo")"
    mkdir -p "$RUN/base" "$RUN/head"
    git clone -q "$REPOS_DIR/$repo" "$RUN/base/$repo"
    git -C "$RUN/base/$repo" checkout -q "$base"
    git clone -q "$RUN/base/$repo" "$RUN/head/$repo"
    git -C "$RUN/head/$repo" checkout -q "$base"
    git -C "$RUN/head/$repo" config user.name verify
    git -C "$RUN/head/$repo" config user.email verify@example.invalid
    git -C "$RUN/head/$repo" am -q --whitespace=nowarn "$OUT"/patches/"$repo"/*.patch
    got="$(git -C "$RUN/head/$repo" rev-parse 'HEAD^{tree}')"
    if [ "$got" != "$tree" ]; then
        echo "FAIL $repo: tree $got, expected $tree"
        exit 1
    fi
    echo "OK $repo: $(ls "$OUT/patches/$repo" | wc -l) patches applied on $base, tree $tree"
done

version="$(cat "$RUN/base/qubes-vmm-xen/version")"
tarball="${XEN_TARBALL:-$RUN/xen-$version.tar.gz}"
if [ ! -f "$tarball" ]; then
    curl -sSfL -o "$tarball" "https://downloads.xenproject.org/release/xen/$version/xen-$version.tar.gz"
fi
mkdir "$RUN/xen-base"
tar -xzf "$tarball" -C "$RUN/xen-base" --strip-components=1
git -C "$RUN/xen-base" init -q .
git -C "$RUN/xen-base" add -A > /dev/null 2>&1
git -C "$RUN/xen-base" -c user.name=verify -c user.email=verify@example.invalid commit -q -m base
git clone -q "$RUN/xen-base" "$RUN/xen-fixed"
for pair in base:xen-base head:xen-fixed; do
    src="$RUN/${pair%%:*}/qubes-vmm-xen"
    tree="$RUN/${pair##*:}"
    git -C "$tree" config user.name verify
    git -C "$tree" config user.email verify@example.invalid
    n=0
    for f in $(sed -n 's/^Patch[0-9]*: //p' "$src/xen.spec.in"); do
        git -C "$tree" am -q --whitespace=nowarn "$src/$f"
        n=$((n + 1))
    done
    echo "OK Xen $version: $n patches of the ${pair%%:*} series apply on the release tarball"
done
