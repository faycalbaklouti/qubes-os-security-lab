#!/bin/bash
# host side (aws4): daemon targets with honest-agent mode and real-WM replay support (new tags)
set -e
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
cd $W
taskset -c 26-31 podman run --rm --device /dev/zero:/dev/xen/gntdev \
  -v $W/harness:/work/harness:ro -v $W/build:/work/build -v $W/src:/src:ro \
  localhost/u22-fuzz:f41b bash -c 'for t in "src-4.3.20 r43wm2 /usr/include" "src-main mainwm2 /src/qubes-gui-common/include" "v/guid-main-h03 v2-main-h03 /src/qubes-gui-common/include" "v/guid-r43-h03 v2-r43-h03 /usr/include"; do set -- $t; bash /work/harness/build-guid.sh /work/build/$1 $2 $3 2>&1 | grep -v "^  *[0-9]* |\|^  *|" | grep "guid_fuzz\|error" ; done'
