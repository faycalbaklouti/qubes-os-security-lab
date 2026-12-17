#!/bin/bash
set -euo pipefail
W=/srv/e2e/EXP-U69
QK=/srv/qubes-lab/repos/qubes-linux-kernel
cd $W
rm -rf build/linux && mkdir -p build
cp -a src/linux-6.18.68 build/linux
git -C $QK rev-parse origin/stable-6.18
git -C $QK show origin/stable-6.18:kernel.spec.in | grep -E '^Patch[0-9]+:' | sed -E 's/^Patch([0-9]+):[[:space:]]*/\1 /' | sort -n > build/patches.list
cat build/patches.list
cd build/linux
while read -r n f; do
  git -C $QK show origin/stable-6.18:"$f" > ../p.tmp
  if patch -p1 -s --dry-run < ../p.tmp > /dev/null; then patch -p1 -s < ../p.tmp; echo "applied $n $f"; else echo "FAILED $n $f"; exit 1; fi
done < ../patches.list
rm -f ../p.tmp
echo PREP_DONE
