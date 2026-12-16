#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
arm=$1
pkg=$2
exec > "$d/logs/mgmt-$arm.log" 2>&1
set -x
since=$(date '+%Y-%m-%d %H:%M:%S')
qvm-run -p -u root --no-gui "$MG" "cd /home/user/QubesIncoming/dom0 && rpm -Uvh --oldpackage --replacepkgs $pkg && rpm -q qubes-ansible qubes-ansible-admin && sha256sum /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py && grep strategy /etc/ansible/ansible.cfg && ansible-playbook -i inventory play.yml; echo PLAY_RC=\$?"
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E '^(disp-mgmt-|e2e-u45a2-)' || true
journalctl --since "$since" --no-pager -o cat | grep -E 'qrexec: (ansible\.|qubes\.(AnsibleVM|VMRootShell|Filecopy)\+)' || echo "no matching qrexec log lines"
cat /run/qubes/policy.d/30-qubes-ansible.policy || echo "no /run/qubes/policy.d/30-qubes-ansible.policy"
