#!/bin/bash
# Builds the Xen hypervisor from the shipped SRPM with Qubes' own .config,
# optionally with extra patches applied after the spec queue.
# Usage: build-hyp.sh <src.rpm> [extra-patch...]
set -euo pipefail
srpm=$(readlink -f "$1"); shift
extra=(); for p in "$@"; do extra+=("$(readlink -f "$p")"); done
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
cd "$work"; rpm2cpio "$srpm" | cpio -idm --quiet
tar xzf xen-*.tar.gz; cd xen-*/
for p in $(grep '^Patch[0-9]*:' ../*.spec | awk '{print $2}'); do patch -p1 -s -F0 < "../$p"; done
for p in ${extra[@]+"${extra[@]}"}; do patch -p1 -s -F0 < "$p"; echo "applied extra $(basename "$p")"; done
cp ../config xen/.config
make -s -C xen olddefconfig >/dev/null
if make -C xen -j"$(nproc)" XEN_TARGET_ARCH=x86_64 > "$work/build.log" 2>&1; then
  echo "BUILD OK: $(ls -la xen/xen.gz | awk '{print $5, $9}')"
  grep -c "warning:" "$work/build.log" | sed 's/^/compiler warnings: /'
else
  echo "BUILD FAILED"; tail -30 "$work/build.log"; exit 1
fi
