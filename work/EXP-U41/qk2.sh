#!/bin/bash
cd /srv/qubes-lab/repos/qubes-linux-kernel
for b in origin/stable-6.18 origin/main; do
  echo "===== $b"; git ls-tree -r --name-only $b | grep -E 'pciback|pcifront|\.patch$' | head -60
done
P=$(git ls-tree -r --name-only origin/stable-6.18 | grep -E '0014-xen-pcifront-pciback')
Q=$(git ls-tree -r --name-only origin/stable-6.18 | grep -E '0015-xen-pciback')
echo "===== $P"; git show origin/stable-6.18:$P
echo "===== $Q"; git show origin/stable-6.18:$Q
for b in origin/stable-6.18 origin/main; do for p in $(git ls-tree -r --name-only $b | grep -E '\.patch$'); do
  f=$(git show $b:$p | grep '^+++ b/' | sed 's,^+++ b/,,' | tr '\n' ' ')
  case "$f" in *xen-pciback*|*drivers/pci/*|*drivers/gpu/drm/xe*|*drivers/xen/pci.c*|*pciif.h*|*arch/x86/pci/xen.c*|*drivers/xen/*) echo "$b PATCH $p -> $f";; esac
done; done
git diff --stat origin/stable-6.18 origin/main -- '*.patch' | tail -5
