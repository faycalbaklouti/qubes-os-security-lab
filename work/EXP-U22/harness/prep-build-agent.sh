#!/bin/bash
# host side (aws4): export gui-agent sources, plain and "fix" (tracker patches for the already
# reported agent bugs applied, so the fuzzer gets past them), then build in the container
set -e
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
cd $W
A=src/qubes-gui-agent-linux
for t in main:origin/main 4.3.21:v4.3.21; do
  n=${t%%:*}; r=${t#*:}
  rm -rf build/agent-src-$n build/agent-src-$n-fixed
  mkdir -p build/agent-src-$n build/agent-src-$n-fixed
  git -C $A archive $r | tar -x -C build/agent-src-$n
  git -C $A archive $r | tar -x -C build/agent-src-$n-fixed
done
# main: tracker patches/qubes-gui-agent-linux.patch (advisory 09/29 fixes: property type/format
# checks, TARGETS list, window state) then the clipboard-length hunks of 11330b
echo "== main-fixed"
( cd build/agent-src-main-fixed
  patch -p1 --no-backup-if-mismatch < $W/harness/tracker-qubes-gui-agent-linux.patch | grep -i "fail\|gui-agent"
  # 11330b overlaps the tracker patch in the window-state hunks (already applied above); only its
  # clipboard-length and read/write guard hunks are still needed, the rest is rejected on purpose
  patch -p1 --forward --no-backup-if-mismatch -r /dev/null < $W/harness/11330b-main.patch | grep -i "hunk\|patching" || true
  grep -n "invalid MSG_CLIPBOARD_DATA length\|is_long_property(type, format\|invalid read_data size" gui-agent/vmside.c gui-agent/txrx-vchan.c )
echo "== 4.3.21-fixed"
( cd build/agent-src-4.3.21-fixed
  patch -p1 --no-backup-if-mismatch < $W/harness/11330b-r43.patch | tail -2
  # same TARGETS check as the tracker patch has for main
  sed -i 's/handle_targets_list(g, data, len);/handle_targets_list(g, data, (type == XA_ATOM \&\& format == 32) ? len : 0);/' gui-agent/vmside.c
  grep -n "handle_targets_list(g, data\|invalid MSG_CLIPBOARD_DATA length" gui-agent/vmside.c )
echo "agent main=$(git -C $A rev-parse origin/main) v4.3.21=$(git -C $A rev-parse 'v4.3.21^{commit}')" | tee -a log/source-versions.txt
mkdir -p seeds-agent
taskset -c 26-31 podman run --rm -v $W/harness:/work/harness:ro -v $W/build:/work/build -v $W/src:/src:ro -v $W/seeds-agent:/work/seeds-agent \
  localhost/u22-fuzz:f41b bash /work/harness/in-container-build-agent.sh
