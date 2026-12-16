#!/bin/bash
python3 /work/harness/mkseeds_agent.py /work/seeds-agent /work/seeds-agent-big 9
python3 /work/harness/mkseeds_agent.py /work/seeds-agent-r43 - 8
mkdir -p /run/qubes
Xvfb :1 -screen 0 1920x1080x24 -nolisten tcp -noreset > /tmp/x.log 2>&1 &
for i in $(seq 1 100); do [ -S /tmp/.X11-unix/X1 ] && break; sleep 0.05; done
export DISPLAY=:1 ASAN_OPTIONS=detect_leaks=0:allocator_may_return_null=1:max_malloc_fill_size=1048576 UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1
for TAG in amainfix amain; do
  echo "=== $TAG: all seeds"; mkdir -p /tmp/c-$TAG
  timeout 120 /work/build/$TAG/agent_fuzz -runs=0 -detect_leaks=0 -timeout=30 /tmp/c-$TAG /work/seeds-agent 2>&1 | grep -E "INITED|DONE|ERROR|SUMMARY|U22-|    #[0-9] 0x" | head -16
done
for TAG in ar43fix ar43; do
  echo "=== $TAG: all seeds"; mkdir -p /tmp/c-$TAG
  timeout 120 /work/build/$TAG/agent_fuzz -runs=0 -detect_leaks=0 -timeout=30 /tmp/c-$TAG /work/seeds-agent-r43 2>&1 | grep -E "INITED|DONE|ERROR|SUMMARY|U22-|    #[0-9] 0x" | head -16
done
echo "=== trace big (amainfix)"
U22_TRACE=1 U22_AGENT_ARGS="-v" timeout 60 /work/build/amainfix/agent_fuzz -detect_leaks=0 /work/seeds-agent-big/seed-incr-image 2>&1 | grep -v "^INFO\|Running\|^\*\*\*\|Create for\|type=130\|type=141\|type=146\|wmname\|Protocol \|input hint" | cut -c1-160 | head -30
for s in own-2 own-3 tray input; do echo "=== trace $s"; U22_TRACE=1 U22_AGENT_ARGS="-v" timeout 60 /work/build/amainfix/agent_fuzz -detect_leaks=0 /work/seeds-agent/seed-$s 2>&1 | grep -v "^INFO\|Running\|^\*\*\*\|Create for\|type=130\|type=141\|type=146\|wmname\|Protocol \|input hint\|socket\|connected\|established" | cut -c1-170 | head -24; done
