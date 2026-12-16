#!/bin/bash
ID=smoke
. /work/harness/worker-common.sh
TAG=main
set_variant verbose
export U22_BUILD=$TAG U22_TRACE=1
start_x
for s in basic tray copy paste stale imgcopy imgpaste wm screen mfn; do
  echo "=== seed-$s"
  timeout 60 /work/build/$TAG/guid_fuzz -timeout=30 /work/seeds/seed-$s 2>&1 | grep -v '^\(ErrorHandler\|  *\(Major\|Minor\|Resource\|Failed\|Current\|Value\|AtomID\)\|INFO\|Running\|Executed\|\*\*\*\|cannot lookup\)' | cut -c1-170 | head -60
done
stop_x
echo "=== modules"; /work/build/$TAG/guid_fuzz -runs=0 2>&1 | grep -i 'loaded\|counters' | head
