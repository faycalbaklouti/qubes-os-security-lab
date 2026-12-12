#!/bin/bash
# run under: flock /root/e2e/LOCK bash phaseB.sh
# finding 01 before (stock), then swap in the three patched packages, after runs + regression, restore stock
. /root/e2e/exp-u2-ver/e2e/lib.sh
mkdir -p $D/logs
R=$D/rpms
PATCHED="$R/qubes-usb-proxy-dom0-4.3.6-1.u2vusb.fc41.noarch.rpm $R/qubes-core-dom0-4.3.53-1.u2vcore.fc41.noarch.rpm $R/python3-qubesadmin-4.3.36-1.u2vcli.fc41.noarch.rpm $R/qubes-core-admin-client-4.3.36-1.u2vcli.fc41.noarch.rpm"
STOCK="$R/qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch.rpm $R/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm $R/python3-qubesadmin-4.3.36-1.fc41.noarch.rpm $R/qubes-core-admin-client-4.3.36-1.fc41.noarch.rpm"
PK="qubes-usb-proxy-dom0 qubes-core-dom0 python3-qubesadmin qubes-core-admin-client"
swaplog() { echo "$(date -u +%FT%TZ) EXP-U2-ver $* (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log; }
qubesd_restart() {
  echo "suspended dm devices before: [$(dmsetup info -c --noheadings -o name,attr | awk '$2 ~ /s/' | tr '\n' ' ')]"
  echo "qubes in Transient state: [$(qvm-ls --raw-data --fields name,state | grep -c Transient)]"
  local n=0; while qvm-ls --raw-data --fields name,state | grep -q Transient && [ $n -lt 30 ]; do sleep 2; n=$((n+1)); done
  r systemctl restart qubesd
  sleep 3; r systemctl is-active qubesd
  echo "suspended dm devices after: [$(dmsetup info -c --noheadings -o name,attr | awk '$2 ~ /s/' | tr '\n' ' ')]"
}
rpm -V $PK > $D/logs/rpmV-baseline.txt 2>&1
mkqubes
{ hdr; f01; } > $D/logs/f01-before-stock.log 2>&1
swaplog "START swap $PK -> u2v test builds, qubesd restart"
{
  hdr
  for f in $PATCHED $STOCK; do rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SIGPGP:pgpsig}\n' $f 2>/dev/null; done
  r rpm -Uvh --oldpackage --replacepkgs $PATCHED
  qubesd_restart
  hdr
} > $D/logs/swap-in.log 2>&1
{ hdr; f01; } > $D/logs/f01-after-patched.log 2>&1
{ hdr; f03; } > $D/logs/f03-after-patched.log 2>&1
{ hdr; f03reg; } > $D/logs/f03-regression-patched.log 2>&1
{ hdr; f05; } > $D/logs/f05-after-patched.log 2>&1
{
  r rpm -Uvh --oldpackage --replacepkgs $STOCK
  qubesd_restart
  hdr
  echo "\$ rpm -V $PK   (baseline before the swap: [$(tr '\n' ' ' < $D/logs/rpmV-baseline.txt)])"
  rpm -V $PK > $D/logs/rpmV-after.txt 2>&1; cat $D/logs/rpmV-after.txt
  if [ -z "$(grep -vxFf $D/logs/rpmV-baseline.txt $D/logs/rpmV-after.txt)" ]; then echo "rpm -V after the restore shows nothing that was not already in the pre-swap baseline"; else echo "WARNING: new rpm -V differences"; fi
  r qvm-usb list
  r qvm-ls --raw-data --fields name,state $B $F $G
} > $D/logs/swap-out.log 2>&1
swaplog "END restored stock $(rpm -q $PK | tr '\n' ' '), rpm -V = pre-swap baseline: [$(tr '\n' ' ' < $D/logs/rpmV-after.txt)], qubesd $(systemctl is-active qubesd)"
quiet qvm-shutdown --wait $F $G $B
echo phaseB done
