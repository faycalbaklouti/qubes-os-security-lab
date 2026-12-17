#!/bin/bash
# PERF-855-BEN, R4.4 lab p855: stop the doubled run44b (two instances started 17:02 and 17:03 UTC overlapped their
# package swaps), keep its outputs apart as void, restore the stock package and the benchmark scene of run44.
set -u
D=/root/p855
STOCK=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
BOOT=$(cat /proc/sys/kernel/random/boot_id)
for p in $(pgrep -f 'bash run44b.sh'); do pkill -TERM -P "$p"; kill -TERM "$p"; done
pkill -TERM -f 'session44.sh|bench44.py|pcilive44.sh|integ44.sh|checks44.sh'
sleep 3
pgrep -af 'run44|session44|bench44|pcilive44|integ44|checks44' || echo "no benchmark processes left"
V=$D/void-run44b-doubled
mkdir -p "$V/results" "$V/logs"
for f in $D/results/*-c.* $D/results/*-d.* $D/results/final-* $D/results/pcilive-* $D/results/integ-final.log; do
    [ -e "$f" ] && mv "$f" "$V/results/"
done
for f in $D/results/checks-stock-c $D/results/checks-stock-d $D/results/checks-final-a $D/results/checks-final-b; do
    [ -e "$f" ] && mv "$f" "$V/results/"
done
for f in $D/logs/run44b.log $D/logs/session-stock-c.log $D/logs/session-stock-d.log $D/logs/session-final-a.log $D/logs/session-final-b.log; do
    [ -e "$f" ] && mv "$f" "$V/logs/"
done
echo "two run44b.sh instances ran at once (17:02:08 and 17:03:08 UTC) and swapped packages under each other; nothing here is a measurement" > "$V/VOID.txt"
rpm -q qubes-core-dom0 | grep -q '1\.99\.fc41' || rpm -Uvh --oldpackage --replacepkgs "$STOCK"
systemctl restart qubesd
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
echo "$(date -u +%FT%TZ) VOID run44b-doubled moved to $V; installed $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> $D/SWAP.log
rpm -V qubes-core-dom0; echo "rpm -V exit=$?"
if qvm-check -q e2e-p855-hvm 2>/dev/null; then
    qvm-shutdown --wait --timeout 120 e2e-p855-hvm || qvm-kill e2e-p855-hvm
    qvm-remove -f e2e-p855-hvm
fi
qvm-block ls e2e-p855-f4 2>/dev/null | grep -q 'sys-usb:sdd' && qvm-block detach e2e-p855-f4 sys-usb:sdd
qvm-block ls e2e-p855-f4 2>/dev/null | grep -q 'sys-usb:sde' && qvm-block detach e2e-p855-f4 sys-usb:sde
echo "== scene: running $(qvm-ls --running --raw-list | tr '\n' ' ')"
echo "block devices listed: $(qvm-block ls | tail -n +2 | wc -l)  pci: $(qvm-pci ls | tail -n +2 | wc -l)  usb: $(qvm-usb ls | tail -n +2 | wc -l)"
qvm-block ls | grep -E 'e2e-p855' || echo "no block device attached to the frontends"
grep -E '^qubes defined|^block devices listed' $D/logs/session-stock-a.log
