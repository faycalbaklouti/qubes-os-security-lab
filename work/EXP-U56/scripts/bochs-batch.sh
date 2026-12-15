#!/bin/sh
set -u
D=/srv/qubes-lab/runs/EXP-U56/bochs
run() { sh "$D/bochs-run.sh" "$@" 2>&1; }
run stock test-pv64-pv-ldt-return 1 600
run fixed test-pv64-pv-ldt-return 1 600
run reverted test-pv64-pv-ldt-return 1 600
run stock test-pv64-pv-ldt-return 0 600
run fixed test-pv64-pv-ldt-return 0 600
run stock test-pv64-selftest 1 600
run fixed test-pv64-selftest 1 600
run fixed test-pv64-example 1 600
echo BATCH-END
