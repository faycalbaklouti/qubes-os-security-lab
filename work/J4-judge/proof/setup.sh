#!/bin/bash
# J4: throwaway template clone with the SHIPPED qubes-split-ssh 1.1.0 (r4.3 current, fc44)
D=/root/e2e/J4; T=e2e-j4-tpl
{
echo "## setup $(date -u)"
qvm-clone fedora-44-xfce $T 2>&1 | tail -2
qvm-prefs $T memory 700; qvm-prefs $T maxmem 0; qvm-prefs $T netvm ""
timeout 300 qvm-start $T
tar cf - -C $D/art qubes-split-ssh-1.1.0-1.fc44.noarch.rpm | timeout 120 qvm-run -p --no-gui -u root $T "mkdir -p /root/j4 && tar xf - -C /root/j4"
timeout 400 qvm-run -p --no-gui -u root $T "cd /root/j4 && rpm -K qubes-split-ssh-1.1.0-1.fc44.noarch.rpm; dnf -y --disablerepo='*' install ./qubes-split-ssh-1.1.0-1.fc44.noarch.rpm 2>&1 | tail -4; rpm -q qubes-split-ssh socat openssh-clients selinux-policy-targeted qubes-core-agent-selinux qpdf; getenforce; ls -Z /usr/lib/split-ssh/ /usr/bin/split-ssh /etc/qubes-rpc/qubes.SshAgent"
timeout 200 qvm-shutdown --wait $T
qvm-create --class AppVM --template $T --label black --property netvm= --property memory=600 --property maxmem=0 e2e-j4-vault
qvm-ls --raw-data --fields NAME,STATE,TEMPLATE | grep e2e-j4
echo "## setup done $(date -u)"
} 2>&1 | tee -a $D/setup.log
