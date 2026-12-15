#!/bin/sh
set -u
D=/srv/qubes-lab/runs/EXP-U56/bochs
sh "$D/bochs-xdom-run.sh" fixed 1 2400 2>&1
sh "$D/bochs-xdom-run.sh" stock 0 2400 2>&1
sh "$D/bochs-xdom-run.sh" r44dev 1 2400 2>&1
sh "$D/bochs-xdom-run.sh" reverted 1 2400 2>&1
echo BATCH-END
