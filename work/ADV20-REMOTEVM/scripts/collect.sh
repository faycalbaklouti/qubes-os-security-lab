#!/bin/bash
# Lab host (aws3): pull this lane's logs and setup files out of both lab dom0s into one tarball.
set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
rm -rf $W/collect && mkdir -p $W/collect/lab-a $W/collect/lab-b $W/collect/host
for pair in adv20a:lab-a adv20b:lab-b; do
    lab=${pair%%:*}; dir=${pair##*:}
    ssh -F /srv/e2e/$lab/vm/mux/ssh_config dom0 'cd /root/adv20 && cp /etc/qubes/policy.d/30-adv20.policy files/30-adv20.policy.installed 2>/dev/null; tail -n 6 /var/log/qubes/qrexec.a20-relay.log > logs/qrexec.a20-relay.log.tail 2>/dev/null; tar -czf - logs files/30-adv20.policy.installed update-check2.log setup-*.log 2>/dev/null' < /dev/null | tar -xzf - -C $W/collect/$dir
done
cp $W/logs/rendezvous.log $W/logs/boot-adv20a.log $W/logs/boot-adv20b.log $W/logs/host.log $W/collect/host/ 2>/dev/null
mkdir -p $W/collect/shots && cp $W/shots/*.png $W/collect/shots/
(cd $W/rpms && sha256sum */*.rpm) > $W/collect/host/RPM-SHA256SUMS
uname -r > $W/collect/host/lab-host-kernel.txt
cat /sys/kernel/mm/ksm/run > $W/collect/host/ksm-run.txt
cd $W && tar -czf collect.tgz collect && ls -la collect.tgz && find collect -type f | wc -l
