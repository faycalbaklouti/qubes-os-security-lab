#!/bin/bash
# dom0: the 7.3.9 arms, started once pkg.sh has added both kernel package sets
# (official 7.3.9-1 and the PR build 7.3.9-104).
set -u
D=/root/gnttab-test
for i in $(seq 1 720); do
    [ -d /var/lib/qubes/vm-kernels/7.3.9-1.fc41 ] && [ -d /var/lib/qubes/vm-kernels/7.3.9-104.fc41 ] && break
    sleep 10
done
ls /var/lib/qubes/vm-kernels/
bash $D/synth-batch.sh 7.3.9-1.fc41 5 60 5 16384 20 0.2 $D/logs/c739
bash $D/synth-batch.sh 7.3.9-104.fc41 5 60 5 16384 20 0.2 $D/logs/cfix
bash $D/net-trial.sh 7.3.9-1.fc41 6 20 $D/logs/net739
grep -v '^ping back' $D/logs/net739/run.log
V=gnttab-test-client bash $D/synth-trial.sh 7.3.9-1.fc41 15 0 1024 20 0.2 $D/logs/net739-control
grep -E '^end|victim rc|peer' $D/logs/net739-control/run.log
qvm-run -q -u root --pass-io gnttab-test-client 'cat /sys/kernel/tracing/kprobe_profile'
echo ALL_DONE
