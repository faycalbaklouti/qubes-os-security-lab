#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
r=$V/runs/H1-shipped-release-uefi-s3on-offset4095
for i in $(seq 1 80); do
  if tr -d '\r' < $r/serial.log 2>/dev/null | grep -q -E "Test result|FATAL PAGE FAULT|conflicts with E820|Panic on CPU|Kernel panic"; then break; fi
  sleep 3
done
tr -d '\r' < $r/serial.log | grep -E "EFI RAM map|EXPVER|memory =|aligned whole-page|lab probe|flushing|Test result|FATAL|Faulting linear|CONTEXT|RIP:|Panic on CPU|conflicts|Kernel panic|Reboot in" | head -30
