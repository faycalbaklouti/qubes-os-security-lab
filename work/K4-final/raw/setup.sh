#!/bin/bash
# K4 split-ssh setup: throwaway template clone with the SHIPPED qubes-split-ssh 1.1.0 (r4.3 current, fc44)
. /root/e2e/K4/lib.sh
{
hdr setup
qvm-clone fedora-44-xfce $T 2>&1 | tail -2
qvm-prefs $T memory 700; qvm-prefs $T maxmem 0; qvm-prefs $T netvm ""
timeout 300 qvm-start $T
tar cf - -C $D/art qubes-split-ssh-1.1.0-1.fc44.noarch.rpm qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch.rpm | vrun -u root $T "mkdir -p /root/k4 && tar xf - -C /root/k4 && cd /root/k4 && sha256sum *.rpm"
vrun -u root $T "cd /root/k4 && echo '\$ rpm -K qubes-split-ssh-1.1.0-1.fc44.noarch.rpm' && rpm -K qubes-split-ssh-1.1.0-1.fc44.noarch.rpm; dnf -y --disablerepo='*' install ./qubes-split-ssh-1.1.0-1.fc44.noarch.rpm 2>&1 | tail -2; rpm -q qubes-split-ssh socat openssh-clients selinux-policy-targeted qubes-core-agent-selinux audit; getenforce; ls -Z /usr/lib/split-ssh/start-agent"
timeout 200 qvm-shutdown --wait $T
qvm-create --class AppVM --template $T --label black --property netvm= --property memory=600 --property maxmem=0 $V
qvm-create --class AppVM --template $T --label red --property netvm= --property memory=600 --property maxmem=0 $C
qvm-create --class AppVM --template $T --label black --property netvm= --property memory=600 --property maxmem=0 e2e-k4-repro1
echo "qubes.SshAgent +work $C $V allow" > $P; echo "\$ cat $P"; cat $P
qvm-ls --raw-data --fields NAME,STATE,TEMPLATE | grep e2e-k4
hdr "setup done"
} 2>&1 | tee $D/setup.log
