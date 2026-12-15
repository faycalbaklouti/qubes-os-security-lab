#!/bin/bash
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/swap5.log) 2>&1
STOCK=$D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
C1=$D/rpms/qubes-core-dom0-4.3.53-1.pr1024c1.fc41.noarch.rpm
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
  if [ "$(rpm -q qubes-core-dom0)" != "qubes-core-dom0-4.3.53-1.fc41.noarch" ]; then swap $STOCK "the stock package (restore)"; fi
  rpm -V qubes-core-dom0 > $D/logs/rpmV-after5.txt 2>&1
  echo "\$ rpm -V qubes-core-dom0"; cat $D/logs/rpmV-after5.txt
  if [ -z "$(grep -vxFf $D/logs/rpmV-baseline5.txt $D/logs/rpmV-after5.txt)" ]; then echo "rpm -V after the restore shows nothing that was not in the baseline"; else echo "WARNING: new rpm -V differences"; fi
  r rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SIGPGP:pgpsig}\n' qubes-core-dom0
  echo "qubes known to qubesd after the restore: $(qvm-ls --raw-list | wc -l) (before the swaps: $NQUBES)"
  swaplog "END restored $(rpm -q qubes-core-dom0), rpm -V: [$(tr '\n' ' ' < $D/logs/rpmV-after5.txt)], qubesd $(systemctl is-active qubesd), qubes known $(qvm-ls --raw-list | wc -l) of $NQUBES"
}
echo "===== LOCK taken $(ts)"
hdr
[ "$(rpm -q qubes-core-dom0)" = "qubes-core-dom0-4.3.53-1.fc41.noarch" ] || { echo "unexpected installed qubes-core-dom0, not touching it"; exit 1; }
r rpm -K $STOCK || exit 1
for p in $C1 $H; do rpm -Uvh --test --oldpackage --replacepkgs $p || { echo "test transaction failed for $p"; exit 1; }; done
rpm -V qubes-core-dom0 > $D/logs/rpmV-baseline5.txt 2>&1
echo "rpm -V baseline: [$(tr '\n' ' ' < $D/logs/rpmV-baseline5.txt)]"
NQUBES=$(qvm-ls --raw-list | wc -l)
cp -a /var/lib/qubes/qubes.xml $D/qubes.xml.before-swap
echo "qubes known to qubesd: $NQUBES; copy of qubes.xml kept until the restore is checked"
trap restore EXIT
swaplog "START swap qubes-core-dom0 4.3.53-1 -> test builds .pr1024c1 and .pr1024h (v4.3.53 with one changed file, qubes/backup.py), a qubesd restart per build; stock restored at the end"
swap $C1 "v4.3.53 with the first backup commit"
timeout 900 bash $D/s4.sh pr1024c1 > /dev/null 2>&1
echo "s4.sh pr1024c1: rc=$? $(ts)"
swap $H "v4.3.53 with both backup commits"
timeout 1800 bash $D/backup.sh pr1024h full > /dev/null 2>&1
echo "backup.sh pr1024h: rc=$? $(ts)"
timeout 900 bash $D/s4.sh pr1024h > /dev/null 2>&1
echo "s4.sh pr1024h: rc=$? $(ts)"
restore
rm -f $D/qubes.xml.before-swap
echo "===== LOCK released $(ts)"
