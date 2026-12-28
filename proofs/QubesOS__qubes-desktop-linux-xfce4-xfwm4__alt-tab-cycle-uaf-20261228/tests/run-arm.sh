#!/bin/bash
# Host side of arm.sh: one fresh container per arm, the lane directory mounted
# at /work. EXPECT_UAF, EXPECT_CRIT and XFWM4_ENV pass through.
#
# Usage: run-arm.sh <label> <xfwm4 binary or rpm:<rpm file>> <expect> [scenario...]
set -u

LANE=/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab
LABEL="$1"

mkdir -p "$LANE/out"
podman run --rm --name "arm-$LABEL-$$" \
    -e "EXPECT_UAF=${EXPECT_UAF:-}" -e "EXPECT_CRIT=${EXPECT_CRIT:-}" -e "XFWM4_ENV=${XFWM4_ENV:-}" \
    -v "$LANE:/work:Z" localhost/w7-1-02-xfwm4-build:f41 \
    bash /work/tests/arm.sh "$@" 2>&1 | grep -v ' Killed '
exit "${PIPESTATUS[0]}"
