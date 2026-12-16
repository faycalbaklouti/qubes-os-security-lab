#!/bin/bash
# gui-fuzz: before/after runs for finding-01 (agent) and finding-02 (daemon).  Runs in the container.
set -u
H=/work/harness; B=/work/build
mkdir -p /run/qubes /tmp/t/c1 /tmp/t/c2 /tmp/t/c-v-main-h03 /tmp/t/c-v-r43-h03
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) image=localhost/u22-fuzz:f41b"
echo "################ build verification targets"
# the patched source trees ($B/v/*) are prepared on the host by verify-prep.sh
bash $H/build-agent.sh $B/agent-src-main v-amain /src/qubes-gui-common/include 2>&1 | tail -1
bash $H/build-agent.sh $B/v/agent-main-f01 v-amain-f01 /src/qubes-gui-common/include 2>&1 | tail -1
bash $H/build-agent.sh $B/agent-src-4.3.21 v-ar43 /usr/include 2>&1 | tail -1
bash $H/build-agent.sh $B/v/agent-4.3.21-f01 v-ar43-f01 /usr/include 2>&1 | tail -1
bash $H/build-guid.sh $B/src-main v-main /src/qubes-gui-common/include 2>&1 | tail -2 | head -1
bash $H/build-guid.sh $B/v/guid-main-h03 v-main-h03 /src/qubes-gui-common/include 2>&1 | tail -2 | head -1
bash $H/build-guid.sh $B/src-4.3.20 v-r43 /usr/include 2>&1 | tail -2 | head -1
bash $H/build-guid.sh $B/v/guid-r43-h03 v-r43-h03 /usr/include 2>&1 | tail -2 | head -1

echo "################ finding-01: agent MSG_MAP override_redirect from an unfilled XWindowAttributes"
python3 $H/mk-f01-seed.py /tmp/t/f01-main 9; python3 $H/mk-f01-seed.py /tmp/t/f01-r43 8
Xvfb :1 -screen 0 1920x1080x24 -nolisten tcp -noreset > /tmp/xa.log 2>&1 &
XA=$!
for i in $(seq 1 100); do [ -S /tmp/.X11-unix/X1 ] && break; sleep 0.05; done
export DISPLAY=:1 ASAN_OPTIONS=detect_leaks=0:allocator_may_return_null=1:max_malloc_fill_size=1048576 UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1
for t in "v-amain f01-main BEFORE(main 2ff799a)" "v-amain-f01 f01-main AFTER(main+patch)" "v-ar43 f01-r43 BEFORE(v4.3.21)" "v-ar43-f01 f01-r43 AFTER(v4.3.21+patch)"; do
  set -- $t
  echo "--- $3: $1 /tmp/t/$2"
  U22_NO_KNOWN_SKIP=1 U22_TRACE=1 U22_AGENT_ARGS="-v" timeout 60 $B/$1/agent_fuzz -detect_leaks=0 /tmp/t/$2 2>&1 | grep -E "type=132|type=131|type=133|U22-UNINIT|deadly|Executed|handle destroy|SUMMARY" | cut -c1-170
  echo "exit=$?"
done
echo "--- regression: every agent seed on the patched builds (expect no report)"
timeout 120 $B/v-amain-f01/agent_fuzz -runs=0 -detect_leaks=0 /tmp/t/c1 /work/seeds-agent 2>&1 | grep -E "INITED|DONE|ERROR|SUMMARY|U22-"
timeout 120 $B/v-ar43-f01/agent_fuzz -runs=0 -detect_leaks=0 /tmp/t/c2 /work/seeds-agent-r43 2>&1 | grep -E "INITED|DONE|ERROR|SUMMARY|U22-"
kill $XA; wait $XA 2>/dev/null

echo "################ finding-02: daemon assert after a move with stale _NET_FRAME_EXTENTS"
python3 $H/mk-assert-seed.py /tmp/t/f02-xy -16384 -6144
python3 $H/mk-assert-seed.py /tmp/t/f02-x -16384 100
cp /tmp/t/f02-xy /tmp/t/f02-x /tmp/t/f01-main /tmp/t/f01-r43 /out/ 2>/dev/null
for t in "v-main BEFORE(main 4d8c251)" "v-main-h03 AFTER(main+tracker h03 patch)" "v-r43 BEFORE(4.3.20)" "v-r43-h03 AFTER(4.3.20+tracker h03 patch)"; do
  set -- $t
  for s in f02-xy f02-x; do
    echo "--- $2: $1 $s (window-manager model on, log level 2)"
    U22_WM_ON=1 bash $H/replay.sh $1 verbose /tmp/t/$s 2>&1 | grep -E "U22-ASSERT|deadly|replay rc|XMoveResizeWindow local|process_xevent_configure\(synth 0\)" | cut -c1-235 | tail -6
  done
done
echo "--- regression: every daemon seed on the h03 builds with the window-manager model (expect no report)"
ID=vf; . $H/worker-common.sh; set_variant default; export U22_WM=1
for TAG in v-main-h03 v-r43-h03; do
  export U22_BUILD=main; [ $TAG = v-r43-h03 ] && export U22_BUILD=r43
  start_x; timeout 120 $B/$TAG/guid_fuzz -runs=0 -detect_leaks=0 /tmp/t/c-$TAG /work/seeds 2>&1 | grep -E "INITED|DONE|ERROR|SUMMARY|U22-"; stop_x
done
