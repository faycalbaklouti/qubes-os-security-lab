cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work
timeout 60 git ls-remote https://xenbits.xen.org/git-http/xsa.git 2>&1 | head -3
if [ ! -d xsa.git ]; then timeout 1500 git clone --bare https://xenbits.xen.org/git-http/xsa.git xsa.git > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/xsa-clone.log 2>&1; echo "clone rc=$?"; fi
git -C xsa.git log -1 --format='%H %cd' 2>&1; git -C xsa.git ls-tree --name-only HEAD | wc -l; du -sh xsa.git
echo XSA_CLONE_DONE
