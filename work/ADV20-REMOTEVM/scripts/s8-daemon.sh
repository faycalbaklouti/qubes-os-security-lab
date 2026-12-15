set -u
awk 'NR>=880 && NR<=1000 || NR>=1180 && NR<=1282 {printf "%d: %s\n", NR, $0}' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qrexec-daemon-4315.c
echo "######## doc/multifile-policy.markdown lines 20-80 (main)"
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
git show origin/main:doc/multifile-policy.markdown | sed -n '20,90p'
echo "######## qrexec-client-vm source-qube option (agent/qrexec-client-vm.c)"
git show v4.3.15:agent/qrexec-client-vm.c | grep -n -i -e 'source' | head -30
