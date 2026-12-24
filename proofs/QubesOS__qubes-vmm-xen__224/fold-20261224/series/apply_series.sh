#!/bin/bash
# Apply the patch series of one qubes-vmm-xen revision onto a pristine Xen tree,
# the way the packages do, and stop at the first patch that does not apply cleanly.
#
#   apply_series.sh <xen git clone> <qubes-vmm-xen git clone> <revision> <dest dir> [rpm|arch]
#
# rpm:  every PatchNNNN of xen.spec.in, in file order, with the flags of %autosetup -p1
#       (rpm's %__patch with %_default_patch_fuzz 0 and %_default_patch_flags).
# arch: the _patches array of archlinux/PKGBUILD.in with the flags of its prepare().
set -euo pipefail
xen=$(realpath "$1") repo=$(realpath "$2") rev=$3
mkdir -p "$4"
dest=$(realpath "$4")
mode=${5:-rpm}

rm -rf "$dest"
mkdir -p "$dest/src" "$dest/patches"
git -C "$xen" archive HEAD | tar -x -C "$dest/src"
git -C "$repo" archive "$rev" | tar -x -C "$dest/patches"

echo "xen: $(git -C "$xen" describe --tags) commit $(git -C "$xen" rev-parse HEAD) tree $(git -C "$xen" rev-parse 'HEAD^{tree}')"
echo "qubes-vmm-xen: $rev = commit $(git -C "$repo" rev-parse "$rev") tree $(git -C "$repo" rev-parse "$rev^{tree}")"
echo "version $(cat "$dest/patches/version") rel $(cat "$dest/patches/rel"), mode $mode"

if [ "$mode" = rpm ]; then
    mapfile -t list < <(sed -n 's/^Patch[0-9]\+:[[:space:]]*//p' "$dest/patches/xen.spec.in")
    flags=(--no-backup-if-mismatch -f -p1 --fuzz=0 -s)
else
    mapfile -t list < <(sed -n '/^_patches=(/,/^)/p' "$dest/patches/archlinux/PKGBUILD.in" | sed -n 's/^[[:space:]]\+\([^[:space:]]\+\.patch\)$/\1/p')
    flags=(-s -F0 -E -p1 --no-backup-if-mismatch)
fi

n=0
for p in "${list[@]}"; do
    if ! out=$(cd "$dest/src" && patch "${flags[@]}" -i "$dest/patches/$p" 2>&1); then
        echo "FAIL $p"
        echo "$out"
        exit 1
    fi
    if [ -n "$out" ]; then
        echo "NOTE $p: $out"
    fi
    n=$((n + 1))
done
left=$(find "$dest/src" \( -name '*.rej' -o -name '*.orig' \) | wc -l)
echo "applied $n of ${#list[@]} patches with: patch ${flags[*]}; reject or backup files left: $left"
[ "$left" = 0 ]
