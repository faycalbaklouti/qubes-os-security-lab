set -u
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
git show v4.3.15:rpm_spec/qubes-qrexec.spec.in | sed -n '20,125p'
echo "################ dom0 spec"
git show v4.3.15:rpm_spec/qubes-qrexec-dom0.spec.in | sed -n '20,140p'
echo "################ Makefile targets"
git show v4.3.15:Makefile | head -60
