#!/bin/bash
# host side (aws4): build the daemon targets again under new tags (mainwm, r43wm); the binaries the
# running workers use are not touched
set -e
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
cd $W
taskset -c 26-31 podman run --rm --device /dev/zero:/dev/xen/gntdev \
  -v $W/harness:/work/harness:ro -v $W/build:/work/build -v $W/src:/src:ro \
  localhost/u22-fuzz:f41b bash -c 'bash /work/harness/build-guid.sh /work/build/src-4.3.20 r43wm /usr/include 2>&1 | grep -v "^  *[0-9]* |\|^  *|" | tail -6; bash /work/harness/build-guid.sh /work/build/src-main mainwm /src/qubes-gui-common/include 2>&1 | grep -v "^  *[0-9]* |\|^  *|" | tail -6'
