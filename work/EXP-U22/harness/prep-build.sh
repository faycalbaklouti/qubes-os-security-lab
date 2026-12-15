#!/bin/bash
# host side (aws4): export sources, then build inside the container
set -e
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
cd $W
mkdir -p build/src-main build/src-git-4.3.20 build/src-4.3.20 seeds out
git -C src/qubes-gui-daemon archive origin/main | tar -x -C build/src-main
git -C src/qubes-gui-daemon archive v4.3.20 | tar -x -C build/src-git-4.3.20
echo "main=$(git -C src/qubes-gui-daemon rev-parse origin/main) v4.3.20=$(git -C src/qubes-gui-daemon rev-parse 'v4.3.20^{commit}') gui-common=$(git -C src/qubes-gui-common rev-parse HEAD)" | tee log/source-versions.txt
taskset -c 26-31 podman run --rm --device /dev/zero:/dev/xen/gntdev \
  -v $W/harness:/work/harness:ro -v $W/build:/work/build -v $W/src:/src:ro -v $W/seeds:/work/seeds \
  localhost/u22-fuzz:f41b bash /work/harness/in-container-build.sh
