#!/bin/bash
set -euo pipefail
echo "## container: $(cat /etc/fedora-release) FC=$FC"
dnf -q -y install rpm-build git cpio diffutils ShellCheck >/dev/null 2>&1
rpm -q rpm-build ShellCheck | paste -sd' '
git config --global --add safe.directory '*'
rpm --import /work/keys/qubes-release-4.2-signing-key.asc
rpm --import /work/keys/qubes-release-4.3-signing-key.asc
for f in /work/official/*.fc$FC.noarch.rpm; do rpm -K "$f"; done

build() {
    local ref=$1 rel=$2 t ver
    ver=$(git -C /work/src.git show "$ref:version")
    t=$(mktemp -d)
    mkdir -p "$t/rpmbuild/SOURCES" "$t/rpmbuild/SPECS"
    git -C /work/src.git archive --format=tar --prefix="qubes-dist-upgrade-$ver/" "$ref" \
        | gzip -n > "$t/rpmbuild/SOURCES/qubes-dist-upgrade-$ver.tar.gz"
    git -C /work/src.git show "$ref:qubes-dist-upgrade.spec.in" \
        | sed -e "s/@VERSION@/$ver/g" -e "s/^Release:.*/Release:\t$rel%{?dist}/" -e '/^@CHANGELOG@$/d' \
        > "$t/rpmbuild/SPECS/qubes-dist-upgrade.spec"
    if ! rpmbuild --define "_topdir $t/rpmbuild" -bb "$t/rpmbuild/SPECS/qubes-dist-upgrade.spec" \
            > "/work/logs/rpmbuild-$rel.fc$FC.log" 2>&1; then
        tail -30 "/work/logs/rpmbuild-$rel.fc$FC.log"
        exit 1
    fi
    echo "rpmbuild $rel.fc$FC: ok, warning lines: $(grep -c -i warning "/work/logs/rpmbuild-$rel.fc$FC.log" || true)"
    find "$t/rpmbuild/RPMS" -name 'qubes-dist-upgrade-[0-9]*.rpm' -exec cp {} /work/out/ \;
    rm -rf "$t"
}

unpack() {
    local d
    d=$(mktemp -d)
    (cd "$d" && rpm2cpio "$1" | cpio -idm --quiet)
    echo "$d"
}

build "$BASE" 1.0.main
build "$HEAD" 1.1.pr26
O=$(unpack "/work/official/qubes-dist-upgrade-4.2.5-1.fc$FC.noarch.rpm")
M=$(unpack "/work/out/qubes-dist-upgrade-4.2.5-1.0.main.fc$FC.noarch.rpm")
P=$(unpack "/work/out/qubes-dist-upgrade-4.2.5-1.1.pr26.fc$FC.noarch.rpm")
S=usr/lib/qubes/qubes-dist-upgrade-r4.3.sh

echo "--- official fc$FC package against the rebuild of main (same procedure as the patched build):"
diff -r "$O" "$M" && echo "identical payload"
echo "--- official fc$FC package against the patched build:"
diff -r -q "$O" "$P" | sed -E 's#/tmp/tmp\.[A-Za-z0-9]+/##g' || true
echo "--- the differing file:"
diff -u "$O/$S" "$P/$S" | cut -c1-150 | sed -E 's#/tmp/tmp\.[A-Za-z0-9]+/##g' || true
echo "--- file list and requires:"
diff <(rpm -qpl "/work/official/qubes-dist-upgrade-4.2.5-1.fc$FC.noarch.rpm") \
     <(rpm -qpl "/work/out/qubes-dist-upgrade-4.2.5-1.1.pr26.fc$FC.noarch.rpm") && echo "same file list"
diff <(rpm -qpR "/work/official/qubes-dist-upgrade-4.2.5-1.fc$FC.noarch.rpm" | sort) \
     <(rpm -qpR "/work/out/qubes-dist-upgrade-4.2.5-1.1.pr26.fc$FC.noarch.rpm" | sort) && echo "same requires"
echo "--- bash -n and shellcheck on the packaged r4.3 script:"
bash -n "$P/$S" && echo "bash -n ok"
for lvl in warning style; do
    o=$(shellcheck -S $lvl -f gcc "$O/$S" | grep -c 'SC[0-9]' || true)
    p=$(shellcheck -S $lvl -f gcc "$P/$S" | grep -c 'SC[0-9]' || true)
    echo "shellcheck -S $lvl findings: official=$o patched=$p"
done
echo "official: $(sha256sum < "$O/$S" | cut -d' ' -f1)  $S"
echo "patched:  $(sha256sum < "$P/$S" | cut -d' ' -f1)  $S"
