#!/bin/sh
# dom0 driver: builderv2 copy-out E2E, aws3 lab. $1 = stock|fixed
D=/root/e2e/exp-u13-ver
B=e2e-u13v-builder
echo "=== dom0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0); $(date -u)"
qvm-start --skip-if-running $B
qvm-run -q --pass-io -u user $B 'cat > /home/user/qb.tgz' < $D/qb-$1.tgz
qvm-run -q --pass-io -u user $B 'cat > /home/user/g.sh' < $D/u13v_bguest.sh
qvm-run -q --pass-io -u user $B 'cat > /home/user/step2.py' < $D/u13v_step2.py
qvm-run -q --pass-io -u user $B 'cat > /home/user/builder.yml.in' < $D/builder.yml
qvm-run --pass-io -u user $B "echo builder: \$(rpm -q qubes-utils git-core) template=\$(cat /etc/hostname); bash /home/user/g.sh $1 /home/user/qb.tgz"
echo "leftover disposables created by $B: $(qvm-ls --raw-data --fields name,tags | grep -c disp-created-by-$B)"
