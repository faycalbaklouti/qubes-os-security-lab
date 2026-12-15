#!/bin/bash
# Compares the files each change touches between the builder job's RPMs and the rpmbuild RPMs that the
# stage-2 images (PR 42) and the initrd hook archives (PR 43) were made from.
set -eu
Q=/work/qb; B=/work/build
x() { local rpm=$1 dir=$2; rm -rf "$dir"; mkdir -p "$dir"; (cd "$dir" && rpm2cpio "$rpm" | cpio -idm --quiet 2>/dev/null); }
T=$(mktemp -d /work/cmp.XXXXXX)
for n in pr42 pr43; do
    qcore=$(find $Q/run-$n/qubes-builder/artifacts -name "anaconda-core-41.35-*.x86_64.rpm" -not -path '*/cache/*' | head -n 1)
    qdracut=$(find $Q/run-$n/qubes-builder/artifacts -name "anaconda-dracut-41.35-*.x86_64.rpm" -not -path '*/cache/*' | head -n 1)
    bcore=$(ls $B/out-$n/anaconda-core-41.35-*.x86_64.rpm | head -n 1)
    bdracut=$(ls $B/out-$n/anaconda-dracut-41.35-*.x86_64.rpm | head -n 1)
    echo "== $n"
    echo "builder job: $(basename $qcore) $(basename $qdracut)"
    echo "rpmbuild:    $(basename $bcore) $(basename $bdracut)"
    x $qcore $T/q-core; x $qdracut $T/q-dracut; x $bcore $T/b-core; x $bdracut $T/b-dracut
    for side in q b; do
        echo "--- $([ $side = q ] && echo 'builder job' || echo 'rpmbuild')"
        (cd $T/$side-core && sha256sum etc/anaconda/profile.d/qubesos.conf usr/share/anaconda/post-scripts/*.ks)
        (cd $T/$side-dracut && sha256sum usr/lib/dracut/modules.d/80anaconda/kickstart-genrules.sh usr/lib/dracut/modules.d/80anaconda/driver-updates-genrules.sh)
    done
    echo "--- whole payload, builder job against rpmbuild (file list and content)"
    diff -rq $T/q-core $T/b-core && echo "anaconda-core: no difference"
    diff -rq $T/q-dracut $T/b-dracut && echo "anaconda-dracut: no difference"
done
rm -rf "$T"
