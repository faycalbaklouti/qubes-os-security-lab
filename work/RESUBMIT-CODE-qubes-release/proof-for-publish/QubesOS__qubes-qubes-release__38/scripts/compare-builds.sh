#!/bin/bash
# Compares the built packages: file list and scriptlets, stock against revision, for each branch.
set -u
dnf -q -y install diffutils >/dev/null 2>&1
cd /t/rpm
for d in r43stock r43rev mainstock mainrev; do echo "== $d"; ls $d; done
show() { rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' "$1"; }
for pair in "r43stock r43rev" "mainstock mainrev"; do
    set -- $pair
    a=$(ls $1/qubes-release-[0-9]*.noarch.rpm); b=$(ls $2/qubes-release-[0-9]*.noarch.rpm)
    echo; echo "######## $(show $a) -> $(show $b)"
    echo "--- file list (rpm -qlp), diff:"
    diff <(rpm -qlp "$a") <(rpm -qlp "$b") && echo "  identical: $(rpm -qlp "$a" | wc -l) files"
    echo "--- key files shipped:"; rpm -qlp "$b" | grep rpm-gpg | sed 's/^/  /'
    echo "--- scriptlets (rpm -qp --scripts), diff:"
    diff <(rpm -qp --scripts "$a") <(rpm -qp --scripts "$b")
done
echo; echo "######## %posttrans of mainrev (devel release)"; rpm -qp --qf '%{POSTTRANS}\n' $(ls mainrev/qubes-release-[0-9]*.noarch.rpm)
echo; echo "######## sh -n on each %posttrans"
for d in r43rev mainrev; do f=$(ls $d/qubes-release-[0-9]*.noarch.rpm); rpm -qp --qf '%{POSTTRANS}\n' "$f" > /tmp/pt.sh; sh -n /tmp/pt.sh && echo "  $d: sh -n ok"; done
