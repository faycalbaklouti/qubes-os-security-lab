#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
r=$V/runs/G1-shipped-release-bios-probe
for i in $(seq 1 60); do grep -q end_utc $r/run-info.txt 2>/dev/null && break; sleep 3; done
tr -d '\r' < $r/serial.log | grep -E "memory =|lab probe|flushing|Test result|FATAL|Faulting linear|CONTEXT" | awk '{print}' | sed -e 's/aligned flush //' | head -60
