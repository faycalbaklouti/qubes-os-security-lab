#!/bin/bash
# usage: dummy_scriptlets.sh TREE   (a qubes-dummy-backlight or qubes-dummy-psu checkout)
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
TREE=$(cd "$1" && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

spec=$(ls "$TREE"/*.spec.in)
sed 's/@VERSION@/1.0.1/; s/@REL@/4/; s/@CHANGELOG@//' "$spec" > "$WORK/pkg.spec"
rpmspec -P "$WORK/pkg.spec" > "$WORK/expanded" || exit 2

section() { awk -v s="$1" '$0 == s {p=1; next} /^%[a-z]+( |$)/ {p=0} p' "$WORK/expanded"; }

for sub in vm receiver; do
    section "%preun $sub" > "$WORK/preun"
    section "%postun $sub" > "$WORK/postun"
    [ -s "$WORK/preun" ] || continue
    check dummy-preun "%preun $sub calls %systemd_preun and not %systemd_postun" \
        bash -c 'grep -q "^%systemd_preun " "$1" && ! grep -q "systemd_postun" "$1"' _ "$WORK/preun"
    check dummy-preun "%postun $sub calls %systemd_postun" \
        bash -c 'grep -q "^%systemd_postun " "$1"' _ "$WORK/postun"
done

finish
