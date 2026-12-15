#!/bin/bash
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/swap.log) 2>&1
STOCK=$D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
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
  r sha256sum /usr/lib/python3.13/site-packages/qubes/api/misc.py
}
restore() {
  [ $RESTORED = 1 ] && return
  RESTORED=1
  if [ "$(rpm -q qubes-core-dom0)" != "qubes-core-dom0-4.3.53-1.fc41.noarch" ]; then swap $STOCK "the stock package (restore)"; fi
  rpm -V qubes-core-dom0 > $D/logs/rpmV-after.txt 2>&1
  echo "\$ rpm -V qubes-core-dom0"; cat $D/logs/rpmV-after.txt
  if [ -z "$(grep -vxFf $D/logs/rpmV-baseline.txt $D/logs/rpmV-after.txt)" ]; then echo "rpm -V after the restore shows nothing that was not in the baseline"; else echo "WARNING: new rpm -V differences"; fi
  r rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SIGPGP:pgpsig}\n' qubes-core-dom0
  echo "qubes known to qubesd after the restore: $(qvm-ls --raw-list | wc -l) (before the swaps: $NQUBES)"
  swaplog "END restored $(rpm -q qubes-core-dom0), rpm -V: [$(tr '\n' ' ' < $D/logs/rpmV-after.txt)], qubesd $(systemctl is-active qubesd), qubes known $(qvm-ls --raw-list | wc -l) of $NQUBES"
}
echo "===== LOCK taken $(ts)"
hdr
[ "$(rpm -q qubes-core-dom0)" = "qubes-core-dom0-4.3.53-1.fc41.noarch" ] || { echo "unexpected installed qubes-core-dom0, not touching it"; exit 1; }
r rpm -K $STOCK || exit 1
for t in pr1024a pr1024 pr1021; do rpm -Uvh --test --oldpackage --replacepkgs $D/rpms/qubes-core-dom0-4.3.53-1.$t.fc41.noarch.rpm || { echo "test transaction failed for $t"; exit 1; }; done
for t in mainbase pr1023; do rpm -Uvh --test --oldpackage --replacepkgs $D/rpms/qubes-core-dom0-4.4.1-1.$t.fc41.noarch.rpm || { echo "test transaction failed for $t"; exit 1; }; done
rpm -V qubes-core-dom0 > $D/logs/rpmV-baseline.txt 2>&1
echo "rpm -V baseline: [$(tr '\n' ' ' < $D/logs/rpmV-baseline.txt)]"
NQUBES=$(qvm-ls --raw-list | wc -l)
cp -a /var/lib/qubes/qubes.xml $D/qubes.xml.before-swap
echo "qubes known to qubesd: $NQUBES; copy of qubes.xml kept until the restore is checked"
trap restore EXIT
swaplog "START swap qubes-core-dom0 4.3.53-1 -> test builds .pr1024a, .pr1024, .pr1021 (v4.3.53 with one changed file each), then 4.4.1-1.mainbase and 4.4.1-1.pr1023 (main d6f47cb4 without and with one change in qubes/api/misc.py), a qubesd restart per build; stock restored at the end"
timeout 1500 bash $D/features.sh stock1 > /dev/null 2>&1
echo "features.sh stock1: rc=$? $(ts)"
swap $D/rpms/qubes-core-dom0-4.3.53-1.pr1024a.fc41.noarch.rpm "v4.3.53 with the first backup commit"
timeout 1800 bash $D/backup.sh pr1024a full > /dev/null 2>&1
echo "backup.sh pr1024a: rc=$? $(ts)"
swap $D/rpms/qubes-core-dom0-4.3.53-1.pr1024.fc41.noarch.rpm "v4.3.53 with both backup commits"
timeout 1800 bash $D/backup.sh pr1024 full > /dev/null 2>&1
echo "backup.sh pr1024: rc=$? $(ts)"
swap $D/rpms/qubes-core-dom0-4.3.53-1.pr1021.fc41.noarch.rpm "v4.3.53 with the xen.xml change"
timeout 1800 bash $D/block.sh pr1021 full > /dev/null 2>&1
echo "block.sh pr1021: rc=$? $(ts)"
swap $D/rpms/qubes-core-dom0-4.4.1-1.mainbase.fc41.noarch.rpm "unmodified main d6f47cb4 (4.4.1)"
timeout 1500 bash $D/features.sh mainbase > /dev/null 2>&1
echo "features.sh mainbase: rc=$? $(ts)"
swap $D/rpms/qubes-core-dom0-4.4.1-1.pr1023.fc41.noarch.rpm "main d6f47cb4 with the FeaturesRequest limit"
timeout 1500 bash $D/features.sh pr1023 > /dev/null 2>&1
echo "features.sh pr1023: rc=$? $(ts)"
restore
timeout 1500 bash $D/features.sh stock2 > /dev/null 2>&1
echo "features.sh stock2: rc=$? $(ts)"
rm -f $D/qubes.xml.before-swap
echo "===== LOCK released $(ts)"
