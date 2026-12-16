#!/bin/sh
# Runs the "How to check" commands of the two proof pages exactly as written, in a scratch directory.
set -u
date -u +'checked %Y-%m-%dT%H:%M:%SZ'
d=$(mktemp -d) && cd "$d" || exit 1

echo '=== proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541: patch check on the R4.3 source'
(
    set -x
    git clone -q https://github.com/QubesOS/qubes-vmm-xen.git
    git -C qubes-vmm-xen checkout -q 9a0e6ec386ae
    git -c advice.detachedHead=false clone -q --depth 1 --branch RELEASE-4.19.6 https://xenbits.xen.org/git-http/xen.git xen-4.19.6
)
cd xen-4.19.6
n=0
for p in $(sed -n 's/^Patch[0-9]*:[[:space:]]*//p' ../qubes-vmm-xen/xen.spec.in); do
    patch -p1 -s --fuzz=0 < ../qubes-vmm-xen/"$p" || echo "FAILED $p"
    n=$((n + 1))
done
echo "applied $n patches from xen.spec.in"
curl -sO https://xenbits.xen.org/xsa/xsa537-4.19.patch
sha256sum xsa537-4.19.patch
git apply --check xsa537-4.19.patch && echo "applies: the fix is missing"
git apply --check -R xsa537-4.19.patch || echo "does not apply in reverse: the fix is not there"
cd ..

echo '=== proofs/QubesOS__qubes-linux-kernel__2026-12-15-xsa-544-547-reverts: check on v6.18.68'
(
    set -x
    git -c advice.detachedHead=false clone -q --depth 1 --branch v6.18.68 https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git
)
cd linux
curl -sO https://xenbits.xen.org/xsa/xsa546-linux.patch
sha256sum xsa546-linux.patch
git apply --check -R xsa546-linux.patch && echo "reverse-applies: the fix is in v6.18.68"
cd /
rm -rf "$d"
