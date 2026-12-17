#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
r=$V/runs/H3-shipped-release-uefi-s3on-allmem-offset4095
for i in $(seq 1 100); do
  if tr -d '\r' < $r/serial.log 2>/dev/null | grep -q -E "Test result|FATAL PAGE FAULT|conflicts with E820|Panic on CPU|Kernel panic"; then break; fi
  sleep 3
done
sleep 2
tr -d '\r' < $r/serial.log | grep -E "EXPVER|memory =|aligned whole-page|lab probe|flushing|Test result|FATAL|Faulting linear|CONTEXT|RIP:|Panic on CPU|conflicts|Kernel panic|Reboot in|Out of memory|failed" | head -30
echo "---- H2 summary"
tr -d '\r' < $V/runs/H2-shipped-release-uefi-s3on-ctl-offset0/serial.log | grep -E "memory =|lab probe|flushing|Test result|FATAL" | head -12
