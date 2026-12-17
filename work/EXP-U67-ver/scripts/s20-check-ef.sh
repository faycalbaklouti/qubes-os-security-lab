#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
cd $V
for r in E-shipped-release-uefi-offset4095 F-shipped-release-uefi-ctl-offset0; do
  [ -d runs/$r ] || continue
  echo "################ $r"
  grep -E "date_utc|qemu_exit|end_utc|l0_ksm|firmware" runs/$r/run-info.txt 2>/dev/null
  tr -d '\r' < runs/$r/serial.log | grep -E "EFI RAM map|Xen version|EXPVER|aligned whole-page|lab probe|flushing|Test result|Success|FATAL|Faulting linear|CONTEXT|RIP:|Panic on CPU|error_code|memory =|free_memory|Reboot in" | head -30
  echo "serial lines: $(wc -l < runs/$r/serial.log)"
done
ps -eo pid,etimes,args | grep -E "[q]emu-system" | grep "EXP-U67-ver" | cut -c1-120
