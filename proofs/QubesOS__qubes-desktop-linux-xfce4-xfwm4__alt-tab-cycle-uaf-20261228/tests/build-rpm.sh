#!/bin/bash
# Build the xfwm4 RPM from xfwm4.spec.in with rpmbuild -bb on Fedora 41. The
# patches that go into SOURCES are the ones the rendered spec lists, so a wrong
# Patch line fails the build.
#
# Usage (inside the build container, /work is the lane directory):
#   build-rpm.sh <name> <spec.in> <tarball> <patch dir> <version file> <rel file>
#
# Result: /work/rpmbuild-<name>/RPMS/x86_64/xfwm4-<version>-<rel>.fc41.x86_64.rpm
set -eu

NAME="$1"
SPEC_IN="$2"
TARBALL="$3"
PATCHDIR="$4"
VERSION="$(cat "$5")"
REL="$(cat "$6")"

TOP="/work/rpmbuild-${NAME}"
SPEC="$TOP/SPECS/xfwm4.spec"

rm -rf "$TOP"
mkdir -p "$TOP"/BUILD "$TOP"/BUILDROOT "$TOP"/RPMS "$TOP"/SOURCES "$TOP"/SPECS "$TOP"/SRPMS
sed -e "s/@VERSION@/${VERSION}/" -e "s/@REL@/${REL}/" \
    -e 's/@CHANGELOG@/* Mon Dec 28 2026 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - 1000:test\n- Test build/' \
    "$SPEC_IN" > "$SPEC"
cp "$TARBALL" "$TOP/SOURCES/"
for p in $(awk '/^Patch[0-9]+:/ { print $2 }' "$SPEC"); do
    cp "$PATCHDIR/$p" "$TOP/SOURCES/"
done

rpmbuild -bb --define "_topdir $TOP" "$SPEC" > "/work/build/rpm-${NAME}.log" 2>&1
echo "rpmbuild rc=0"
ls -l "$TOP"/RPMS/x86_64/
