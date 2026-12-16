#!/bin/bash
# Compares the built packages: file list and scriptlets, for each pair (old -> new), and writes each
# %posttrans to /t/out for sh -n and ShellCheck.
set -u
dnf -q -y install diffutils >/dev/null 2>&1
cd /t/rpm
show() { rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' "$1"; }
pkg() { ls "$1"/qubes-release-[0-9]*.noarch.rpm; }
for d in r43stock r43rev15 r43rev mainstock mainrev15 mainrev; do echo "== $d: $(show $(pkg $d)) sha256 $(sha256sum $(pkg $d) | cut -c1-16)"; done
for pair in "r43stock r43rev" "mainstock mainrev" "r43rev15 r43rev" "mainrev15 mainrev"; do
    set -- $pair
    a=$(pkg $1); b=$(pkg $2)
    echo; echo "######## $1 -> $2"
    echo "--- file list (rpm -qlp), diff:"
    diff <(rpm -qlp "$a") <(rpm -qlp "$b") && echo "  identical: $(rpm -qlp "$a" | wc -l) files"
    echo "--- notes package file list, diff:"
    diff <(rpm -qlp $(ls $1/qubes-release-notes-*.rpm)) <(rpm -qlp $(ls $2/qubes-release-notes-*.rpm)) && echo "  identical"
    echo "--- scriptlets (rpm -qp --scripts), diff:"
    diff <(rpm -qp --scripts "$a") <(rpm -qp --scripts "$b") && echo "  identical"
done
mkdir -p /t/out
for d in r43rev mainrev r43rev15 mainrev15 r43stock mainstock; do rpm -qp --qf '%{POSTTRANS}\n' $(pkg $d) > /t/out/posttrans-$d.sh; done
echo; echo "######## key files shipped by r43rev and mainrev"
for d in r43rev mainrev; do echo "-- $d"; rpm -qlp $(pkg $d) | grep rpm-gpg | sed 's/^/  /'; done
echo; echo "######## sh -n on each new %posttrans"
for d in r43rev mainrev; do sh -n /t/out/posttrans-$d.sh && echo "  $d: sh -n ok"; done
echo "######## devel key and qubes-repo-devel in each %posttrans"
for d in r43rev mainrev; do echo "  $d: $(grep -c -e qubes-repo-devel -e 1cbe626c /t/out/posttrans-$d.sh) lines"; done
echo COMPARE-DONE
