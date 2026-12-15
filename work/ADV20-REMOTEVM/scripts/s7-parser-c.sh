set -u
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
awk 'NR>=1556 && NR<=1600 || NR>=1819 && NR<=1928 {printf "%d: %s\n", NR, $0}' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/parser-4315.py
echo "################ git diff v4.3.15..origin/main -- qrexec/policy/parser.py"
git diff v4.3.15 origin/main -- qrexec/policy/parser.py
echo "################ git diff v4.3.15..origin/main -- daemon/qrexec-daemon.c"
git diff v4.3.15 origin/main -- daemon/qrexec-daemon.c
echo "################ daemon: policy_source / source-qube handling (v4.3.15)"
git show v4.3.15:daemon/qrexec-daemon.c > /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qrexec-daemon-4315.c
grep -n -e policy_source -e requested_source -e source_qube -e 'source-qube' -e remote_domain_name -e 'requested_target' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qrexec-daemon-4315.c | head -80
