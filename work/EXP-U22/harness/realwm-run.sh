#!/bin/bash
set -e
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
cd $W; mkdir -p out-verify
bash $W/harness/build-wm2.sh
taskset -c 26-31 podman run --rm --device /dev/zero:/dev/xen/gntdev -v $W/harness:/work/harness:ro -v $W/build:/work/build:ro -v $W/out-verify:/out \
  localhost/u22-fuzz:f41c bash -c 'python3 /work/harness/mk-f02-seed.py /tmp/f02-xy -16384 -6144; python3 /work/harness/mk-f02-seed.py /tmp/f02-x -16384 100; cp /tmp/f02-xy /tmp/f02-x /out/;
    echo "######## BEFORE: main 4d8c251"; bash /work/harness/realwm-replay.sh mainwm2 main /tmp/f02-xy /tmp/f02-x;
    echo "######## AFTER: main + tracker h03 patch"; bash /work/harness/realwm-replay.sh v2-main-h03 main /tmp/f02-xy /tmp/f02-x;
    echo "######## BEFORE: shipped 4.3.20"; bash /work/harness/realwm-replay.sh r43wm2 r43 /tmp/f02-xy /tmp/f02-x;
    echo "######## AFTER: 4.3.20 + tracker h03 patch"; bash /work/harness/realwm-replay.sh v2-r43-h03 r43 /tmp/f02-xy /tmp/f02-x' > $W/out-verify/f02-real-xfwm4.log 2>&1
cat $W/out-verify/f02-real-xfwm4.log | cut -c1-230
