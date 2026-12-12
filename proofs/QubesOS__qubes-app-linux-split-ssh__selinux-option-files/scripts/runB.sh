#!/bin/bash
# K4 run B: main b7082e9 + fix, built as an RPM with the repo's spec. (1) issue reproducer verbatim in a fresh vault; (2) client view after a vault boot; (3) regression.
. /root/e2e/K4/lib.sh
{
hdr "runB"
echo; echo "### install qubes-split-ssh-1.1.0-1.k4.fix.fc44 (main b7082e9 + fix) in the template"
waitq; timeout 200 qvm-shutdown --wait $V $C $T
waitq; timeout 300 qvm-start $T
vrun -u root $T "cd /root/k4 && sha256sum qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch.rpm && dnf -y --disablerepo='*' install ./qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch.rpm 2>&1 | tail -1; rpm -q qubes-split-ssh; getenforce; ls -Z /usr/lib/split-ssh/start-agent; sed -n '/grep -q -- \"PRIVATE/,/ssh-add \$opts/p' /usr/lib/split-ssh/start-agent"
waitq; timeout 200 qvm-shutdown --wait $T
qvm-create --class AppVM --template $T --label black --property netvm= --property memory=600 --property maxmem=0 e2e-k4-repro2

echo; echo "### B1. issue reproducer, run verbatim as user in a fresh vault (e2e-k4-repro2) with the fixed package"
waitq; timeout 300 qvm-start e2e-k4-repro2
vrun e2e-k4-repro2 'echo "$(rpm -q qubes-split-ssh), getenforce $(getenforce)"'
cat $D/repro.txt | vrun e2e-k4-repro2 'mkdir -p /tmp/k4 && cat > /tmp/k4/repro.txt'
vrun e2e-k4-repro2 'bash -s' < $D/runner.sh
waitq; timeout 200 qvm-shutdown --wait e2e-k4-repro2

echo; echo "### vault keys: same layout as in run A, regenerated (four keys, three with option files)"
waitq; timeout 300 qvm-start $V
vrun $V 'rm -rf ~/.ssh/identities.d/work ~/.ssh/known_hosts' && vrun $V 'sh -s' < $D/v-prep.sh
waitq; timeout 200 qvm-shutdown --wait $V

echo; echo "### B2. FIXED: vault booted (same four keys and boot hook as in run A), keys loaded by the service at boot; 10 s later"
waitq; timeout 300 qvm-start $V; waitq; timeout 300 qvm-start $C
vrun -u root $C "systemctl start split-ssh-forwarder@work.service"; sleep 10
vault_state $V
vrun $C 'sh -s' < $D/c-obs.sh
echo; echo "### B3. FIXED: 40 s later (the -t 30 key should be gone)"
sleep 40
vault_state $V
vrun $C 'sh -s' < $D/c-obs.sh
echo; echo "### B4. FIXED, regression: 'split-ssh reload work' still applies the options"
vrun $V 'split-ssh reload work'; sleep 2
vault_state $V
vrun $C 'sh -s' < $D/c-obs.sh

echo; echo "### R1. FIXED, regression: only the key without an option file is left; vault restarted (qvm-shutdown + qvm-start)"
vrun $V 'cd ~/.ssh/identities.d/work && rm -f id_confirm* id_life* id_dest* && ls'
waitq; timeout 200 qvm-shutdown --wait $V; waitq; timeout 300 qvm-start $V; sleep 15
vault_state $V
vrun $C 'sh -s' < $D/c-obs.sh
echo; echo "### R2. FIXED, regression: the checks of tests/splitssh/tests.py, run by hand against this vault and client"
vrun $V 'sh -s' < $D/tmirror-v.sh
vrun $C 'sh -s' < $D/tmirror-c.sh
vrun -u root $V 'echo "all AVC denials this boot: $(ausearch -m avc -ts boot 2>/dev/null | grep -c denied)"; ausearch -m avc -ts boot 2>/dev/null | grep denied | sed "s/^.*avc:/avc:/"'
hdr "runB done"
} 2>&1 | tee $D/runB-fixed.log
