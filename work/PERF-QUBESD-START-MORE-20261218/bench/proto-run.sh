#!/bin/bash
set -u
D=/root/pqm; O=$D/results
exec > "$O/proto-run.log" 2>&1
wait_qubesd() { for i in $(seq 240); do qvm-ls --raw-list > /dev/null 2>&1 && return 0; sleep 0.5; done; return 1; }
for arm in main:$D/rpms/qubes-core-dom0-4.4.1-1.pqsmain.fc41.noarch.rpm pr1046:$D/rpms/qubes-core-dom0-4.4.1-1.pqspr.fc41.noarch.rpm; do
  name=${arm%%:*}
  rpm -Uvh --oldpackage --replacepkgs "${arm#*:}" > /dev/null 2>&1
  systemctl restart qubesd; wait_qubesd
  echo "== $name $(rpm -q qubes-core-dom0) $(date -u +%FT%TZ) load $(cat /proc/loadavg)"
  python3 $D/proto2.py --store /var/lib/qubes/qubes.xml --runs 5
  python3 $D/ep_proto.py --store /var/lib/qubes/qubes.xml --runs 10
done
echo PROTO_RUN_DONE
