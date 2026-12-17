#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
P=$V/proof-for-publish/xenproject__xen__gnttab-cache-flush-page-overrun
scrub() { sed -e "s|$V/|<lab>/|g" -e 's|/srv/qubes-lab/runs/completion-20261212/[A-Za-z0-9_.-]*/|<lab>/|g' -e 's/l0_host=[^ ]*/l0_host=<KVM host>/' ; }
r=S1-shipped-release-bios-low31-offset4095
tr -d '\r' < $V/runs/$r/serial.log | scrub > $P/logs/$r.serial.txt
scrub < $V/runs/$r/run-info.txt > $P/logs/$r.run-info.txt
rm -rf $P/poc/exp-u67-ver-cflush* && cp -r $V/poc/src/* $P/poc/
find $P/poc -type f | sort
grep -l -E "ip-10-|10\.77\.|/srv/qubes-lab" -r $P || echo "scrub check: no lab paths or lab IPs"
