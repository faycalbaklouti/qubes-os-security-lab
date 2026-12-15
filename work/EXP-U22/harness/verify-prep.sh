#!/bin/bash
# host side (aws4): patched source trees for the before/after runs, then the container run
set -e
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
B=$W/build
mkdir -p $B/v $W/out-verify
for n in main 4.3.21; do
  rm -rf $B/v/agent-$n-f01; cp -a $B/agent-src-$n $B/v/agent-$n-f01
  ( cd $B/v/agent-$n-f01 && patch -p1 --no-backup-if-mismatch < $W/harness/f01-agent-map-attr.patch )
done
rm -rf $B/v/guid-main-h03 $B/v/guid-r43-h03; cp -a $B/src-main $B/v/guid-main-h03; cp -a $B/src-4.3.20 $B/v/guid-r43-h03
( cd $B/v/guid-main-h03 && patch -p1 --no-backup-if-mismatch < $W/harness/h03-main.patch )
( cd $B/v/guid-r43-h03 && patch -p1 --no-backup-if-mismatch < $W/harness/h03-r43.patch )
cd $W
taskset -c 26-31 podman run --rm --device /dev/zero:/dev/xen/gntdev -v $W/harness:/work/harness:ro -v $W/build:/work/build -v $W/src:/src:ro \
  -v $W/seeds:/work/seeds:ro -v $W/seeds-agent:/work/seeds-agent:ro -v $W/seeds-agent-r43:/work/seeds-agent-r43:ro -v $W/out-verify:/out \
  localhost/u22-fuzz:f41b bash /work/harness/verify-findings.sh
