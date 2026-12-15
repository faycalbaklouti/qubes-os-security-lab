#!/bin/sh
# Rebuilds the eight proof folders in the tracker clone from the raw evidence and copies the pages in.
set -e
cd /srv/lanes/FINDINGS-EXP-U35/tracker
rm -rf proofs/QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14 proofs/QubesOS__qubes-virtgpu-host__no-preview-packages proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands proofs/virgl__virglrenderer__1.3.0-missing-drm-fixes proofs/virgl__virglrenderer__amdgpu-gem-blob-size proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks proofs/virgl__virglrenderer__amdgpu-shmem-null-deref advisories/04-community-projects docs/audits
cd /srv/lanes/FINDINGS-EXP-U35
python3 work/build_proofs.py
