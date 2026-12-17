#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
r=H8-shipped-release-uefi-s3on-low-blind-final
for i in $(seq 1 120); do grep -q end_utc $V/runs/$r/run-info.txt 2>/dev/null && break; sleep 3; done
grep -E "date_utc|end_utc|qemu_exit|firmware|initramfs|xen.gz" $V/runs/$r/run-info.txt
tr -d '\r' < $V/runs/$r/serial.log | grep -E "EXPVER-DOM0: created|EXP-U67-ver|aligned whole-page|flushing|pass 2|Test result|FATAL|Faulting linear|CONTEXT|RIP:|Panic on CPU|Reboot in" | head -14
P=$V/proof-for-publish/xenproject__xen__gnttab-cache-flush-page-overrun
scrub() { sed -e "s|$V/|<lab>/|g" -e 's|/srv/qubes-lab/runs/completion-20261212/[A-Za-z0-9_.-]*/|<lab>/|g' -e 's/l0_host=[^ ]*/l0_host=<KVM host>/' ; }
tr -d '\r' < $V/runs/$r/serial.log | scrub > $P/logs/$r.serial.txt
scrub < $V/runs/$r/run-info.txt > $P/logs/$r.run-info.txt
{ echo "Test binaries used in run H8 (built from poc/ as published):"; (cd $V/poc && sha256sum test-pv64-*); } > $P/test-binaries-H8.txt
cat $P/test-binaries-H8.txt
