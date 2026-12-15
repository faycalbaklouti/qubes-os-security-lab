#!/bin/sh
# dom0 driver; tarballs in /root/e2e/jq21/
J=/root/e2e/jq21; S=e2e-jq21-builder
echo "=== dom0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0); $(date -u)"
qvm-run -q --pass-io -u user $S 'cat > /home/user/regress.py' < $J/regress.py
for t in stock fixed; do
  qvm-run -q --pass-io -u user $S "cat > /home/user/qb-$t.tgz" < $J/qb-$t.tgz
  qvm-run --pass-io -u user $S "rm -rf ~/qb-$t; mkdir ~/qb-$t; tar -C ~/qb-$t -xzf ~/qb-$t.tgz; cd ~/qb-$t; echo \"=== [$t] builder: \$(rpm -q qubes-utils python3) qubes.py sha256=\$(sha256sum qubesbuilder/executors/qubes.py | cut -c1-16)\"; python3 ~/regress.py $t 2>&1"
done
echo "leftover disposables created by $S: $(qvm-ls --raw-data --fields name,tags | grep -c disp-created-by-$S)"
