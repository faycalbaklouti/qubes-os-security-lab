#!/bin/bash
# K4 run A: SHIPPED qubes-split-ssh 1.1.0. (1) the issue's reproducer, verbatim, in a fresh vault; (2) the client's view after a vault boot, then after split-ssh reload.
. /root/e2e/K4/lib.sh
{
hdr "runA"
echo; echo "### A1. issue reproducer, run verbatim as user in a fresh vault (e2e-k4-repro1) with the shipped package"
timeout 300 qvm-start e2e-k4-repro1
vrun e2e-k4-repro1 'echo "$(rpm -q qubes-split-ssh), getenforce $(getenforce)"'
cat $D/repro.txt | vrun e2e-k4-repro1 'mkdir -p /tmp/k4 && cat > /tmp/k4/repro.txt'
vrun e2e-k4-repro1 'bash -s' < $D/runner.sh
timeout 200 qvm-shutdown --wait e2e-k4-repro1
echo; echo "### A2. vault with four keys (three with option files, one without) and the Ansible boot hook"
timeout 300 qvm-start $V
vrun $V 'sh -s' < $D/v-prep.sh
timeout 300 qvm-start $C
vrun -u root $C "echo $V > /rw/config/split-ssh-vault; systemctl start split-ssh-forwarder@work.service; sleep 2; systemctl is-active split-ssh-forwarder@work.service"
echo; echo "### A3. SHIPPED: vault rebooted, keys loaded by the service at boot; 45 s later"
timeout 200 qvm-shutdown --wait $V; timeout 300 qvm-start $V; sleep 45
vault_state $V
vrun -u root $V 'ausearch -m avc -ts boot -c start-agent 2>/dev/null | grep denied | sed "s/^.*avc:/avc:/"'
vrun $C 'sh -s' < $D/c-obs.sh
echo; echo "### A4. SHIPPED: after the user runs 'split-ssh reload work' in the vault; 40 s later"
vrun $V 'split-ssh reload work'; sleep 40
vault_state $V
vrun $C 'sh -s' < $D/c-obs.sh
hdr "runA done"
} 2>&1 | tee $D/runA-shipped.log
