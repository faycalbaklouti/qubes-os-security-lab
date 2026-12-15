#!/bin/bash
# mk-tampered.sh: clone the repo install.sh clones and add one unsigned commit on top (simulates a tampered branch tip)
set -e
W=/srv/qubes-lab/runs/completion-20261212/L7b/q102
mkdir -p $W; cd $W
rm -rf work tampered.git
git clone -q https://github.com/ElliotKillick/qvm-create-windows-qube work
cd work
git log -1 --format='upstream HEAD %H %G? %s' --show-signature 2>/dev/null | tail -1
sed -i '2i # E2E-L7B-TAMPERED: this line was added by an unsigned commit on top of the signed history' qvm-create-windows-qube
git -c user.name=e2e-tamper -c user.email=e2e@invalid -c commit.gpgsign=false commit -q -am "unsigned commit (test: tampered tip)"
git log --oneline -3
cd ..
git clone -q --bare work tampered.git
git -C tampered.git log --oneline -1
tar czf tampered.git.tgz tampered.git
sha256sum tampered.git.tgz
