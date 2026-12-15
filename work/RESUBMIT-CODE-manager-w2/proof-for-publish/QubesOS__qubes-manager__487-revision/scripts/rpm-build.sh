#!/bin/bash
# in-container RPM build from the package's own spec file: rpm-build.sh <ref> <release>
set -eu
REF=$1; REL=$2
rm -rf /tmp/src /tmp/b && mkdir -p /tmp/b/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
git clone -q /w/src/qubes-manager /tmp/src && cd /tmp/src && git checkout -q "$REF"
V=$(cat version)
SPEC=rpm_spec/qmgr.spec.in
NAME=$(sed -n 's/^Name:[[:space:]]*//p' $SPEC | head -1)
echo "building $NAME $V-$REL from $REF $(git log -1 --format='%H %s')"
git archive --prefix=$NAME-$V/ -o /tmp/b/SOURCES/$NAME-$V.tar.gz HEAD
{
  sed -e "s/@VERSION@/$V/" -e "s/^Release:.*/Release:\t$REL%{?dist}/" -e "/@CHANGELOG@/d" $SPEC
  echo "* $(date -u '+%a %b %d %Y') faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - $V-$REL"
  echo "- test build of $REF ($(git log -1 --format=%h))"
} > /tmp/b/SPECS/pkg.spec
grep -n "^Version\|^Release" /tmp/b/SPECS/pkg.spec
rpmbuild --quiet --nodeps --define "_topdir /tmp/b" -ba /tmp/b/SPECS/pkg.spec
mkdir -p /w/rpms && cp -v /tmp/b/RPMS/noarch/*.rpm /w/rpms/
