#!/bin/bash
# build-guid.sh <git-ref> <release> <outdir>: build qubes-gui-daemon RPMs from a git ref for Fedora 41 dom0,
# like the Qubes builder does (spec.in placeholders, git archive tarball, rpmbuild), deps from the Qubes R4.3 host repo.
set -euo pipefail
REPO=/srv/qubes-lab/runs/IF9/work/qubes-gui-daemon
REF=$1; REL=$2; OUT=$3
VER=$(git -C $REPO show $REF:version); SHA=$(git -C $REPO rev-parse $REF)
B=$(mktemp -d /srv/qubes-lab/runs/IF9/guid-build/b.XXXX); mkdir -p $B/SOURCES $B/SPECS $OUT
git -C $REPO archive --prefix=qubes-gui-daemon-$VER/ -o $B/SOURCES/qubes-gui-daemon-$VER.tar.gz $REF
git -C $REPO show $REF:rpm_spec/gui-daemon.spec.in > $B/SPECS/in.spec
cp /srv/qubes-lab/runs/IF9/guid-build/RPM-GPG-KEY-qubes-4.3-primary $B/
VER=$VER REL=$REL SHA=$SHA B=$B python3 - <<'PY'
import os, time
b=os.environ['B']; s=open(b+'/SPECS/in.spec').read()
cl='* %s faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - %s-%s\n- test build of %s\n' % (time.strftime('%a %b %d %Y', time.gmtime()), os.environ['VER'], os.environ['REL'], os.environ['SHA'])
assert 'Release:\t1%{dist}' in s
s=s.replace('Release:\t1%{dist}', 'Release:\t%s%%{dist}' % os.environ['REL']).replace('@VERSION@', os.environ['VER']).replace('@BACKEND_VMM@', 'xen').replace('@CHANGELOG@', cl)
open(b+'/SPECS/qubes-gui-daemon.spec','w').write(s)
PY
cat > $B/qubes.repo <<'EOF'
[qubes-host-r4.3]
name=Qubes OS R4.3 host (dom0) packages
baseurl=https://yum.qubes-os.org/r4.3/current/host/fc41
gpgcheck=1
gpgkey=file:///b/RPM-GPG-KEY-qubes-4.3-primary
enabled=1
EOF
nice -n 19 podman run --rm -v $B:/b:Z registry.fedoraproject.org/fedora:41 bash -c '
set -e
cp /b/qubes.repo /etc/yum.repos.d/
dnf -y -q install rpm-build dnf-plugins-core >/dev/null 2>&1
dnf -y -q builddep --define "dist .fc41" /b/SPECS/qubes-gui-daemon.spec 2>&1 | tail -3
rpm -q qubes-gui-common-devel qubes-libvchan-xen-devel xen-devel 2>&1
rpmbuild --define "_topdir /b" --define "dist .fc41" -bb /b/SPECS/qubes-gui-daemon.spec > /b/rpmbuild.log 2>&1 || { tail -40 /b/rpmbuild.log; exit 1; }
tail -3 /b/rpmbuild.log'
cp $B/RPMS/*/*.rpm $OUT/ && cp $B/rpmbuild.log $OUT/rpmbuild-$REL.log
echo "built $REF ($SHA) -> $(cd $B/RPMS && ls */)"
rm -rf $B
