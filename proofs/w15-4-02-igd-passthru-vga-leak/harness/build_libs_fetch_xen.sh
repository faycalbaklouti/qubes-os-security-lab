#!/bin/bash
# Incremental tools/libs build (compile and link, -Werror as the tree sets it) of the
# three libxl trees at their final commits, then the Xen release tarballs that the
# rpmbuild -bp check needs.
. <workdir>/env.sh
for pair in "xen-4.19-tree:xen-4.19-tree-libs.log" "xen-4.22-tree:xen-4.22-tree-libs.log" "xen-staging:staging-make-libs.log"; do
    tree=${pair%%:*}; log=${pair##*:}
    cd $W/work/$tree
    touch tools/libs/light/libxl_pci.c
    make -j8 -C tools/libs > $W/logs/$log 2>&1 && rc=0 || rc=$?
    echo "$tree: tools/libs make exit=$rc warnings/errors=$(grep -ciE ' warning:| error:' $W/logs/$log) commit=$(git rev-parse HEAD)"
done
mkdir -p $W/work/rpm && cd $W/work/rpm
for v in 4.19.6 4.22.1; do
    [ -s xen-$v.tar.gz ] || curl -sS -m 250 -O https://downloads.xenproject.org/release/xen/$v/xen-$v.tar.gz
    ls -la xen-$v.tar.gz | awk '{print $5, $9}'
    gzip -t xen-$v.tar.gz && echo "xen-$v.tar.gz: gzip OK"
done
echo LIBS_AND_TARBALLS_DONE
