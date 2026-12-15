#!/bin/bash
# usage: F41=<Fedora 41 image> F44=<Fedora 44 image> run-all.sh <dir>
# <dir> holds trees/<name> (the source trees), deps/ (the three Qubes repositories the tests import),
# ctr/ (these scripts) and rpms/ (the official package); logs go to <dir>/logs.
set -u
L=$(realpath "$1")
cd $L
run() { nice -n 5 podman run --rm "$@"; }

for image in fedora41:$F41 fedora44:$F44; do
    for tree in main-with-new-tests fix fix-reverted fix-without-span fix-without-pre-wrap fix-all-records-red; do
        log=$L/logs/unit-arms/${image%%:*}-$tree.log
        run -v $L/trees/$tree:/src/$tree:ro -v $L/deps:/deps:ro -v $L/ctr:/ctr:ro ${image#*:} \
            /ctr/enter.sh $tree /ctr/unit-arm.sh $tree > $log 2>&1
        echo "UNIT ${image%%:*} $tree: $(grep -E '^=+ .*(passed|failed).* =+$' $log | sed -E 's/^=+ (.*) =+$/\1/')"
    done
done

ci() {
    tree=$1; image=$2; tag=$3; out=$L/logs/$tag
    mkdir -p $out; rm -f $out/*.log $out/*.txt
    {
        run -e NO_MAKE=1 -v $L/trees/$tree:/src/$tree:ro -v $L/deps:/deps:ro -v $L/ctr:/ctr:ro -v $out:/out $image \
            /ctr/enter.sh $tree /ctr/ci.sh pylint 2>&1 | cut -c1-200
        run -v $L/trees/$tree:/src/$tree:ro -v $L/deps:/deps:ro -v $L/ctr:/ctr:ro -v $out:/out $image \
            /ctr/enter.sh $tree bash -c '/ctr/ci.sh tests; /ctr/ci.sh screenshots' 2>&1 | cut -c1-200
    } > $out/summary.txt
    echo "CI $tag: $(grep -E 'rated at|result lines|screenshots exit' $out/summary.txt | tr '\n' ' ')"
}
ci fix $F44 ci-fedora44-fix &
ci fix $F41 ci-fedora41-fix &
ci release4.3-backport $F41 ci-fedora41-release4.3-backport &

rm -rf $L/rpms/new; mkdir -p $L/rpms/new
run -e NO_MAKE=1 -v $L/trees/release4.3-backport:/src/r43:ro -v $L/deps:/deps:ro -v $L/ctr:/ctr:ro -v $L/rpms/new:/out $F41 \
    /ctr/enter.sh r43 /ctr/build-rpm.sh .patched 2>&1 | tail -4
if [ -f $L/rpms/new/qubes-manager-4.3.25-1.patched.fc41.noarch.rpm ]; then
    mv $L/rpms/new/qubes-manager-4.3.25-1.patched.fc41.noarch.rpm $L/rpms/new/rpmbuild.log $L/rpms/
    run -v $L/rpms:/rpms:ro -v $L/ctr:/ctr:ro $F41 /ctr/pkgdiff.sh \
        /rpms/qubes-manager-4.3.25-1.fc41.noarch.rpm /rpms/qubes-manager-4.3.25-1.patched.fc41.noarch.rpm > $L/rpms/package-diff.txt 2>&1
    echo "RPM $(sha256sum $L/rpms/qubes-manager-4.3.25-1.patched.fc41.noarch.rpm | cut -c1-64) package-diff lines: $(wc -l < $L/rpms/package-diff.txt)"
else
    echo "RPM BUILD FAILED"
fi
wait
echo "RERUN-TESTS DONE $(date -u +%FT%TZ)"
