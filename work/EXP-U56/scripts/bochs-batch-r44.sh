#!/bin/sh
set -u
D=/srv/qubes-lab/runs/EXP-U56/bochs
run() { sh "$D/bochs-run.sh" "$@" 2>&1; }
run r44dev test-pv64-pv-ldt-return 1 600
run r44dev test-pv64-pv-ldt-return-2vcpu 1 900 2
run r44dev test-pv64-pv-ldt-return 0 600
run r44dev test-pv64-pv-ldt-return-2vcpu 0 900 2
run stock test-pv64-pv-iopl 1 300 1 hypercall
run stock test-pv64-pv-iopl 1 300 1 vmassist
run stock test-pv64-pv-iopl 0 300 1 hypercall
run stock test-pv64-pv-iopl 0 300 1 vmassist
run stock test-pv64-xsa-296 1 300 2
run stock test-pv64-xsa-296 0 300 2
echo BATCH-END
