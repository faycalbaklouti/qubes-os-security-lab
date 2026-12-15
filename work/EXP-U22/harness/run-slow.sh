#!/bin/bash
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
mkdir -p $W/triage-slow
cd $W
taskset -c 26-31 podman run --rm --name u22-slow --memory 8g --device /dev/zero:/dev/xen/gntdev \
  -v $W/harness:/work/harness:ro -v $W/build:/work/build:ro -v $W/seeds:/work/seeds:ro \
  -v $W/out:/camp:ro -v $W/triage-slow:/out \
  localhost/u22-fuzz:f41c bash -c '
    F=/camp/crashes/mainwm2-default-1-slow-unit-2c6ecf409479341e33766410658f26d4c4afddcf
    bash /work/harness/slow-trace.sh mainwm2 main $F /out/slow-2c6e-main
    bash /work/harness/slow-trace.sh v2-main-h03 main $F /out/slow-2c6e-main-h03 | head -12
  ' > $W/triage-slow/run.log 2>&1
echo "rc=$?" >> $W/triage-slow/run.log
touch $W/triage-slow/DONE
