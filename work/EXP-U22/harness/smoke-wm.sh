#!/bin/bash
ID=smokewm
. /work/harness/worker-common.sh
export U22_WM=1
for TAG in mainwm r43wm; do
  set_variant default
  export U22_BUILD=${TAG%wm}
  start_x
  echo "=== $TAG / default: seeds (wm)"
  mkdir -p /tmp/c-$TAG
  timeout 120 /work/build/$TAG/guid_fuzz -runs=0 -detect_leaks=0 -timeout=30 /tmp/c-$TAG /work/seeds 2>&1 | grep -E "INITED|DONE|ERROR|SUMMARY|U22-|    #[0-9] 0x" | head -12
  stop_x
done
TAG=mainwm; set_variant verbose; export U22_BUILD=main U22_TRACE=1
start_x
for s in basic wm flags menu; do
  echo "=== trace seed-$s (wm)"
  timeout 60 /work/build/$TAG/guid_fuzz -detect_leaks=0 -timeout=30 /work/seeds/seed-$s 2>&1 | grep -v '^\(ErrorHandler\|  *\(Major\|Minor\|Resource\|Failed\|Current\|Value\|AtomID\)\|INFO\|Running\|\*\*\*\|cannot lookup\|Cannot obtain\|Icon size\|Falling\)' | cut -c1-175 | head -44
done
stop_x
