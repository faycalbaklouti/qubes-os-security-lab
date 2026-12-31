#!/bin/bash
# qubes-vmm-xen: patch 0610 resumes the guest when the stubdomain suspend
# fails; the Xen tree builds libxl_dom_suspend.o with the patch series.
set -euo pipefail
cd "$RUN"
repo="$RUN/qubes-vmm-xen"
base="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["qubes-vmm-xen"]["base"])' "$OUT/trees.json")"
needle='domain_resume_raw(gc, dsps->domid, 1);'
old_count="$(git -C "$repo" show "$base:0610-libxl-Properly-suspend-stubdomains.patch" | grep -c -F "$needle" || true)"
new_count="$(grep -c -F "$needle" "$repo/0610-libxl-Properly-suspend-stubdomains.patch")"
echo "resume call in patch 0610: base=$old_count patched=$new_count"
[ "$old_count" -eq 0 ] && [ "$new_count" -eq 1 ]

version="$(cat "$repo/version")"
tarball="${XEN_TARBALL:-$RUN/xen-$version.tar.gz}"
if [ ! -f "$tarball" ]; then
    curl -sSfL -o "$tarball" "https://downloads.xenproject.org/release/xen/$version/xen-$version.tar.gz"
fi
mkdir "$RUN/xen"
tar -xzf "$tarball" -C "$RUN/xen" --strip-components=1
cd "$RUN/xen"
git init -q .
git config user.name verify
git config user.email verify@example.invalid
git add -A > /dev/null 2>&1
git commit -q -m base
# Patch0200..Patch0629 are the ones that touch the toolstack code built here.
for f in $(sed -n 's/^Patch0[0-6][0-9][0-9]: //p' "$repo/xen.spec.in"); do
    git am -q "$repo/$f"
done
echo "patched: series 0200-0629 applies with git am on Xen $version"
grep -n -F "$needle" tools/libs/light/libxl_dom_suspend.c
./configure --disable-xen --disable-docs --disable-stubdom --disable-pvshim --disable-ocaml --disable-golang --disable-qemu-traditional --disable-rombios --disable-seabios --disable-ovmf --disable-systemd --disable-werror > "$RUN/xen-configure.log" 2>&1
make -C tools/libs/light libxl_dom_suspend.o > "$RUN/xen-make.log" 2>&1
test -f tools/libs/light/libxl_dom_suspend.o
if grep -E "libxl_dom_suspend\.c:[0-9]+:[0-9]+: (warning|error)" "$RUN/xen-make.log"; then
    echo "FAIL: diagnostics in libxl_dom_suspend.c"
    exit 1
fi
echo "patched: libxl_dom_suspend.o compiles without diagnostics in the changed file"
