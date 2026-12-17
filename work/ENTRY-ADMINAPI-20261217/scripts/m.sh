
set -u
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
echo "#### qrexec_policy in qubessalt"; grep -n 'def qrexec_policy' -A 40 qubes-mgmt-salt@main/qubessalt/__init__.py | head -60
echo "#### backup-restore-mgmt tag users"; grep -rn 'backup-restore-mgmt' --include='*.py' --include='*.sls' --include='*.policy' --include='*.spec*' . | grep -v '@master' | grep -v '/tests/' | head -20
python3 /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/scripts/methods.py /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217
