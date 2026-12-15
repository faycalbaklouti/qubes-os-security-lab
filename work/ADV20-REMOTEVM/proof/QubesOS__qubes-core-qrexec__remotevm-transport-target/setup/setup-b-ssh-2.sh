#!/bin/bash
# Lab B (Remote-QubesOS), step 2: accept the local relay's key, park the sshd on the rendezvous, policy.
# usage: setup-b-ssh-2.sh '<client public key of the local relay>'
set -u
CLIENTKEY=${1:?local relay public key}
echo "$CLIENTKEY" | qvm-run -q -p --no-gui air-relay 'mkdir -p -m 700 ~/.ssh; cat > ~/.ssh/authorized_keys; chmod 600 ~/.ssh/authorized_keys; restorecon -R ~/.ssh 2>/dev/null; ls -laZ ~/.ssh'
qvm-run -q -u root --no-gui air-relay 'pkill -f "socat TCP:10.0.2.2:42023" ; nohup sh -c "while true; do socat TCP:10.0.2.2:42023 TCP:127.0.0.1:22; sleep 1; done" > /dev/null 2>&1 &' < /dev/null
cat > /root/adv20/files/30-adv20.policy <<'EOS'
# ADV20-REMOTEVM test policy on the second Qubes OS (throwaway lab).
# a20-work is a RemoteVM here: the calling qube of the other Qubes OS, reached through air-relay.
# This system accepts its calls for both air-vault and air-drop.
test.Where      *  a20-work  air-vault  allow
test.Where      *  a20-work  air-drop   allow
qubes.Filecopy  *  a20-work  air-vault  allow
qubes.Filecopy  *  a20-work  air-drop   allow
EOS
rm -rf /root/adv20/lint; mkdir -p /root/adv20/lint/policy.d
cp -a /etc/qubes/policy.d/. /root/adv20/lint/policy.d/
cp /root/adv20/files/30-adv20.policy /root/adv20/lint/policy.d/
qubes-policy-lint /root/adv20/lint/policy.d/30-adv20.policy && install -m 644 /root/adv20/files/30-adv20.policy /etc/qubes/policy.d/30-adv20.policy
echo "policy installed rc=$?"
qvm-run -q -p --no-gui air-relay 'pgrep -af "socat TCP:10.0.2.2" | head -3' < /dev/null
