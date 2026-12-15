set -u
R=/srv/qubes-lab/runs/completion-20261212
echo "######## core-admin integ misc.py TC_10_RemoteVM (lines 190-300)"
sed -n '190,300p' /srv/qubes-lab/repos/qubes-core-admin/qubes/tests/integ/misc.py
echo "######## qrexec tests 124.. (lines 2375-2560)"
cd $R/ADV20-REMOTEVM/src/qubes-core-qrexec
git show origin/main:qrexec/tests/policy/parser.py | sed -n '2375,2560p'
