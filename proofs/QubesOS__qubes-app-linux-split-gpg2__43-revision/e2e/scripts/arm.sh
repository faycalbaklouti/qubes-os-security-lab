#!/bin/bash
# dom0: one test arm against one vault qube. usage: arm.sh <label> <vault-qube>
set -u
label=$1 v=$2 c=sg2-client B=/root/e2e/sg2test
echo "######## $label: vault $v, $(date -u +%FT%TZ), dom0 $(uname -r), xen $(xl info | awk '/xen_version/{print $3}'), boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-start -q "$v" 2>/dev/null; qvm-start -q $c 2>/dev/null
echo "$v: $(qvm-run -q --pass-io "$v" 'rpm -q split-gpg2 gnupg2 | tr "\n" " "; sha256sum /usr/lib/python3*/site-packages/splitgpg2/__init__.py | cut -c1-16')"
echo "$c: $(qvm-run -q --pass-io $c 'rpm -q split-gpg2 gnupg2 | tr "\n" " "')"
qvm-run -q --pass-io "$v" 'cat > /tmp/setup.sh; bash /tmp/setup.sh' < $B/vault_setup.sh
for f in sg2-colons.txt sg2-sign-ssh.pub sg2-pub.asc; do
    qvm-run -q --pass-io "$v" "cat ~/$f" | qvm-run -q --pass-io $c "cat > ~/$f"
done
qvm-run -q --pass-io $c 'cat > ~/sg2_probe.py' < $B/sg2_probe.py
qvm-run -q --pass-io $c 'cat > ~/client_use.sh' < $B/client_use.sh
echo "--- raw Assuan probe from the client (pkdecrypt_autoaccept = yes, pksign_autoaccept = no; the prompt stub says no for A and B, yes for C)"
qvm-run -q --pass-io "$v" 'echo no > ~/sg2-answer; : > ~/sg2-prompts.log'
qvm-run -q --pass-io $c "python3 ~/sg2_probe.py $v ~/sg2-colons.txt ~/sg2-sign-ssh.pub A B"
qvm-run -q --pass-io "$v" 'echo yes > ~/sg2-answer'
qvm-run -q --pass-io $c "python3 ~/sg2_probe.py $v ~/sg2-colons.txt ~/sg2-sign-ssh.pub C"
echo "vault prompt log:"; qvm-run -q --pass-io "$v" 'cat ~/sg2-prompts.log' | sed 's/^/  /'
echo "--- normal use: real gpg in the client through split-gpg2-client"
qvm-run -q --pass-io "$v" 'echo no > ~/sg2-answer; : > ~/sg2-prompts.log'
qvm-run -q --pass-io $c "bash ~/client_use.sh $v decrypt"
echo "vault prompt log after decrypting:"; qvm-run -q --pass-io "$v" 'cat ~/sg2-prompts.log' | sed 's/^/  /'
qvm-run -q --pass-io "$v" ': > ~/sg2-prompts.log'
qvm-run -q --pass-io $c "bash ~/client_use.sh $v sign-denied"
qvm-run -q --pass-io "$v" 'echo yes > ~/sg2-answer'
qvm-run -q --pass-io $c "bash ~/client_use.sh $v sign-approved"
echo "vault prompt log after signing:"; qvm-run -q --pass-io "$v" 'cat ~/sg2-prompts.log' | sed 's/^/  /'
qvm-shutdown -q --wait "$v"
echo "== $label done $(date -u +%FT%TZ)"
