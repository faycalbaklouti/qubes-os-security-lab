#!/bin/bash
# EXP-U22 host side (aws4): run triage-all.sh in the fuzz container, pinned to cores 26-31.
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
IMG=localhost/u22-fuzz:f41c
mkdir -p $W/triage
rm -f $W/triage/DONE
cd $W
taskset -c 26-31 podman run --rm --name u22-triage --memory 12g --device /dev/zero:/dev/xen/gntdev \
  -e U22_IMAGE=$IMG \
  -v $W/harness:/work/harness:ro -v $W/build:/work/build:ro -v $W/seeds:/work/seeds:ro \
  -v $W/out:/camp:ro -v $W/pilot-crashes:/pilot:ro -v $W/triage:/out \
  $IMG bash /work/harness/triage-all.sh > $W/triage/run.log 2>&1
echo "rc=$? $(date -u +%FT%TZ)" >> $W/triage/run.log
