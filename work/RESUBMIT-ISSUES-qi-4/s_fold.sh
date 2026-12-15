#!/bin/bash
T=/srv/qubes-lab/tracker/proofs
echo "== 711 after"; grep -n -E "count |OFFLOAD|\(none\)|udp dport 53 (drop|dnat)|tcp client|send error|reset|[0-9]+ (OLD|NEW)$|replies=" $T/QubesOS__qubes-core-agent-linux__711/logs/after-pr711.txt | grep -v "e2e-" | head -30
echo "== 710 after RA"; sed -n 30,41p $T/QubesOS__qubes-core-agent-linux__710/logs/after-pr710.txt
echo "== 48 t48.log result lines"; grep -n -E "exit code|Unsupported webcam port" $T/QubesOS__qubes-video-companion__48/t48.log | head -6
echo "== 11378 live PR section"; grep -n -E "^-rw|^########## " $T/QubesOS__qubes-issues__11378/live-bare-metal.log | head
echo "== 1016 b.log"; grep -n "^variant=" $T/QubesOS__qubes-core-admin__1016/b.log
