#!/bin/bash
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/swap6.log) 2>&1
STOCK=$D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
H=$D/rpms/qubes-core-dom0-4.3.53-1.pr1024h.fc41.noarch.rpm
RESTORED=0
swaplog() { echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-admin-w2c $* (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log; }
qubesd_restart() {
  local n=0
  while [ -n "$(others_transient)" ] && [ $n -lt 90 ]; do sleep 2; n=$((n+1)); done
  echo "qubes of other lanes in a transient state: [$(others_transient | tr '\n' ' ')]"
  echo "suspended dm devices before: [$(dmsetup info -c --noheadings -o name,attr | awk '$2 ~ /s/' | tr '\n' ' ')]"
  r systemctl restart qubesd
  sleep 5
  r systemctl is-active qubesd
  for i in $(seq 60); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
  echo "qubes known to qubesd: $(qvm-ls --raw-list | wc -l)"
  echo "suspended dm devices after: [$(dmsetup info -c --noheadings -o name,attr | awk '$2 ~ /s/' | tr '\n' ' ')]"
}
swap() {
  echo; echo "===== $(ts) install $2"
  r sha256sum $1
  r rpm -Uvh --oldpackage --replacepkgs $1
  qubesd_restart
  hdr
}
restore() {
  [ $RESTORED = 1 ] && return
  RESTORED=1
  mountpoint -q $D/smallbk && umount $D/smallbk
  rm -f $D/small.img
  if [ "$(rpm -q qubes-core-dom0)" != "qubes-core-dom0-4.3.53-1.fc41.noarch" ]; then swap $STOCK "the stock package (restore)"; fi
  rpm -V qubes-core-dom0 > $D/logs/rpmV-after6.txt 2>&1
  echo "\$ rpm -V qubes-core-dom0"; cat $D/logs/rpmV-after6.txt
  if [ -z "$(grep -vxFf $D/logs/rpmV-baseline6.txt $D/logs/rpmV-after6.txt)" ]; then echo "rpm -V after the restore shows nothing that was not in the baseline"; else echo "WARNING: new rpm -V differences"; fi
  r rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SIGPGP:pgpsig}\n' qubes-core-dom0
  echo "qubes known to qubesd after the restore: $(qvm-ls --raw-list | wc -l) (before the swaps: $NQUBES)"
  [ -n "$SWAPPED" ] && swaplog "END restored $(rpm -q qubes-core-dom0), rpm -V: [$(tr '\n' ' ' < $D/logs/rpmV-after6.txt)], qubesd $(systemctl is-active qubesd), qubes known $(qvm-ls --raw-list | wc -l) of $NQUBES"
}
echo "===== LOCK taken $(ts)"
hdr
[ "$(rpm -q qubes-core-dom0)" = "qubes-core-dom0-4.3.53-1.fc41.noarch" ] || { echo "unexpected installed qubes-core-dom0, not touching it"; exit 1; }
r rpm -K $STOCK || exit 1
rpm -Uvh --test --oldpackage --replacepkgs $H || { echo "test transaction failed for $H"; exit 1; }
rpm -V qubes-core-dom0 > $D/logs/rpmV-baseline6.txt 2>&1
echo "rpm -V baseline: [$(tr '\n' ' ' < $D/logs/rpmV-baseline6.txt)]"
NQUBES=$(qvm-ls --raw-list | wc -l)
SWAPPED=""
trap restore EXIT
echo; echo "===== $(ts) stock package, local target"
timeout 1700 bash $D/local.sh stock cancel > /dev/null 2>&1
echo "local.sh stock cancel: rc=$? $(ts)"
if grep -q "hung=1" $D/logs/local-stock-cancel.log; then
  cp -a /var/lib/qubes/qubes.xml $D/qubes.xml.before-swap
  echo "qubes known to qubesd: $NQUBES; copy of qubes.xml kept until the restore is checked"
  SWAPPED=1
  swaplog "START swap qubes-core-dom0 4.3.53-1 -> test build .pr1024h (v4.3.53 with one changed file, qubes/backup.py), one qubesd restart; stock restored at the end"
  swap $H "v4.3.53 with both backup commits"
  timeout 1700 bash $D/local.sh pr1024h cancel > /dev/null 2>&1
  echo "local.sh pr1024h cancel: rc=$? $(ts)"
  timeout 1700 bash $D/local.sh pr1024h fill > /dev/null 2>&1
  echo "local.sh pr1024h fill: rc=$? $(ts)"
else
  echo "the stock package did not hang in the cancel case with a local target: no package swap"
fi
restore
rm -f $D/qubes.xml.before-swap
echo; echo "===== $(ts) stock package restored, local target"
timeout 1700 bash $D/local.sh stock fill > /dev/null 2>&1
echo "local.sh stock fill: rc=$? $(ts)"
echo "===== LOCK released $(ts)"
