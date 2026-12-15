#!/bin/sh
set -u
D=/srv/qubes-lab/runs/EXP-U56/bochs
T=test-pv64-pv-ldt-return-2vcpu
sh "$D/bochs-run.sh" stock "$T" 1 900 2 2>&1
sh "$D/bochs-run.sh" fixed "$T" 1 900 2 2>&1
sh "$D/bochs-run.sh" reverted "$T" 1 900 2 2>&1
sh "$D/bochs-run.sh" stock "$T" 0 900 2 2>&1
echo BATCH-END
