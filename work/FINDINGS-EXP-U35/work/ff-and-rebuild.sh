#!/bin/sh
set -eu
export GIT_LFS_SKIP_SMUDGE=1
L=/srv/lanes/FINDINGS-EXP-U35; T=$L/tracker
OURS="advisories/04-community-projects docs/audits proofs/QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14 proofs/QubesOS__qubes-virtgpu-host__no-preview-packages proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands proofs/virgl__virglrenderer__1.3.0-missing-drm-fixes proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks proofs/virgl__virglrenderer__amdgpu-gem-blob-size proofs/virgl__virglrenderer__amdgpu-shmem-null-deref"
cd $T
echo "before: $(git rev-parse HEAD)"
git reset -q
echo "status after reset (non-untracked lines): $(git status --porcelain | grep -v '^??' | wc -l)"
git fetch -q origin
git merge --ff-only -q origin/main
echo "after: $(git rev-parse HEAD)"
echo "status (non-untracked lines): $(git status --porcelain | grep -v '^??' | wc -l)"
git status --porcelain | grep '^??' | sed 's/^?? //' | sort
git rev-parse HEAD > $L/BASE.txt
cd $L && sh work/rebuild.sh > work/rebuild.out 2>&1; echo "rebuild rc=$?"
tail -4 work/rebuild.out
cd $T && git add -N $OURS && echo "ita lines: $(git status --porcelain | grep -c '^ A')" && echo "other lines: $(git status --porcelain | grep -v '^ A' | wc -l)"
