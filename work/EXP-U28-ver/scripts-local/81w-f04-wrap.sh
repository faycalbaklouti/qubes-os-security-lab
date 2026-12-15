#!/bin/bash
D=/root/e2e/u28v
echo "$(date -u +%FT%TZ) EXP-U28-ver START policy test: files /etc/qubes-rpc/policy/qubes.FileCopy, qubes.Filecopy and /etc/qubes/policy.d/29-e2e-u28v.policy, rules name only tag u28vwork (own e2e-u28v-* qubes); no package change" >> /root/e2e/SWAP.log
bash $D/81-f04-baremetal.sh < /dev/null > $D/f04.log 2>&1; rc=$?
echo "[[exit $rc]]" >> $D/f04.log
rm -f /etc/qubes-rpc/policy/qubes.FileCopy /etc/qubes-rpc/policy/qubes.Filecopy /etc/qubes/policy.d/29-e2e-u28v.policy
echo "$(date -u +%FT%TZ) EXP-U28-ver END policy test: the three files removed (legacy dir: $(ls -A /etc/qubes-rpc/policy | tr '\n' ' ')), e2e-u28v qubes left: $(qvm-ls --raw-list | grep -c e2e-u28v)" >> /root/e2e/SWAP.log
tail -2 /root/e2e/SWAP.log
