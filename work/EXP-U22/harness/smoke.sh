#!/bin/bash
ID=smoke
. /work/harness/worker-common.sh
for TAG in r43 main; do
  for VAR in default verbose; do
    set_variant $VAR
    export U22_BUILD=$TAG
    start_x
    echo "=== $TAG / $VAR: seeds"
    mkdir -p /tmp/c-$TAG
    timeout 120 /work/build/$TAG/guid_fuzz -runs=0 -timeout=30 /tmp/c-$TAG /work/seeds 2>&1 | grep -v '^\(ErrorHandler\|  *\(Major\|Minor\|Resource\|Failed\|Current\|Value\|AtomID\)\)' | tail -12
    echo "rc=$?"
    stop_x
  done
done
echo "=== xvfb log"; tail -5 /out/logs/xvfb-smoke.log
