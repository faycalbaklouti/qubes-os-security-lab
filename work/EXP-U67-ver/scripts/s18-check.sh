#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
cd $V
for r in B2-shipped-release-ctl-offset0 A2-shipped-release-offset4095 C-selfbuilt-debug-offset4095 D-selfbuilt-fix-offset4095; do
  [ -d runs/$r ] || continue
  echo "################ $r"
  grep -E "date_utc|qemu_exit|end_utc|l0_ksm" runs/$r/run-info.txt 2>/dev/null
  tr -d '\r' < runs/$r/serial.log | grep -E "EXPVER|aligned whole-page|lab probe|flushing|Test result|Success|FATAL|Faulting linear|CONTEXT|RIP:|Panic on CPU|error_code|memory =|free_memory" | head -30
done
ps -eo pid,etimes,args | grep -E "[q]emu-system" | grep -v qubes-u72 | cut -c1-120
