#!/bin/bash
# shared lab: setup and all arms for qubes-core-admin#1026
cd /root/e2e/w2d
bash 26-setup.sh
bash 26-cases.sh stock full
flock /root/e2e/LOCK bash locked.sh 26 /root/e2e/w2d/rpms/qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch.rpm "qubes-core-dom0 4.3.53 rebuilt with the two default-template policy rules (core-admin#1026 revision), stock package back right after"
bash 26-cases.sh stock-again short
echo ALL-26-DONE
