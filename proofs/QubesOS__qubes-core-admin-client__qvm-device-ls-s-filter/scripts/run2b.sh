#!/bin/bash
# Lane IF1: tests-only trees + unit pass 2
set -euo pipefail
W=/srv/e2e/if1/build/w
rm -rf $W/t1-main-plus-klass-test $W/t2-main-plus-ls-s-test
cp -a $W/src-origin_main $W/t1-main-plus-klass-test
cp $W/src-vm-klass-dom0/qubesadmin/tests/vm/properties.py $W/t1-main-plus-klass-test/qubesadmin/tests/vm/properties.py
cp -a $W/src-origin_main $W/t2-main-plus-ls-s-test
cp $W/src-qvm-device-ls-s-filter/qubesadmin/tests/tools/qvm_device.py $W/t2-main-plus-ls-s-test/qubesadmin/tests/tools/qvm_device.py
for t in t1-main-plus-klass-test t2-main-plus-ls-s-test; do echo "== $t differs from main in:"; diff -rq $W/src-origin_main $W/$t | sed "s|$W/||g" || true; done
podman run --rm -v $W:/w:Z -v /srv/e2e/if1/build/inner2.sh:/inner2.sh:ro registry.fedoraproject.org/fedora:41 bash /inner2.sh
echo UNIT2_DONE
