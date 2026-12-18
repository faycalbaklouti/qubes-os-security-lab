#!/bin/sh
# Records where the audited branches are now and whether the statements that depend on them still hold.
# Usage: heads-check.sh [patch-to-test-against-virglrenderer-main]
set -u
date -u +%FT%TZ
echo '== heads: audited commit and the commit now'
while read -r url ref audited; do
  now=$(git ls-remote "$url" "$ref" | cut -f1)
  if [ "$now" = "$audited" ]; then state=unchanged; else state=moved; fi
  echo "$url $ref: audited $audited, now $now ($state)"
done <<EOF
https://github.com/QubesOS/qubes-virtgpu-host.git refs/heads/main b81683f9b12d2e6aa3713da060af6aea92660d7b
https://github.com/QubesOS/qubes-vhost-frontend.git refs/heads/xenbus 890f0694ddeff74a9ddf6790456b0d779dcddaee
https://github.com/QubesOS/vhost.git refs/heads/xen-frontend 479090d4e28572a6b3c365c2838dc27edd793807
https://github.com/QubesOS/rust-vmm-xen.git refs/heads/virtio-pvh 96695ad21678039c0e39757989076f27675ededd
https://github.com/QubesOS/rust-vmm.git refs/heads/os-handle f811a5d05cef9c483b822960f82fd4dee334ad01
https://github.com/magma-gpu/rutabaga_gfx.git refs/heads/main 5b1daf876a5d5e9191f32ee4bd23215601f9d370
https://gitlab.freedesktop.org/virgl/virglrenderer.git refs/heads/main 9dd172116e7939ebb570b2b2f32633c968ca35e3
EOF

rm -rf vr vf
git clone -q --filter=blob:none https://gitlab.freedesktop.org/virgl/virglrenderer.git vr
echo
echo "== virglrenderer main is $(git -C vr rev-parse HEAD)"
echo '$ git log --format="%h %s" 9dd172116e79..HEAD -- src/drm src/virglrenderer.c src/virgl_resource.c src/virgl_resource.h'
git -C vr log --format='%h %s' 9dd172116e79..HEAD -- src/drm src/virglrenderer.c src/virgl_resource.c src/virgl_resource.h
echo "(end of list; $(git -C vr rev-list --count 9dd172116e79..HEAD) commits since the audited commit in all)"
echo '$ git grep -n "ALIGN_POT(obj->base.size, getpagesize()) != blob_size" HEAD -- src/drm'
git -C vr grep -n 'ALIGN_POT(obj->base.size, getpagesize()) != blob_size' HEAD -- src/drm
echo '$ git grep -c "blob_size" HEAD -- src/drm/amdgpu/amdgpu_renderer.c'
git -C vr grep -c 'blob_size' HEAD -- src/drm/amdgpu/amdgpu_renderer.c
if [ -n "${1:-}" ]; then
  echo '$ git apply --check <the patch>'
  git -C vr apply --check "$1" && echo 'the patch applies to this main'
fi
echo '$ git tag --sort=-creatordate | head -2'
git -C vr tag --sort=-creatordate | head -2
for c in 9368c896 375e6cb9 471447c8b35d; do
  echo "$ git tag --contains $c"
  git -C vr tag --contains "$c"
  echo '(end of list)'
done

git clone -q https://github.com/QubesOS/qubes-vhost-frontend.git vf
echo
echo "== qubes-vhost-frontend xenbus is $(git -C vf rev-parse HEAD)"
echo '$ git log --format="%h %cI %s" 890f0694ddef..HEAD'
git -C vf log --format='%h %cI %s' 890f0694ddef..HEAD
echo '$ git grep -n "VhostUserProtocolFeatures::" HEAD -- src'
git -C vf grep -n 'VhostUserProtocolFeatures::' HEAD -- src
echo '$ git grep -n -i -e shmem -e backend_req HEAD -- src'
git -C vf grep -n -i -e shmem -e backend_req HEAD -- src || echo '(no match)'
rm -rf vr vf
