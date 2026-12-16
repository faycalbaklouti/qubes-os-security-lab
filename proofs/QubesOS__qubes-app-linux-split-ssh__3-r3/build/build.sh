#!/bin/bash
# Build qubes-split-ssh from one commit with the repository's own spec and debian/ files, in containers of the
# target distributions (Fedora 44 for qubes, Fedora 41 for dom0, Debian 13). Not qubes-builderv2: the release
# gets a variant marker so that every arm of the test shows which package is installed.
# usage: build.sh <repo> <ref> <variant> <outdir>
set -euo pipefail
REPO=$(readlink -f "$1"); REF=$2; VAR=$3; OUT=$(readlink -m "$4")
mkdir -p "$OUT"
ver=$(git -C "$REPO" show "$REF:version")
sha=$(git -C "$REPO" rev-parse "$REF")
tree=$(git -C "$REPO" rev-parse "$REF^{tree}")
W=$(mktemp -d "$OUT/../tmp.$VAR.XXXXXX")
trap 'rm -rf "$W"' EXIT
git -C "$REPO" archive --prefix="qubes-split-ssh-$ver/" -o "$W/qubes-split-ssh-$ver.tar.gz" "$REF"
mkdir -p "$W/out"
echo "host: $(hostname) $(date -u +%FT%TZ)"
echo "source: $REF = commit $sha, tree $tree, version $ver, variant $VAR"

rpm_build() {
    local image=$1 specin=$2 dist=$3
    podman run --rm -v "$W:/w:Z" -e VER="$ver" -e VAR="$VAR" -e SPECIN="$specin" -e DIST="$dist" "$image" sh -ec '
        dnf -y -q install rpm-build make python3-rpm-macros python3-setuptools python3-devel >/dev/null 2>&1
        mkdir -p /root/rpmbuild/SOURCES /root/rpmbuild/SPECS
        cp /w/qubes-split-ssh-$VER.tar.gz /root/rpmbuild/SOURCES/
        tar xzf /w/qubes-split-ssh-$VER.tar.gz -C /tmp
        sed -e "s/@VERSION@/$VER/" -e "s/^Release:.*/Release:\t1.$VAR%{dist}/" -e "/@CHANGELOG@/d" \
            /tmp/qubes-split-ssh-$VER/rpm_spec/$SPECIN > /root/rpmbuild/SPECS/pkg.spec
        . /etc/os-release; echo "== $PRETTY_NAME, $(rpm -q rpm-build), spec $SPECIN"
        rpmbuild --quiet -bb --define "dist .$DIST" /root/rpmbuild/SPECS/pkg.spec
        cp /root/rpmbuild/RPMS/noarch/*.rpm /w/out/
    '
}

deb_build() {
    podman run --rm -v "$W:/w:Z" -e VER="$ver" -e VAR="$VAR" docker.io/library/debian:13 sh -ec '
        export DEBIAN_FRONTEND=noninteractive
        apt-get -qq update >/dev/null
        apt-get -qq install -y --no-install-recommends build-essential debhelper quilt >/dev/null 2>&1
        mkdir /b && tar xzf /w/qubes-split-ssh-$VER.tar.gz -C /b && cd /b/qubes-split-ssh-$VER
        base=$(dpkg-parsechangelog -S Version)
        { printf "qubes-split-ssh (%s+deb13u1+%s) trixie; urgency=medium\n\n  * Test build, variant %s.\n\n -- faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>  %s\n\n" \
            "$base" "$VAR" "$VAR" "$(date -R)"; cat debian/changelog; } > /tmp/changelog && cp /tmp/changelog debian/changelog
        . /etc/os-release; echo "== $PRETTY_NAME, debhelper $(dpkg-query -W -f "\${Version}" debhelper)"
        dpkg-buildpackage -us -uc -b >/tmp/build.log 2>&1 || { tail -40 /tmp/build.log; exit 1; }
        cp /b/*.deb /w/out/
    '
}

rpm_build registry.fedoraproject.org/fedora:44 split-ssh.spec.in fc44
rpm_build registry.fedoraproject.org/fedora:41 split-ssh-dom0.spec.in fc41
deb_build
cp "$W"/out/* "$OUT/"
( cd "$OUT" && sha256sum -- *.rpm *.deb )
