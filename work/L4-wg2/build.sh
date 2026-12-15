#!/bin/bash
# L4-wg2: build the qubes-core-wg gateway image for stock main (bbcbd6f) and PR #2 head (a4e4b88)
# with the same Tiny Core rootfs, nft, wg and Qubes kernel module, so only the repo files differ.
set -euo pipefail
B=$HOME/l4wg2
cd "$B"
exec > >(tee "$B/build.log") 2>&1
echo "== host: $(hostname) $(uname -r) boot_id $(cat /proc/sys/kernel/random/boot_id)"; date -u
. /etc/os-release; echo "== build OS: $PRETTY_NAME"
KV=6.18.66-2.qubes.fc41.x86_64
if [ ! -s rootfs64.gz ]; then
  curl -fsSLO https://distro.ibiblio.org/tinycorelinux/17.x/x86_64/release/distribution_files/rootfs64.gz
fi
echo "== rootfs64.gz (https://distro.ibiblio.org/tinycorelinux/17.x/x86_64/release/distribution_files/rootfs64.gz)"
sha256sum rootfs64.gz
for v in stock pr2; do
  rm -rf "src-$v"
  case $v in stock) REF=bbcbd6f54684937f37e69fe42f6bdd3d52eb4158 ;; pr2) REF=a4e4b8844a99f2004e78c970c51b2ab4bdad188d ;; esac
  git -C repo worktree remove --force "$B/src-$v" 2>/dev/null || true
  git -C repo worktree add --detach "$B/src-$v" "$REF" >/dev/null
  echo; echo "================ build $v at $(git -C src-$v rev-parse HEAD) ================"
  cd "src-$v"
  make 2>&1
  file qvif qlink | sed 's/, BuildID[^,]*//'
  sh fetch-nft.sh
  sh fetch-wg.sh
  KV=$KV MODROOT=$B/mods sh build.sh "$B/rootfs64.gz"
  cp initramfs.gz "$B/initramfs-$v.gz"
  cd "$B"
done
echo; echo "== nft / wg bundled:"
src-pr2/nftb/ld.so --inhibit-cache --library-path src-pr2/nftb/lib src-pr2/nftb/bin/nft --version
src-pr2/wgb/ld.so --inhibit-cache --library-path src-pr2/wgb/lib src-pr2/wgb/bin/wg --version
cmp src-stock/nftb/bin/nft src-pr2/nftb/bin/nft && cmp src-stock/wgb/bin/wg src-pr2/wgb/bin/wg && echo "same nft/wg binaries in both images"
echo; echo "== image SHA-256"
sha256sum initramfs-stock.gz initramfs-pr2.gz
ls -l initramfs-stock.gz initramfs-pr2.gz
echo "== PR build.sh check against a tampered rootfs (expect refusal):"
cp rootfs64.gz /tmp/l4wg2-tampered.gz; printf 'x' >> /tmp/l4wg2-tampered.gz
( cd src-pr2 && KV=$KV MODROOT=$B/mods OUT=/tmp/l4wg2-t.gz sh build.sh /tmp/l4wg2-tampered.gz; echo "rc=$?" ) || true
( cd src-stock && KV=$KV MODROOT=$B/mods OUT=/tmp/l4wg2-t.gz sh build.sh /tmp/l4wg2-tampered.gz; echo "rc=$?" ) || true
rm -f /tmp/l4wg2-tampered.gz /tmp/l4wg2-t.gz
echo BUILD_DONE
