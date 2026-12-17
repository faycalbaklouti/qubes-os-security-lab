#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
cd $V
exec > >(tee $V/logs/00-clone-setup.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
mkdir -p $V/src
[ -d $V/src/xen.git ] || git clone --bare --reference /srv/qubes-lab/runs/completion-20261212/EXP-U67/src/xen-upstream.git https://xenbits.xen.org/git-http/xen.git $V/src/xen.git
git -C $V/src/xen.git fetch -q https://xenbits.xen.org/git-http/xen.git '+refs/heads/staging:refs/heads/staging' '+refs/heads/stable-4.19:refs/heads/stable-4.19' '+refs/heads/stable-4.20:refs/heads/stable-4.20' '+refs/heads/stable-4.21:refs/heads/stable-4.21' '+refs/heads/stable-4.22:refs/heads/stable-4.22' '+refs/tags/RELEASE-4.19.6:refs/tags/RELEASE-4.19.6' 2>&1 | tail -3
for b in staging stable-4.19 stable-4.20 stable-4.21 stable-4.22 RELEASE-4.19.6; do echo "$b $(git -C $V/src/xen.git rev-parse $b) $(git -C $V/src/xen.git log -1 --format=%cd $b)"; done
[ -d $V/src/qubes-vmm-xen.git ] || git clone --bare --reference /srv/qubes-lab/repos/qubes-vmm-xen https://github.com/QubesOS/qubes-vmm-xen.git $V/src/qubes-vmm-xen.git
git -C $V/src/qubes-vmm-xen.git fetch -q origin '+refs/heads/*:refs/heads/*' '+refs/tags/*:refs/tags/*' 2>&1 | tail -3
git -C $V/src/qubes-vmm-xen.git branch | head
for b in release4.3 main; do echo "qubes-vmm-xen $b $(git -C $V/src/qubes-vmm-xen.git rev-parse $b) $(git -C $V/src/qubes-vmm-xen.git log -1 --format='%cd %s' $b)"; git -C $V/src/qubes-vmm-xen.git show $b:version; git -C $V/src/qubes-vmm-xen.git show $b:rel 2>/dev/null; done
