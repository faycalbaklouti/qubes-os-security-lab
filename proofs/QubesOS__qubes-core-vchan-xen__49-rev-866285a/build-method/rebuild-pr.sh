#!/bin/bash
# Rebuild only the arms whose source changed (base = main is unchanged).
set -u
WORK=${WORK:?set WORK to a scratch directory}
B=$WORK/build
source <(sed -n '/^one() {/,/^}/p' "$B/run-builds.sh")
SRC=$WORK/qubes-core-vchan-xen
for fv in 41 44; do
  one pr rv3-pr "$fv" ".fc$fv.rv3pr" &
  one rev rv3-rev "$fv" ".fc$fv.rv3rev" &
  wait
done
one prrfc rv3-pr 44 ".fc44.rv3prrfc" rfc
echo ALL_BUILDS_DONE
