#!/bin/bash
set -e
cd /work/build
bash /work/harness/build-agent.sh /work/build/agent-src-main amain /src/qubes-gui-common/include 2>&1 | grep -v "^  *[0-9]* |\|^  *|" | tail -15
bash /work/harness/build-agent.sh /work/build/agent-src-main-fixed amainfix /src/qubes-gui-common/include 2>&1 | grep -v "^  *[0-9]* |\|^  *|" | tail -4
bash /work/harness/build-agent.sh /work/build/agent-src-4.3.21 ar43 /usr/include 2>&1 | grep -v "^  *[0-9]* |\|^  *|" | tail -15
bash /work/harness/build-agent.sh /work/build/agent-src-4.3.21-fixed ar43fix /usr/include 2>&1 | grep -v "^  *[0-9]* |\|^  *|" | tail -4
# print window ids
mkdir -p /run/qubes
Xvfb :1 -screen 0 1920x1080x24 -nolisten tcp -noreset > /tmp/x.log 2>&1 &
for i in $(seq 1 100); do [ -S /tmp/.X11-unix/X1 ] && break; sleep 0.05; done
export DISPLAY=:1 ASAN_OPTIONS=detect_leaks=0
U22_TRACE=1 /work/build/amain/agent_fuzz -runs=0 2>&1 | grep -E "u22:|Loaded|ERROR|SUMMARY" | head
U22_TRACE=1 /work/build/ar43/agent_fuzz -runs=0 2>&1 | grep -E "u22:|Loaded|ERROR|SUMMARY" | head
