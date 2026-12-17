#!/bin/bash
# dom0, run as: flock /root/e2e/LOCK bash all-v4.sh   (from /root/e2e/V4USB)
cd /root/e2e/V4USB
B=e2e-v4usb-back; F=e2e-v4usb-front; TAG=RESUBMIT-V3-app-linux-usb-proxy-2
STOCK=/root/e2e/exp-u2-ver/rpms/qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch.rpm
ctx="boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run)"
susp() { dmsetup info -c -o name,attr --noheadings | awk '$2 ~ /s/'; }
restart_qubesd() { systemctl restart qubesd; sleep 6; until qvm-ls dom0 >/dev/null 2>&1; do sleep 2; done; }
swap() { echo "$(date -u +%FT%TZ) $TAG SWAP installing $(basename $1) ($ctx)" >> /root/e2e/SWAP.log
  rpm -Uvh --oldpackage "$1" 2>&1 | tail -1; [ -z "$(susp)" ] || { echo SUSPENDED-DM; susp; exit 1; }; restart_qubesd; }
cleanup() {
  qvm-shutdown --wait --timeout 60 $F $B >/dev/null 2>&1; qvm-kill $F $B >/dev/null 2>&1
  qvm-remove -f $F $B >/dev/null 2>&1
  [ "$(rpm -q qubes-usb-proxy-dom0)" = qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch ] || { rpm -Uvh --oldpackage $STOCK 2>&1 | tail -1; restart_qubesd; }
  left=$(qvm-ls --raw-list | grep -c e2e-v4usb); v=$(rpm -V qubes-usb-proxy-dom0)
  echo "restore: $(rpm -q qubes-usb-proxy-dom0) rpm -V: [$v] suspended dm: [$(susp)] throwaway qubes left: $left" | tee restore.txt
  echo "$(date -u +%FT%TZ) $TAG SWAP END restored $(rpm -q qubes-usb-proxy-dom0) (rpm -V clean: $([ -z "$v" ] && echo yes || echo no)); END: throwaway qubes $B and $F removed ($left left), LOCK released ($ctx)" >> /root/e2e/SWAP.log
}
trap cleanup EXIT
echo "$(date -u +%FT%TZ) $TAG START: qubes-app-linux-usb-proxy#65 revision live run, swap qubes-usb-proxy-dom0 4.3.6-1 -> 4.3.8-1.v4.pr65head, 4.3.8-1.v4.head and 4.3.8-1.v4.nohold (test builds) and back, throwaway qubes $B (USB backend with dummy_hcd gadget) and $F, both AppVMs of fedora-44-xfce, holding LOCK ($ctx)" >> /root/e2e/SWAP.log
[ -z "$(susp)" ] || { echo "suspended dm before start"; susp; exit 1; }
rpm -K $STOCK | tee stock-sig.txt
echo "installed SIGMD5 $(rpm -q --qf '%{SIGMD5}' qubes-usb-proxy-dom0) file SIGMD5 $(rpm -qp --qf '%{SIGMD5}' $STOCK)" | tee -a stock-sig.txt
for q in $B $F; do qvm-create --class AppVM --template fedora-44-xfce --label red $q; done
qvm-prefs $B memory 600; qvm-prefs $F memory 600
qvm-start $B; qvm-start $F
qvm-run -p -u root $B "$(cat gadget.sh)" > gadget.txt 2>&1; cat gadget.txt; sleep 3
bash run-v4.sh stock-4.3.6 > v4-stock.txt 2>&1
swap rpms/qubes-usb-proxy-dom0-4.3.8-1.v4.pr65head.fc41.noarch.rpm
bash run-v4.sh pr65head-227e4ad > v4-pr65head.txt 2>&1
swap rpms/qubes-usb-proxy-dom0-4.3.8-1.v4.head.fc41.noarch.rpm
bash run-v4.sh head-e99e200 > v4-head.txt 2>&1
swap rpms/qubes-usb-proxy-dom0-4.3.8-1.v4.nohold.fc41.noarch.rpm
bash run-v4.sh nohold > v4-nohold.txt 2>&1
echo ALL-RUNS-DONE
