#!/bin/bash
ID=st
. /work/harness/worker-common.sh
TAG=main; set_variant default; export U22_BUILD=$TAG
start_x
for s in /work/seeds/seed-*; do
  a=$(date +%s%N); timeout 60 /work/build/$TAG/guid_fuzz -detect_leaks=0 -close_fd_mask=3 $s > /tmp/o.txt 2>&1; rc=$?; b=$(date +%s%N)
  echo "$(basename $s) rc=$rc ms=$(( (b - a) / 1000000 )) $(grep -o 'Executed.*' /tmp/o.txt)"
done
stop_x
