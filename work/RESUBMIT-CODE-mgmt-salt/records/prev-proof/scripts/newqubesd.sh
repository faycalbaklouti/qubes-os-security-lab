#!/bin/bash
# newqubesd.sh: the start failure again, with qubesd removing a disposable whose start failed, as qubesd on
# core-admin main and on current release4.3 does. Lab-only: the installed dispvm.py gets cleanup(force=True)
# in DispVM.start() (upstream 148927e0) for this step, and is restored afterwards.
. /root/completion-20261212/EXP-U17-REV2/lib.sh
RPMS=$L/rpms
F=/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
echo "=== NEWQUBESD: start failure with qubesd that removes a disposable whose start failed ==="
hdr
cp -a $F $L/dispvm.py.orig
python3 - $F <<'EOF'
import sys
path = sys.argv[1]
src = open(path).read()
old = "            # Cleanup also on failed startup\n            await self.cleanup()\n"
new = "            # Cleanup also on failed startup\n            await self.cleanup(force=True)\n"
assert src.count(old) == 1
open(path, 'w').write(src.replace(old, new))
EOF
run_cmd "diff -u $L/dispvm.py.orig $F"
run_cmd "systemctl restart qubesd && sleep 5 && systemctl is-active qubesd && qvm-ls --raw-list | grep -c ."
for arm in main fix; do
  run_cmd "rpm -Uvh --oldpackage --replacepkgs $RPMS/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2$arm.fc41.noarch.rpm"
  bash $L/startfail.sh $arm-newqubesd > $L/logs/startfail-$arm-newqubesd.log 2>&1
  echo "--- startfail $arm-newqubesd:"
  grep -E '^e2e-u17r2-plain:|ERROR: vm\.|^disp-mgmt|SCRIPT_DONE' $L/logs/startfail-$arm-newqubesd.log
done
cp -a $L/dispvm.py.orig $F
run_cmd "systemctl restart qubesd && sleep 5 && systemctl is-active qubesd"
run_cmd "sha256sum $F; rpm -V qubes-core-dom0 | grep dispvm.py || echo 'rpm -V: dispvm.py matches the package'"
echo SCRIPT_DONE newqubesd
