#!/bin/bash
# Checks whether the Xen source that Qubes ships in an SRPM contains the
# fixes for XSA-524, XSA-525, XSA-535 and XSA-543.
# Usage: check-xsa-gap.sh <xen-*.src.rpm> <dir-with-xsa-patches> [extra-patch...]
# Extra patches are applied after the SRPM's own patch queue (post-fix run).
set -euo pipefail
srpm=$(readlink -f "$1"); xsadir=$(readlink -f "$2"); shift 2
extra=(); for p in "$@"; do extra+=("$(readlink -f "$p")"); done
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
cd "$work"; rpm2cpio "$srpm" | cpio -idm --quiet
echo "SRPM: $(basename "$srpm") sha256 $(sha256sum "$srpm" | cut -d' ' -f1)"
tar xzf xen-*.tar.gz; cd xen-*/
n=0
for p in $(grep '^Patch[0-9]*:' ../*.spec | awk '{print $2}'); do
  patch -p1 -s -F0 < "../$p"; n=$((n+1))
done
echo "applied $n patches from the SRPM spec, in spec order"
for p in ${extra[@]+"${extra[@]}"}; do patch -p1 -s -F0 < "$p"; echo "applied extra $(basename "$p")"; done

# A patch set counts as FIXED if it reverse-applies (last patch first) to a
# copy of the tree, and as NOT FIXED if it forward-applies in order.
check_set() {
  local name=$1; shift; local t r ok p
  t=$(mktemp -d); cp -a . "$t/tree"; ok=1
  for ((r=$#; r>=1; r--)); do
    patch -d "$t/tree" -p1 -R -s -f < "${!r}" >/dev/null 2>&1 || { ok=0; break; }
  done
  rm -rf "$t"
  if [ $ok = 1 ]; then echo "  $name: FIXED (fix is in the tree)"; return; fi
  t=$(mktemp -d); cp -a . "$t/tree"; ok=1
  for p in "$@"; do patch -d "$t/tree" -p1 -s -f < "$p" >/dev/null 2>&1 || { ok=0; break; }; done
  rm -rf "$t"
  if [ $ok = 1 ]; then echo "  $name: NOT FIXED (fix applies cleanly, so it is missing)"
  else echo "  $name: UNKNOWN (neither applies nor reverses)"; fi
}
echo "XSA status of the source:"
check_set "XSA-524 (xsa524.patch)" "$xsadir/xsa524.patch"
check_set "XSA-525 (xsa525-1..3)" "$xsadir"/xsa525-{1,2,3}.patch
check_set "XSA-535 (xsa535-1..3)" "$xsadir"/xsa535-{1,2,3}.patch
check_set "XSA-543 (xsa543.patch)" "$xsadir/xsa543.patch"
