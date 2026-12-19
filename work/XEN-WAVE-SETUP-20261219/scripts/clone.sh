set -e
cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work
if [ ! -d xen.git ]; then
  git clone --bare --reference /srv/qubes-lab/repos/xen --dissociate https://gitlab.com/xen-project/xen.git xen.git > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/clone.log 2>&1
fi
git -C xen.git rev-parse RELEASE-4.19.6 RELEASE-4.19.6^{commit} RELEASE-4.22.0 RELEASE-4.22.0^{commit}
git -C xen.git branch -a | wc -l; git -C xen.git log -1 --format='%H %cd' staging
du -sh xen.git
echo CLONE_DONE
