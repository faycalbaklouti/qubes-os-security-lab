#!/bin/bash
# Build qubes-release (release4.3 and main) with the patch, in a Fedora 41 container.
set -euxo pipefail
W=/srv/qubes-lab/runs/completion-20261212/EXP-U1-sub/build
mkdir -p "$W" && cd "$W"
rm -rf src-* out
mkdir -p out
for br in release4.3 main; do
    git clone -q --depth 1 -b "$br" https://github.com/QubesOS/qubes-qubes-release "src-$br"
    (cd "src-$br" && git log -1 --format='%H %s' && git apply --check ../qubes-release.patch && git apply ../qubes-release.patch && git diff --stat)
done
cat > inner.sh <<'EOF'
set -euxo pipefail
dnf -y -q install rpm-build gnupg2 >/dev/null
for br in release4.3 main; do
    cd /w/src-$br
    ver=$(cat version); rel=6.1
    rm -rf /tmp/b && mkdir -p /tmp/b/{SOURCES,SPECS} /tmp/b/src/qubes-release-$ver
    cp -a . /tmp/b/src/qubes-release-$ver/
    tar -C /tmp/b/src -cjf /tmp/b/SOURCES/qubes-release-$ver.tar.bz2 qubes-release-$ver
    sed -e "s/@VERSION@/$ver/g" -e "s/@REL@/$rel/g" -e "s/@CHANGELOG@//" qubes-release.spec.in > /tmp/b/SPECS/qubes-release.spec
    rpmbuild -bb --define "_topdir /tmp/b" --define "dist .fc41" /tmp/b/SPECS/qubes-release.spec 2>&1 | tail -5
    mkdir -p /w/out/$br && cp /tmp/b/RPMS/noarch/*.rpm /w/out/$br/
    for r in /w/out/$br/qubes-release-[0-9]*.rpm; do echo "== $r"; rpm -qlp "$r" | grep rpm-gpg; rpm -qp --scripts "$r"; done
    for f in RPM-GPG-KEY-*; do echo "$f $(gpg --show-keys --with-colons $f 2>/dev/null | awk -F: '/^pub/{print tolower(substr($5,9))}')"; done
done
# dummy qubes-repo-devel for the opt-in branch test
mkdir -p /tmp/d/SPECS
cat > /tmp/d/SPECS/d.spec <<'S'
Name: qubes-repo-devel
Version: 0
Release: 0.test
Summary: dummy stand-in for the opt-in check
License: GPLv2
BuildArch: noarch
%description
dummy
%files
S
rpmbuild -bb --define "_topdir /tmp/d" /tmp/d/SPECS/d.spec 2>&1 | tail -1
cp /tmp/d/RPMS/noarch/*.rpm /w/out/
EOF

podman run --rm -v "$W:/w:Z" registry.fedoraproject.org/fedora:41 bash /w/inner.sh
ls -lR out
