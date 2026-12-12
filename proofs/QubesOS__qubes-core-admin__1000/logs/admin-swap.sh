#!/bin/bash
# L4 lane: install a qubes-core-dom0 RPM in the lab dom0 and restart qubesd.
# usage: admin-swap.sh <rpm>     (stock: rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm)
set -eu
R=$1
echo "[swap] $(date -u +%FT%TZ) before: $(rpm -q qubes-core-dom0)"
rpm -K "$R" | tail -1
source /root/completion-20261212/L4/lib.sh; quiet_for_qubesd
# the RPM scriptlets restart qubesd too: hold the exclusive lock (no L4 template build in flight)
( flock -x 9; rpm -Uvh --oldpackage --replacepkgs --quiet "$R"; systemctl restart qubesd ) 9>/root/completion-20261212/L4/.qubesd.lock
waitqubesd
for i in $(seq 1 60); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 2; done
echo "[swap] after: $(rpm -q qubes-core-dom0)  qubesd: $(systemctl is-active qubesd)"
echo "$(date -u +%FT%TZ) L4 $(rpm -q qubes-core-dom0) from $R" >> /root/e2e/SWAP.log
P=$(python3 -c 'import qubes,os;print(os.path.dirname(qubes.__file__))')
sha256sum $P/firewall.py $P/vm/mix/net.py $P/vm/dispvm.py $P/vm/mix/dvmtemplate.py $P/app.py /etc/qubes/policy.d/90-default.policy | sed "s|$P/||"
rpm -V qubes-core-dom0 | grep -v "^.......T" | head -5; echo "[rpm -V end]"
