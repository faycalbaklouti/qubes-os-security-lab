#!/bin/bash
# PR QubesOS/qubes-app-linux-split-gpg2#43: OpenPGP key-usage checks on SIGKEY/SETKEY, over real qrexec.
set -u
L=/root/e2e/L3/log43; mkdir -p $L
exec > >(tee $L/run.log) 2>&1
D=/root/e2e/L3
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
grep Gpg2 /etc/qubes/policy.d/30-e2e-l3.policy
for v in e2e-l3-gvs e2e-l3-gvp e2e-l3-gc; do qvm-check -q $v 2>/dev/null && qvm-remove -f $v; done
qvm-create -q -C AppVM -t e2e-l3-tsg2b -l red --prop netvm= e2e-l3-gvs
qvm-create -q -C AppVM -t e2e-l3-tsg2p -l red --prop netvm= e2e-l3-gvp
qvm-create -q -C AppVM -t e2e-l3-tsg2b -l red --prop netvm= e2e-l3-gc
qvm-service e2e-l3-gc split-gpg2-client on
for v in e2e-l3-gvs e2e-l3-gvp e2e-l3-gc; do qvm-tags $v add e2e-l3; qvm-start -q $v; echo "$v: $(qvm-run -q --pass-io $v 'rpm -q split-gpg2 gnupg2 | tr "\n" " "; sha256sum /usr/lib/python3*/site-packages/splitgpg2/__init__.py | cut -c1-16')"; done
qvm-run -q --pass-io e2e-l3-gc 'cat > /home/user/sg2_probe.py' < $D/sg2_probe.py
for v in e2e-l3-gvs e2e-l3-gvp; do
  echo; echo "######## server $v"
  qvm-run -q --pass-io $v 'cat > /tmp/setup.sh; bash /tmp/setup.sh' < $D/sg2_vault_setup.sh
  for f in l3-colons.txt l3-sign-ssh.pub l3-pub.asc; do qvm-run -q --pass-io $v "cat ~/$f" | qvm-run -q --pass-io e2e-l3-gc "cat > ~/$f"; done
  echo "--- raw Assuan probe from e2e-l3-gc (pkdecrypt_autoaccept=yes, pksign_autoaccept=no; prompt stub answers yes only for C)"
  qvm-run -q --pass-io $v 'echo no > ~/l3-answer; : > ~/l3-prompts.log'
  qvm-run -q --pass-io e2e-l3-gc "python3 ~/sg2_probe.py $v ~/l3-colons.txt ~/l3-sign-ssh.pub 2>&1 | sed -n '1,/== C:/p'"
  qvm-run -q --pass-io $v 'echo yes > ~/l3-answer'
  qvm-run -q --pass-io e2e-l3-gc "python3 ~/sg2_probe.py $v ~/l3-colons.txt ~/l3-sign-ssh.pub 2>&1 | sed -n '/== C:/,\$p'"
  echo "server prompt log:"; qvm-run -q --pass-io $v 'cat ~/l3-prompts.log' | sed 's/^/  /'
  echo "--- normal use with real gpg in e2e-l3-gc through split-gpg2-client"
  qvm-run -q --pass-io $v 'echo no > ~/l3-answer; : > ~/l3-prompts.log'
  qvm-run -q --pass-io e2e-l3-gc "set +e; echo SPLIT_GPG2_SERVER_DOMAIN=$v > ~/.config/split-gpg2-rc 2>/dev/null || { mkdir -p ~/.config; echo SPLIT_GPG2_SERVER_DOMAIN=$v > ~/.config/split-gpg2-rc; }
    systemctl --user restart split-gpg2-client.service; sleep 1
    rm -f ~/.gnupg/pubring.kbx*; gpg -q --import ~/l3-pub.asc 2>&1 | tail -1
    echo hello-l3 > ~/m.txt
    gpg -q --batch --yes --trust-model always -e -r l3@example.org -o ~/m.gpg ~/m.txt
    echo \"decrypt: \$(gpg -q --batch -d ~/m.gpg 2>&1 | tr '\n' ' ')\"
    gpg -q --batch --yes --trust-model always --throw-keyids -e -r l3@example.org -o ~/m2.gpg ~/m.txt
    echo \"decrypt --throw-keyids: \$(gpg -q --batch --try-all-secrets -d ~/m2.gpg 2>&1 | grep -v '^gpg: anonymous recipient' | tr '\n' ' ')\""
  qvm-run -q --pass-io e2e-l3-gc "gpg -q --batch --yes -u l3@example.org --detach-sign -o ~/m.sig ~/m.txt; echo \"sign with prompt denied: exit=\$?\""
  qvm-run -q --pass-io $v 'echo yes > ~/l3-answer'
  qvm-run -q --pass-io e2e-l3-gc "gpg -q --batch --yes -u l3@example.org --detach-sign -o ~/m.sig ~/m.txt; echo \"sign with prompt approved: exit=\$?\"; gpg --verify ~/m.sig ~/m.txt 2>&1 | grep -E 'Good|BAD'"
  echo "server prompt log:"; qvm-run -q --pass-io $v 'cat ~/l3-prompts.log' | sed 's/^/  /'
done
for v in e2e-l3-gvs e2e-l3-gvp e2e-l3-gc; do qvm-shutdown -q --wait $v; done
echo "== done $(date -u +%FT%TZ)"
