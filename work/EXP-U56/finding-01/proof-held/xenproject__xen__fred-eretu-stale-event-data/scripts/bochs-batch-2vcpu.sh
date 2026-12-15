#!/bin/sh
set -u
D=${D:-$(pwd)}
T=test-pv64-pv-ldt-return-2vcpu
sh "$D/scripts/bochs-run.sh" stock "$T" 1 900 2 2>&1
sh "$D/scripts/bochs-run.sh" fixed "$T" 1 900 2 2>&1
sh "$D/scripts/bochs-run.sh" reverted "$T" 1 900 2 2>&1
sh "$D/scripts/bochs-run.sh" stock "$T" 0 900 2 2>&1
echo BATCH-END
