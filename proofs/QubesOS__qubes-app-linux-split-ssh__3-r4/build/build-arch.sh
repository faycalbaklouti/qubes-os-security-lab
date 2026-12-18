#!/bin/bash
# Build the Arch package from one commit with the repository's PKGBUILD.in in an archlinux container (makepkg as a
# build user); only a packaging check, since no Arch qube exists on the bare-metal host.
# usage: build-arch.sh <repo> <ref> <outdir>
set -euo pipefail
REPO=$(readlink -f "$1"); REF=$2; OUT=$(readlink -m "$3")
mkdir -p "$OUT"
ver=$(git -C "$REPO" show "$REF:version")
sha=$(git -C "$REPO" rev-parse "$REF")
W=$(mktemp -d "$OUT/../tmp.arch.XXXXXX")
trap 'rm -rf "$W"' EXIT
git -C "$REPO" archive --prefix="qubes-split-ssh-$ver-1/" -o "$W/qubes-split-ssh-$ver-1.tar.gz" "$REF"
git -C "$REPO" show "$REF:archlinux/PKGBUILD.in" | sed -e "s/@VERSION@/$ver/" -e "s/@REL@/1/" > "$W/PKGBUILD"
echo "host: $(hostname) $(date -u +%FT%TZ)"
echo "source: $REF = commit $sha, version $ver"
podman run --rm -v "$W:/w:Z" docker.io/library/archlinux:latest bash -ec '
    pacman -Sy --noconfirm --needed base-devel >/dev/null 2>&1
    useradd -m build && chown -R build /w
    cd /w && runuser -u build -- makepkg --nodeps --noconfirm -f 2>&1 | grep -vE "^\s*$" | tail -15
    echo "== package contents and dependencies"
    runuser -u build -- bash -c "tar tf qubes-split-ssh-*.pkg.tar.* | grep -v /$; pacman -Qip qubes-split-ssh-*.pkg.tar.* | grep -E \"^(Name|Version|Depends)\""
'
cp "$W"/qubes-split-ssh-*.pkg.tar.* "$OUT"/
( cd "$OUT" && sha256sum -- qubes-split-ssh-*.pkg.tar.* )
