#!/bin/bash
# Builds thunderbird-qubes in a Fedora 41 container and lists where the
# package installs the Mozilla files.
# usage: check_thunderbird.sh REPO REV
#   REPO     checkout of qubes-app-thunderbird
#   REV      commit to build
# CONTAINER_IMAGE may name another Fedora 41 image, and CONTAINER_TOOL another
# container tool than docker.
REPO="$1"
REV="$2"
TOOL="${CONTAINER_TOOL:-docker}"
IMAGE="${CONTAINER_IMAGE:-fedora:41}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAILED=0
check() {
    if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; FAILED=1; fi
}

VERSION="$(git -C "$REPO" show "$REV:version")"
mkdir -p "$TMP/SOURCES"
git -C "$REPO" archive --prefix="thunderbird-qubes-$VERSION/" "$REV" |
    gzip > "$TMP/SOURCES/thunderbird-qubes-$VERSION.tar.gz"
git -C "$REPO" show "$REV:rpm_spec/thunderbird-qubes.spec.in" |
    sed -e "s/@VERSION@/$VERSION/" -e 's/@CHANGELOG@//' > "$TMP/thunderbird-qubes.spec"

"$TOOL" run --rm -v "$TMP:/work:Z" "$IMAGE" bash -c '
    dnf -y -q install rpm-build make > /dev/null 2>&1
    rpm --version
    rpmbuild -bb --nodeps --define "dist .fc41" --define "_topdir /work/top" \
        --define "_sourcedir /work/SOURCES" /work/thunderbird-qubes.spec > /work/build.log 2>&1 \
        || { tail -20 /work/build.log; exit 1; }
    cd /work/top/RPMS
    for rpm in */*.rpm; do
        echo "package: $(basename "$rpm")"
        rpm -qlp "$rpm" | grep mozilla
    done
    dnf -y -q install dnf-plugins-core > /dev/null 2>&1
    echo "directory of the thunderbird package for this extension id:"
    dnf repoquery -q -l thunderbird | grep "mozilla/extensions/{3550f703"
' > "$TMP/out.txt" 2>&1
cat "$TMP/out.txt"

check "package is built for x86_64" 'grep -q "^package: thunderbird-qubes-.*\.x86_64\.rpm" "$TMP/out.txt"'
check "extension is under /usr/lib64/mozilla/extensions" \
    'grep -q "^/usr/lib64/mozilla/extensions/{3550f703-e582-4d05-9a08-453d09bdfdc6}/qubes-attachment@qubes-os.org/manifest.json" "$TMP/out.txt"'
check "native messaging manifest is under /usr/lib64/mozilla/native-messaging-hosts" \
    'grep -q "^/usr/lib64/mozilla/native-messaging-hosts/qubes.attachments.json" "$TMP/out.txt"'
check "thunderbird itself owns the extension directory under /usr/lib64" \
    'grep -q "^/usr/lib64/mozilla/extensions/{3550f703-e582-4d05-9a08-453d09bdfdc6}$" "$TMP/out.txt"'
check "nothing is installed under /usr/lib/mozilla" '! grep -q "^/usr/lib/mozilla" "$TMP/out.txt"'
exit $FAILED
