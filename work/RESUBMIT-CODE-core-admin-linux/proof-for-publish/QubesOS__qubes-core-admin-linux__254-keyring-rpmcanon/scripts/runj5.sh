#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: case J5 alone on main, the #254 head and the revision. In runall.sh's runs J5 did
# not remove the stand-in key (rpm -qa with a gpg-pubkey glob printed nothing), so it repeated J1 there; this pass
# uses the fixed lookup in e2e-v3.sh.
W=/root/completion-20261212/RESUBMIT-CODE-core-admin-linux
cd "$W" || exit 1
for b in main prhead new; do
    echo "$(date -u +%FT%TZ) start j5-$b" >> logs/PROGRESS
    bash install-build.sh $b > logs/install-j5-$b.log 2>&1 && bash e2e-v3.sh $b j5 > logs/e2e-$b-j5.log 2>&1
    echo "$(date -u +%FT%TZ) end j5-$b" >> logs/PROGRESS
done
bash install-build.sh main > logs/install-j5-final-main.log 2>&1
echo "$(date -u +%FT%TZ) J5DONE" >> logs/PROGRESS
