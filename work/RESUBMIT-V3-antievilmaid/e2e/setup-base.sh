#!/bin/bash
# One-time base image: Fedora 41 cloud image with its root moved onto LUKS2 (luksroot.qcow2), like a Qubes dom0.
set -eux
cd /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e
truncate -s 512M stick-setup.img
bash vm.sh start /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e/sys0.qcow2 /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e/stick-setup.img /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e/tpm-setup /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e/console-setup.log /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e/luksroot.qcow2
bash vm.sh ssh 'mkdir -p /root/rpms'
for f in rpms/anti-evil-maid-4.2.1-1.fc41.noarch.rpm rpms/tpm-extra-4.2.1-1.fc41.x86_64.rpm rpms/trousers-changer-4.2.2-1.fc41.noarch.rpm rpms/scrypt-1.3.3-1.fc41.x86_64.rpm rpms/qubes-4.3.asc; do bash vm.sh ssh "cat > /root/$f" < $f; done
bash vm.sh ssh 'mkdir -p /root/rpms/built-pr' && bash vm.sh ssh 'cat > /root/rpms/built-pr/anti-evil-maid-4.2.1-1.pr.fc41.noarch.rpm' < rpms/built-pr/anti-evil-maid-4.2.1-1.pr.fc41.noarch.rpm
bash vm.sh ssh 'bash -s' < repos.sh
bash vm.sh ssh 'bash -s' < luksroot.sh > luksroot.log 2>&1; tail -3 luksroot.log
bash vm.sh ssh 'rpm -K /root/rpms/*.rpm' | tee rpm-K.log
bash vm.sh stop
echo BASE-DONE
