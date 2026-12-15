#!/bin/bash
# build-rpm.sh <git-ref> <release> <outdir>: build xfce4-settings-qubes from a git ref like the Qubes builder does (spec.in -> spec, git archive tarball, rpmbuild on Fedora 41)
set -euo pipefail
REPO=/srv/qubes-lab/runs/IF9/work/qubes-desktop-linux-xfce4
REF=$1; REL=$2; OUT=$3
VER=$(git -C $REPO show $REF:version)
SHA=$(git -C $REPO rev-parse $REF)
B=$(mktemp -d /srv/qubes-lab/runs/IF9/build.XXXX)
mkdir -p $B/SOURCES $B/SPECS $OUT
git -C $REPO archive --prefix=xfce4-settings-qubes-$VER/ -o $B/SOURCES/xfce4-settings-qubes-$VER.tar.gz $REF
git -C $REPO show $REF:xfce4-settings-qubes.spec.in > $B/SPECS/in.spec
VER=$VER REL=$REL SHA=$SHA B=$B python3 - <<'PY'
import os, time
b=os.environ['B']; s=open(b+'/SPECS/in.spec').read()
cl='* %s faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - %s-%s\n- test build of %s\n' % (time.strftime('%a %b %d %Y', time.gmtime()), os.environ['VER'], os.environ['REL'], os.environ['SHA'])
s=s.replace('@VERSION@', os.environ['VER']).replace('@REL@', os.environ['REL']).replace('@CHANGELOG@', cl)
open(b+'/SPECS/xfce4-settings-qubes.spec','w').write(s)
PY
nice -n 19 podman run --rm -v $B:/b:Z registry.fedoraproject.org/fedora:41 bash -c "dnf -y -q install rpm-build make >/dev/null 2>&1 && rpmbuild --define '_topdir /b' --define 'dist .fc41' -bb /b/SPECS/xfce4-settings-qubes.spec 2>&1 | tail -5"
cp $B/RPMS/noarch/*.rpm $OUT/
echo "built $REF ($SHA) -> $(ls $B/RPMS/noarch/)"
rm -rf $B
