#!/bin/bash
# run-install.sh <base|pr> <tampered|clonefail|real|ctrlc> : run QubesOS/qvm-create-windows-qube install.sh in dom0
# (unchanged script; PATH shim only answers default_template=e2e-l7b-tpl) and record the end state
V=$1; M=$2; D=/root/e2e/L7/l7b-102; Q=/root/e2e/L7/qw
R=e2e-l7-r102$V$M; LOG=$D/install-$V-$M.log
[ "$M" = ctrlc ] && pm=real || pm=$M
bash $D/prep-tpl.sh $pm > $D/prep-$V-$M.log 2>&1
{
echo "=== install.sh $V ($(sha256sum $D/l7b-install.$V | cut -c1-64)) mode=$M resources qube=$R $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "--- before: /usr/bin/qvm-create-windows-qube: $(ls /usr/bin/qvm-create-windows-qube 2>&1)"
echo "--- dom0# RESOURCES_QUBE=$R bash install.sh e2e-l7-net"
} > $LOG
echo "$(date -u +%FT%TZ) L7b start install.sh $V/$M (writes /usr/bin/qvm-create-windows-qube, removed after)" >> /root/e2e/SWAP.log
cd /root
python3 $D/sigdfl.py env PATH=$D/bin:$PATH RESOURCES_QUBE=$R bash $D/l7b-install.$V e2e-l7-net < /dev/null >> $LOG 2>&1 &
pid=$!
if [ "$M" = ctrlc ]; then
  for i in $(seq 600); do grep -q "${CTRLC_AT:-Cloning qvm-create-windows-qube}" $LOG && break; sleep 1; done
  sleep 4
  echo "--- $(date -u +%T) sending SIGINT to the install.sh process group (as Ctrl-C in a terminal does)" >> $LOG
  kill -INT -- -$pid
fi
wait $pid; rc=$?
{
echo "--- install.sh exit code: $rc"
echo "--- after: $R netvm: '$($Q qvm-prefs $R netvm 2>&1)'  state: $($Q qvm-ls --raw-data --fields state $R 2>&1)"
if [ -f /usr/bin/qvm-create-windows-qube ]; then
  echo "--- after: /usr/bin/qvm-create-windows-qube sha256 $(sha256sum /usr/bin/qvm-create-windows-qube | cut -c1-64), first 3 lines:"
  head -3 /usr/bin/qvm-create-windows-qube
else echo "--- after: /usr/bin/qvm-create-windows-qube: not installed"; fi
} >> $LOG
cp /usr/bin/qvm-create-windows-qube $D/installed-$V-$M 2>/dev/null
rm -f /usr/bin/qvm-create-windows-qube
$Q qvm-kill $R >/dev/null 2>&1; $Q qvm-remove -f $R >/dev/null 2>&1
echo "$(date -u +%FT%TZ) L7b end install.sh $V/$M (/usr/bin/qvm-create-windows-qube removed: $(ls /usr/bin/qvm-create-windows-qube 2>&1 | tail -1))" >> /root/e2e/SWAP.log
sed 's/\x1b\[[0-9;]*m//g' $LOG
