#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
arm=$1
pkg=$2
exec > "$d/logs/arm-$arm.log" 2>&1
set -x
rpm -Uvh --oldpackage --replacepkgs "$d/rpms/$pkg"
rpm -q qubes-ansible qubes-ansible-tests
sha256sum /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
grep strategy /etc/ansible/ansible.cfg
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E '^(disp-mgmt-|e2e-u45a2-)' || true
since=$(date '+%Y-%m-%d %H:%M:%S')
cd "$d/play"
rc=0
ansible-playbook -i inventory play.yml || rc=$?
echo "PLAY_RC=$rc"
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E '^(disp-mgmt-|e2e-u45a2-)' || true
journalctl --since "$since" --no-pager -o cat | grep -E 'qrexec: qubes\.(VMRootShell|VMShell|Filecopy|WaitForSession)\+' || echo "no matching qrexec log lines"
cat /run/qubes/policy.d/30-qubes-ansible.policy || echo "no /run/qubes/policy.d/30-qubes-ansible.policy"
qvm-run -p --no-gui "$M" 'cat /home/user/service-from-backup.log 2>/dev/null || echo "(no service-from-backup.log in the restored qube)"'
qvm-shutdown --wait "$M"
