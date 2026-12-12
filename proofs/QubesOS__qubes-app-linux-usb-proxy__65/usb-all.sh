#!/bin/bash
# dom0 bare-metal-lab: whole usb-proxy sequence under /root/e2e/LOCK (called via flock)
cd /root/e2e/B2B
R=rpms
susp() { dmsetup info -c -o name,attr --noheadings | awk '$2 ~ /s/'; }
swap() { echo "$(date -u +%FT%TZ) B2B swap: $*" >> /root/e2e/SWAP.log; rpm -Uvh --oldpackage "$@" 2>&1 | tail -1
  [ -z "$(susp)" ] || { echo SUSPENDED-DM; susp; exit 1; }
  systemctl restart qubesd; sleep 6; until qvm-ls dom0 >/dev/null 2>&1; do sleep 2; done; }
echo "$(date -u +%FT%TZ) B2B START usb-proxy dom0 swaps (qubes-usb-proxy-dom0 main/pr65 test builds), qubesd restarts" >> /root/e2e/SWAP.log
[ -z "$(susp)" ] || { echo "suspended dm before start"; susp; exit 1; }
bash run-usb.sh shipped-4.3.6 > usb-shipped.txt 2>&1
swap $R/qubes-usb-proxy-dom0-4.3.8-1.b2b.main.fc41.noarch.rpm
bash run-usb.sh main-4591e95c > usb-before-main.txt 2>&1
swap $R/qubes-usb-proxy-dom0-4.3.8-1.b2b.pr65.fc41.noarch.rpm
bash run-usb.sh pr65-a6c13960 > usb-after-pr65.txt 2>&1
swap $R/qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch.rpm
echo "restore: $(rpm -q qubes-usb-proxy-dom0) rpm -V: [$(rpm -V qubes-usb-proxy-dom0)] suspended: [$(susp)]" | tee usb-restore.txt
echo "$(date -u +%FT%TZ) B2B END restored $(rpm -q qubes-usb-proxy-dom0), rpm -V clean=[$(rpm -V qubes-usb-proxy-dom0)]" >> /root/e2e/SWAP.log
