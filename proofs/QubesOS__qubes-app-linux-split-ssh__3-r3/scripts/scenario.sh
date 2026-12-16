#!/bin/bash
# The user's setup on one build, seen from a client qube after a vault boot: scenario.sh <template> <stock|eonly|fix> [errors]
. /root/proof/scripts/lib.sh
T=$1; VAR=$2; ERR=${3:-}
names $T
{
hdr "scenario: template $T, build in the template: $(cat $D/state.$T)"
waitq
for q in $C $V; do
  if qvm-check -q $q 2>/dev/null; then timeout 120 qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q >/dev/null; fi
done
qvm-create --class AppVM --template $T --label black --property netvm= $V
qvm-create --class AppVM --template $T --label red --property netvm= $C
echo "qubes.SshAgent +work $C $V allow" > $POL
echo "\$ cat $POL"; cat $POL

echo; echo "### S1. vault: five keys and the boot hook of the split_ssh Ansible role"
timeout 600 qvm-start $V
vrun $V 'sh -s' < $D/scripts/v-prep.sh
timeout 300 qvm-shutdown --wait $V
timeout 600 qvm-start $C
vrun -u root $C "echo $V > /rw/config/split-ssh-vault && systemctl start split-ssh-forwarder@work.service && systemctl is-active split-ssh-forwarder@work.service"

echo; echo "### S2. the vault boots, the boot hook restarts split-ssh-agent@work.service, the service loads the keys"
timeout 600 qvm-start $V
vrun -u root $V 'sh -s 5' < $D/scripts/v-state.sh
echo "service timeline (each ssh-add runs in its own runuser session):"
vrun -u root $V 'journalctl -b -u split-ssh-agent@work.service -o short-precise --no-pager | grep -E "Started|session opened" | tail -8'
vrun $C 'sh -s' < $D/scripts/c-obs.sh

echo; echo "### S3. 130 s after the service started (the -t 60 key should be gone)"
vrun -u root $V 'sh -s 130' < $D/scripts/v-wait.sh
vrun -u root $V 'sh -s' < $D/scripts/v-state.sh
vrun $C 'sh -s' < $D/scripts/c-obs.sh

if [ "$ERR" = errors ]; then
  echo; echo "### E1. split-ssh reload work with an option file the vault user can't read (mode 000)"
  vrun $V 'cd ~/.ssh/identities.d/work && chmod 000 id_confirm.ssh-add-option && ls -l id_confirm.ssh-add-option; echo "\$ split-ssh reload work"; split-ssh reload work; echo "(exit $?)"; echo "\$ split-ssh list work"; split-ssh list work; echo "(exit $?)"'
  vrun $C 'sh -s' < $D/scripts/c-obs.sh

  echo; echo "### E1b. the option file readable again; split-ssh add work (no arguments) scans the directory"
  vrun $V 'cd ~/.ssh/identities.d/work && chmod 600 id_confirm.ssh-add-option && ls -l id_confirm.ssh-add-option; echo "\$ split-ssh add work"; split-ssh add work; echo "(exit $?)"; echo "\$ split-ssh list work"; split-ssh list work'
  vrun $C 'sh -s' < $D/scripts/c-obs.sh

  echo; echo "### E2. the service restarted while one option file is a dangling link"
  vrun $V 'cd ~/.ssh/identities.d/work && ln -sf /nonexistent id_confirm.ssh-add-option && ls -l id_confirm.ssh-add-option'
  vrun -u root $V 'systemctl restart split-ssh-agent@work.service; sleep 12; systemctl status --no-pager split-ssh-agent@work.service | grep -m1 "Active:"; echo "restarts: $(systemctl show -p NRestarts --value split-ssh-agent@work.service)"; journalctl -b -u split-ssh-agent@work.service --no-pager -o cat | grep "^cat:" | tail -2'
  vrun $C 'sh -s' < $D/scripts/c-obs.sh

  echo; echo "### E3. the option file fixed again; the next automatic restart loads the keys"
  vrun $V 'cd ~/.ssh/identities.d/work && rm id_confirm.ssh-add-option && echo "-c" > id_confirm.ssh-add-option && ls -l id_confirm.ssh-add-option'
  vrun -u root $V 'sh -s 5' < $D/scripts/v-state.sh
  vrun $C 'sh -s' < $D/scripts/c-obs.sh
fi
timeout 300 qvm-shutdown --wait $C $V
hdr "scenario done"
} 2>&1 | tee $D/logs/scenario-$T-$VAR.log
