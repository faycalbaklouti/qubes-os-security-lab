#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
exec > "$d/logs/fix-extra.log" 2>&1
set -x
rpm -q qubes-ansible
cd "$d/play"
since=$(date '+%Y-%m-%d %H:%M:%S')
rc=0
ansible-playbook -i inventory play.yml || rc=$?
echo "PLAY_RC(second run)=$rc"
rc=0
ansible-playbook -i inventory2 play2.yml || rc=$?
echo "PLAY_RC(two hosts)=$rc"
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E '^(disp-mgmt-|e2e-u45a2-)' || true
journalctl --since "$since" --no-pager -o cat | grep -E 'qrexec: qubes\.VMRootShell\+' || echo "no matching qrexec log lines"
cat /run/qubes/policy.d/30-qubes-ansible.policy || echo "no /run/qubes/policy.d/30-qubes-ansible.policy"
qvm-prefs "$DVM" maxmem 200000
qvm-prefs "$DVM" memory 200000
rc=0
ansible-playbook -i inventory play.yml || rc=$?
echo "PLAY_RC(disposable cannot start)=$rc"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep -E '^(disp-mgmt-|e2e-u45a2-)' || true
cat /run/qubes/policy.d/30-qubes-ansible.policy || echo "no /run/qubes/policy.d/30-qubes-ansible.policy"
qvm-prefs --default "$DVM" memory
qvm-prefs --default "$DVM" maxmem
for v in $(qvm-ls --raw-list | grep -E '^disp-mgmt-e2e-u45a2-wk-[0-9a-f]{8}$'); do
    qvm-prefs "$v" klass
    qvm-prefs "$v" auto_cleanup
    qvm-remove --force "$v"
done
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E '^(disp-mgmt-|e2e-u45a2-)' || true
