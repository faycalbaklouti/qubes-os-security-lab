#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
r=$V/runs/S1-shipped-release-bios-low31-offset4095
for i in $(seq 1 120); do grep -q end_utc $r/run-info.txt 2>/dev/null && break; sleep 3; done
grep -E "date_utc|end_utc|qemu_exit|firmware" $r/run-info.txt
tr -d '\r' < $r/serial.log | grep -E "EXPVER-DOM0: created|aligned whole-page|lab probe: (own|mfn 0x7ffde)|flushing|pass 2|Test result|FATAL|Faulting linear|CONTEXT|RIP:|Panic on CPU|Reboot in" | head -24
