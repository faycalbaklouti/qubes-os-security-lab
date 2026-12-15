#!/bin/bash
# patched arm and stock-again arm for qubes-core-admin#1025 on the shared lab
cd /root/e2e/w2d
flock /root/e2e/LOCK bash locked.sh 25 /root/e2e/w2d/rpms/qubes-core-dom0-4.3.53-1.pr1025.fc41.noarch.rpm "qubes-core-dom0 4.3.53 rebuilt with the created-by fix (core-admin#1025 revision), stock package back right after"
bash 25-cases.sh stock-again short
echo ALL-25-DONE
