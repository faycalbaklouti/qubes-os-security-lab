#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
for r in E3-shipped-release-uefi-offset4095 F3-shipped-release-uefi-ctl-offset0; do
  echo "################ $r"; grep -E "date_utc|qemu_exit|end_utc|l0_ksm|firmware" $V/runs/$r/run-info.txt
  tr -d '\r' < $V/runs/$r/serial.log | grep -E "EXPVER-DOM0: created|memory =|aligned whole-page|lab probe|flushing|Test result|FATAL|Faulting linear|CONTEXT|RIP:|Panic on CPU" | head -20
done
echo "######## EFI descriptors around each region end (E3 boot)"
tr -d '\r' < $V/runs/E3-shipped-release-uefi-offset4095/serial.log | grep -E " type=[0-9]+ attr=" > $V/logs/E3-efi-descriptors.txt
wc -l < $V/logs/E3-efi-descriptors.txt
grep -n -E "^\(XEN\)  000007ed3[0-9a-f]|^\(XEN\)  000007ed3f000|^\(XEN\)  000007f8e|^\(XEN\)  000007f8ed000|^\(XEN\)  000007ff7|^\(XEN\)  000007ff7c000" $V/logs/E3-efi-descriptors.txt | head -12
awk '{print}' $V/logs/E3-efi-descriptors.txt | grep -n -E "7ed3e|7ed3f|7f8ec|7f8ed|7ff7b|7ff7c" | head -12
