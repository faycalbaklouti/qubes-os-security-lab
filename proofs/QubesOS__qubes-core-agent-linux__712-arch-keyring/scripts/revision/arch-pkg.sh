#!/bin/bash
set -euo pipefail
repo=$1; ref=$2; rel=$3; out=$4
key=/keys/qubes-repo-archlinux-key-4.3.asc
src=$(mktemp -d /var/tmp/r712-archsrc-XXXXXX)
trap 'rm -rf "$src"' EXIT
mkdir -p "$out"
git -C "$repo" archive "$ref" | tar -C "$src" -xf -
git -C "$repo" rev-parse "$ref" > "$out/SOURCE_COMMIT"
git -C "$repo" rev-parse "$ref^{tree}" > "$out/SOURCE_TREE"
cp "$key" "$src/.qubes-repo-key.asc"
{
echo "## $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ref=$ref commit=$(cat "$out/SOURCE_COMMIT") pkgrel=$rel"
echo "## PKGBUILD.install sha256 $(sha256sum "$src/archlinux/PKGBUILD.install" | cut -d' ' -f1)"
podman run --rm -e REL="$rel" -v "$src":/src:ro -v "$out":/out docker.io/library/archlinux:latest bash -c '
set -euo pipefail
pacman-key --init >/dev/null 2>&1
pacman-key --populate archlinux >/dev/null 2>&1
pacman-key --add /src/.qubes-repo-key.asc >/dev/null 2>&1
pacman-key --lsign-key F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0 >/dev/null 2>&1
printf "[qubes-r4.3-current]\nServer = https://archlinux.qubes-os.org/r4.3/current/vm/archlinux/pkgs\n" >> /etc/pacman.conf
pacman -Syu --noconfirm --needed base-devel > /out/pacman-setup.log 2>&1
echo "## image: Arch Linux, $(pacman -Q pacman gcc glibc python | tr "\n" " ")"
useradd -m build
echo "build ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/build
cp -a /src /home/build/src && rm -f /home/build/src/.qubes-repo-key.asc
cd /home/build/src
v=$(cat version)
sed -e "s/@VERSION@/$v/g" -e "s/@REL@/$REL/g" archlinux/PKGBUILD.in > PKGBUILD
tar --exclude="./qubes-vm-core-$v-$REL.tar.gz" --transform "s,^\.,qubes-vm-core-$v-$REL," -czf "/tmp/qubes-vm-core-$v-$REL.tar.gz" .
mv "/tmp/qubes-vm-core-$v-$REL.tar.gz" .
chown -R build: /home/build/src
if sudo -u build makepkg -s --noconfirm --nocheck > /out/makepkg.log 2>&1; then echo MAKEPKG_OK; else echo MAKEPKG_FAILED; tail -40 /out/makepkg.log; exit 1; fi
cp ./*.pkg.tar.zst /out/
cd /out && sha256sum ./*.pkg.tar.zst > SHA256SUMS && ls ./*.pkg.tar.zst
f=$(ls qubes-vm-core-[0-9]*.pkg.tar.zst); echo "## .INSTALL of $f: $(bsdtar -xOf "$f" .INSTALL | sha256sum | cut -d" " -f1)"
'
} 2>&1 | tee "$out/build.log"
