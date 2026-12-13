#!/bin/bash
# in-container RPM build: rpm-build.sh <branch> <release-tag>
set -eu
BR=$1; REL=$2
rm -rf /tmp/src /tmp/b && mkdir -p /tmp/b/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
git clone -q /w/qubes-manager /tmp/src && cd /tmp/src && git checkout -q "$BR"
V=$(cat version)
echo "building qubes-manager $V-$REL from $BR $(git log -1 --format='%H %s')"
git archive --prefix=qubes-manager-$V/ -o /tmp/b/SOURCES/qubes-manager-$V.tar.gz HEAD
CL="* $(date -u '+%a %b %d %Y') faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - $V-$REL\n- test build of $BR ($(git log -1 --format=%h))"
sed -e "s/@VERSION@/$V/" -e "s/@REL@/$REL/" -e "s|@CHANGELOG@|$CL|" rpm_spec/qmgr.spec.in > /tmp/b/SPECS/qmgr.spec
rpmbuild --quiet --define "_topdir /tmp/b" -ba /tmp/b/SPECS/qmgr.spec
mkdir -p /w/rpms && cp -v /tmp/b/RPMS/noarch/*.rpm /tmp/b/SRPMS/*.rpm /w/rpms/
