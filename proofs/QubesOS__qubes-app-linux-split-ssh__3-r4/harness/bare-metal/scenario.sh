#!/bin/bash
# scenario.sh <template> <label>: the user's setup on one build, seen from a client qube after a vault boot
. /root/e2e/REV-SPLITSSH3-DEMI-20261218/scripts/lib.sh
T=$1; LABEL=$2; names $T
S=$W/scripts
{
hdr "scenario ($LABEL): template $T, build in the template: $(cat $W/state.$T), vault $V, client $C"
waitq
for q in $C $V; do
  if qvm-check -q $q 2>/dev/null; then timeout 120 qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q >/dev/null; fi
done
qvm-create --class AppVM --template $T --label black --property netvm= $V
qvm-create --class AppVM --template $T --label red --property netvm= $C
echo "\$ cat $POL"; cat $POL

echo; echo "### S1. vault: five keys, the boot hook of the split_ssh Ansible role, an audit exec watch where auditctl exists"
timeout 600 qvm-start $V
vrun $V 'sh -s' < $S/v-prep.sh
vrun -u root $V 'sh -s' < $S/v-audit.sh
timeout 300 qvm-shutdown --wait $V
timeout 600 qvm-start $C
vrun -u root $C "echo $V > /rw/config/split-ssh-vault && systemctl start split-ssh-forwarder@work.service && systemctl is-active split-ssh-forwarder@work.service"

echo; echo "### S2. the vault boots; the boot hook restarts split-ssh-agent@work.service, which loads the keys"
timeout 600 qvm-start $V
vrun -u root $V 'sh -s 5' < $S/v-state.sh
echo "service journal this boot:"
vrun -u root $V 'journalctl -b -u split-ssh-agent@work.service -o short-precise --no-pager | tail -14'
vrun $C 'sh -s' < $S/c-obs.sh

echo; echo "### S3. 130 s after the service started: the -t 60 key must be gone"
vrun -u root $V 'sh -s 130' < $S/v-wait.sh
vrun -u root $V 'sh -s' < $S/v-state.sh
vrun $C 'sh -s' < $S/c-obs.sh

echo; echo "### S4. askpass instrument (lab only): the service's agent gets SSH_ASKPASS=/usr/local/bin/rvss-askpass (logs the prompt, answers yes) and SSH_ASKPASS_REQUIRE=force; the service restarts"
vrun -u root $V 'sh -s' < $S/v-askpass.sh
vrun -u root $V 'sh -s 4' < $S/v-state.sh
vrun $C 'sh -s' < $S/c-obs.sh
vrun $V 'echo "askpass prompts logged in the vault:"; cat ~/askpass.log 2>/dev/null || echo "(none)"'

echo; echo "### E1. split-ssh reload work with an option file the vault user can't read (mode 000)"
vrun $V 'cd ~/.ssh/identities.d/work && chmod 000 id_confirm.ssh-add-option && ls -l id_confirm.ssh-add-option; echo "\$ split-ssh reload work"; split-ssh reload work; echo "(exit $?)"; echo "\$ split-ssh list work"; split-ssh list work; echo "(exit $?)"'
vrun $C 'sh -s' < $S/c-obs.sh

echo; echo "### E2. the option file readable again: split-ssh add work scans the directory; split-ssh add work <file> passes a key through"
vrun $V 'cd ~/.ssh/identities.d/work && chmod 600 id_confirm.ssh-add-option; echo "\$ split-ssh add work"; split-ssh add work; echo "(exit $?)"; ssh-keygen -q -t ed25519 -N "" -C dummy-test -f /tmp/dummy-key; echo "\$ split-ssh add work /tmp/dummy-key"; split-ssh add work /tmp/dummy-key; echo "(exit $?)"; echo "\$ split-ssh list work"; split-ssh list work'

echo; echo "### E3. the service restarted while one option file is a dangling link"
vrun $V 'cd ~/.ssh/identities.d/work && ln -sf /nonexistent id_confirm.ssh-add-option && ls -l id_confirm.ssh-add-option'
vrun -u root $V 'systemctl restart split-ssh-agent@work.service; sleep 15; systemctl status --no-pager split-ssh-agent@work.service | grep -m1 "Active:"; echo "restarts: $(systemctl show -p NRestarts --value split-ssh-agent@work.service)"; echo "journal lines naming the option file since the restart:"; journalctl -u split-ssh-agent@work.service --no-pager -o cat --since "-60s" | grep -F "id_confirm.ssh-add-option" | tail -3; echo "(end of journal lines)"'
vrun -u root $V 'sh -s' < $S/v-state.sh
vrun $C 'sh -s' < $S/c-obs.sh

echo; echo "### E4. the option file fixed; split-ssh reload work"
vrun $V 'cd ~/.ssh/identities.d/work && rm id_confirm.ssh-add-option && echo "-c" > id_confirm.ssh-add-option; echo "\$ split-ssh reload work"; split-ssh reload work; echo "(exit $?)"'
vrun -u root $V 'sh -s' < $S/v-state.sh
vrun $C 'sh -s' < $S/c-obs.sh

echo; echo "### P. SELinux (Fedora): labels, exec records of the watched files, AVC denials this boot, and the lib_t probe"
vrun -u root $V 'sh -s' < $S/v-selinux.sh

timeout 300 qvm-shutdown --wait $C $V
hdr "scenario done"
} 2>&1 | tee $W/logs/scenario-$T-$LABEL.log
