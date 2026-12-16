#!/bin/bash
# gui-fuzz (inside the container): log-level-2 trace of one slow input, window-manager model on.
# usage: slow-trace.sh <build-tag> <kind> <file> <out-prefix>
TAG=$1; KIND=$2; F=$3; O=$4
ID=slow-$$
. /work/harness/worker-common.sh
set_variant verbose
export U22_BUILD=$KIND U22_WM=1 U22_TRACE=1
start_x
timeout 100 /work/build/$TAG/guid_fuzz -detect_leaks=0 -timeout=90 "$F" > $O.log 2>&1
echo "rc=$? tag=$TAG" >> $O.log
stop_x
echo "== $TAG $(basename $F): $(wc -l < $O.log) lines, $(grep -a -o -m1 -E 'Executed .* in [0-9]+ ms' $O.log | grep -o -E '[0-9]+ ms')"
echo "-- line classes (numbers folded)"
grep -a -v "^ErrorHandler\|^  *\(Major\|Minor\|Resource\|Failed\|Current\|Value\)\|^INFO\|cannot lookup" $O.log \
  | sed -E 's/-?[0-9]+/N/g; s/0xN[0-9a-f]*/0xW/g' | cut -c1-150 | sort | uniq -c | sort -rn | head -14
echo "-- U22-OUT message types sent to the agent"
grep -a -o "U22-OUT type=[0-9]*" $O.log | sort | uniq -c | sort -rn | head -6
echo "-- first 44 lines of the repeating part"
n=$(grep -a -n -m1 "Something moved/resized override-redirect window" $O.log | cut -d: -f1)
[ -n "$n" ] && sed -n "$((n > 12 ? n - 12 : 1)),$((n + 32))p" $O.log | cut -c1-215
