#!/bin/bash
# K1b: build qubes-shared-folders RPMs the way doc/building-from-source.md does (p9 srpms -> rpms -> qubes-shared-folders),
# with rpmbuild in a clean Fedora container instead of mock. usage: sf-build.sh <fedora-release> <stock|patched>
set -ex
REL=$1; K=$2
W=/srv/qubes-lab/runs/completion-20261212/K1b-e2e-community-kits/work/sf
mkdir -p $W/out-$REL-$K
podman run --rm -v $W:/w:Z registry.fedoraproject.org/fedora:$REL bash -c "
set -ex
rb() { # rpmbuild --rebuild with dynamic BuildRequires, like mock does
  for i in 1 2 3 4; do
    rm -f ~/rpmbuild/SRPMS/*.buildreqs.nosrc.rpm
    rpmbuild -rr \"\$1\" >> \"\$2\" 2>&1 && break
    dnf -y -q builddep ~/rpmbuild/SRPMS/*.buildreqs.nosrc.rpm >/dev/null
  done
  rpmbuild --rebuild \"\$1\" >> \"\$2\" 2>&1
}
dnf -y -q install rpm-build gawk tar wget git make 'dnf-command(builddep)' rust-packaging >/dev/null
mkdir -p ~/rpmbuild/{SOURCES,SPECS}
for dep in p9_wire_format_derive-fedora-packaging p9-fedora-packaging; do
  cp -a /w/\$dep /tmp/\$dep; cd /tmp/\$dep
  url=\$(rpmspec -P *.spec | grep ^Source: | awk '{print \$2}'); fn=\$(basename \"\$url\")
  wget -q -U 'cargo/1.32.0 (8610973aa 2019-01-02)' -O \"\$fn\" \"\$url\"
  rpmbuild --define '_srcrpmdir ./' --define '_sourcedir ./' -bs *.spec
  dnf -y -q builddep ./*.src.rpm >/dev/null
  rb ./*.src.rpm /w/out-$REL-$K/build-\$dep.log
  dnf -y -q install ~/rpmbuild/RPMS/noarch/*.rpm >/dev/null
done
cp -a /w/$K /tmp/sf; cd /tmp/sf; make srpm > /dev/null
dnf -y -q builddep ./qubes-shared-folders-*.src.rpm >/dev/null
rb \$(ls ./qubes-shared-folders-*.src.rpm) /w/out-$REL-$K/build-qubes-shared-folders.log
cp ~/rpmbuild/RPMS/*/qubes-shared-folders* ~/rpmbuild/RPMS/*/rust-p9* /w/out-$REL-$K/
"
ls -la $W/out-$REL-$K
