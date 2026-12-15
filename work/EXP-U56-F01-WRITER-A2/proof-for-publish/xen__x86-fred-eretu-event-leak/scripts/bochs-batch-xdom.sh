#!/bin/sh
set -u
D=${D:-$(pwd)}
run() { sh "$D/scripts/bochs-xdom-run.sh" "$@" 2>&1; }
run stock 1 2400
run fixed 1 2400
run reverted 1 2400
run stock 0 2400
[ -f "$D/arms/xen-4.22.0-r44dev.gz" ] && run r44dev 1 2400
echo BATCH-END
