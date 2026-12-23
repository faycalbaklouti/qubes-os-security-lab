#!/usr/bin/env bash
set -euo pipefail

WORKDIR="<lanes>/QUBES-HARNESS-VAR25-28/work/var28"
TREES="<lanes>/qubeswave/trees"

for rel in r44 r43; do
    log="$WORKDIR/var28-$rel.log"
    unshare -m sh -c "
        set -eu
        mount -t tmpfs -o size=16m tmpfs /run
        python3 \"$WORKDIR/run_var28.py\" \"$rel\" \"$TREES/$rel/qubes-core-qrexec\"
    " 2>&1 | tee "$log"
done
