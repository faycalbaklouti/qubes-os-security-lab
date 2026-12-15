set -u
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
echo "######## doc/qrexec-remotevm.rst (main)"
git show origin/main:doc/qrexec-remotevm.rst
echo "######## diff of doc between release4.3 and main"
git diff --stat origin/release4.3 origin/main -- doc/qrexec-remotevm.rst | tail -2
echo "######## core-admin doc/qubes-vm/remotevm.rst"
cat /srv/qubes-lab/repos/qubes-core-admin/doc/qubes-vm/remotevm.rst
echo "######## core-admin qubes/vm/remotevm.py"
cat /srv/qubes-lab/repos/qubes-core-admin/qubes/vm/remotevm.py
echo "######## core-admin qubes/ext/relay.py"
cat /srv/qubes-lab/repos/qubes-core-admin/qubes/ext/relay.py
echo "######## core-admin HEAD"
cd /srv/qubes-lab/repos/qubes-core-admin && git log -1 --format='%H %ci %s' && git branch --show-current
