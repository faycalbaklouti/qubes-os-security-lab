#!/bin/sh
set -u
# The clone has LFS pointer files only; never let git-lfs try to fetch objects (a smudge failure once left ops/ half updated).
export GIT_LFS_SKIP_SMUDGE=1
L=/srv/lanes/FINDINGS-EXP-U35; T=/srv/lanes/FINDINGS-EXP-U35/tracker; AT=/srv/lanes/FINDINGS-EXP-U35/work/applytest
OURS="advisories/04-community-projects docs/audits proofs/QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14 proofs/QubesOS__qubes-virtgpu-host__no-preview-packages proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands proofs/virgl__virglrenderer__1.3.0-missing-drm-fixes proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks proofs/virgl__virglrenderer__amdgpu-gem-blob-size proofs/virgl__virglrenderer__amdgpu-shmem-null-deref"
cd $T && test -z "$(git status --porcelain | grep -v '^ A')" || { echo "clone has changes outside the new files:"; git status --porcelain | grep -v '^ A'; exit 1; }
git add -N $OURS && git diff -- $OURS > $L/docs.patch && git diff --shortstat -- $OURS && sha256sum $L/docs.patch
rm -rf $AT && GIT_LFS_SKIP_SMUDGE=1 git clone -q ssh://aws/srv/qubes-lab/tracker $AT || exit 1
cd $AT && echo "fresh clone at $(git rev-parse HEAD), base $(cat $L/BASE.txt)"
test -z "$(git status --porcelain)" && echo clean-before
git apply --3way --whitespace=nowarn $L/docs.patch; echo "apply rc=$?"
echo "status lines after apply: $(git status --porcelain | wc -l)"
(cd $AT && find advisories/04-community-projects docs/audits proofs/QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14 proofs/QubesOS__qubes-virtgpu-host__no-preview-packages proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands proofs/virgl__virglrenderer__1.3.0-missing-drm-fixes proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks proofs/virgl__virglrenderer__amdgpu-gem-blob-size proofs/virgl__virglrenderer__amdgpu-shmem-null-deref -type f -printf '%m %p\n' | sort) > $L/work/at.modes
(cd $T && find advisories/04-community-projects docs/audits proofs/QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14 proofs/QubesOS__qubes-virtgpu-host__no-preview-packages proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands proofs/virgl__virglrenderer__1.3.0-missing-drm-fixes proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks proofs/virgl__virglrenderer__amdgpu-gem-blob-size proofs/virgl__virglrenderer__amdgpu-shmem-null-deref -type f -printf '%m %p\n' | sort) > $L/work/tr.modes
diff $L/work/at.modes $L/work/tr.modes && echo "modes and file lists identical: $(wc -l < $L/work/at.modes) files"
(cd $AT && find advisories/04-community-projects docs/audits proofs/QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14 proofs/QubesOS__qubes-virtgpu-host__no-preview-packages proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands proofs/virgl__virglrenderer__1.3.0-missing-drm-fixes proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks proofs/virgl__virglrenderer__amdgpu-gem-blob-size proofs/virgl__virglrenderer__amdgpu-shmem-null-deref -type f -exec sha256sum {} + | sort -k2) > $L/work/at.sha
(cd $T && find advisories/04-community-projects docs/audits proofs/QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14 proofs/QubesOS__qubes-virtgpu-host__no-preview-packages proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands proofs/virgl__virglrenderer__1.3.0-missing-drm-fixes proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks proofs/virgl__virglrenderer__amdgpu-gem-blob-size proofs/virgl__virglrenderer__amdgpu-shmem-null-deref -type f -exec sha256sum {} + | sort -k2) > $L/work/tr.sha
diff $L/work/at.sha $L/work/tr.sha && echo "contents identical"
cd $AT/proofs/QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14/reproducers && for f in *.bin.hex; do xxd -r -p "$f" > "${f%.hex}"; done && sha256sum -c SHA256SUMS | tail -12
cd $AT/proofs/virgl__virglrenderer__amdgpu-gem-blob-size/harness && xxd -r fuzzer-input-blob-size.bin.hex | sha256sum
