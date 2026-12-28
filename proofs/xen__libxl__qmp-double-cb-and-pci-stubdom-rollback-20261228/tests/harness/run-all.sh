#!/bin/sh
set -eu

W="/tmp/libxl-harness"
HARNESS="$W/tests/harness"

for tree in staging qubes; do
    for variant in base fixA fixB fixB2 fixAB; do
        echo "================================================================================"
        echo "BUILD & RUN: $tree-$variant"
        echo "================================================================================"
        sh "$HARNESS/build.sh" "$tree" "$variant"
        set +e
        sh "$HARNESS/run-tests.sh" "$tree" "$variant"
        rc=$?
        set -e
        echo "Exit status ($tree-$variant): $rc"
        echo ""
    done
done
