#!/bin/sh
# Shows whether the code behind findings 2 to 5 changed upstream after the audit: rutabaga_gfx main
# (cross-domain command loop, empty ring, second INIT), virglrenderer main (update_heap_info_in_shmem)
# and the state of virglrenderer merge request !1651, which the dropped duplicate points to.
set -u
date -u +%FT%TZ
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git clone -q --filter=blob:none https://github.com/magma-gpu/rutabaga_gfx.git "$tmp/rg"
echo "== rutabaga_gfx main is $(git -C "$tmp/rg" rev-parse HEAD); audited 5b1daf876a5d"
echo '$ git log --format="%h %cs %s" 5b1daf876a5d..HEAD -- src/cross_domain'
git -C "$tmp/rg" log --format='%h %cs %s' 5b1daf876a5d..HEAD -- src/cross_domain
echo "(end of list; $(git -C "$tmp/rg" rev-list --count 5b1daf876a5d..HEAD) commits since the audited commit in all)"
echo '$ git grep -n -e "get_mut(hdr.cmd_size as usize..)" -e "iovecs\[0\]" HEAD -- src/cross_domain'
git -C "$tmp/rg" grep -n -e 'get_mut(hdr.cmd_size as usize..)' -e 'iovecs\[0\]' HEAD -- src/cross_domain
echo '$ git show HEAD:src/cross_domain/context.rs | grep -n -A9 "fn initialize"'
git -C "$tmp/rg" show HEAD:src/cross_domain/context.rs | grep -n -A9 'fn initialize'
git clone -q --filter=blob:none https://gitlab.freedesktop.org/virgl/virglrenderer.git "$tmp/vr"
echo
echo "== virglrenderer main is $(git -C "$tmp/vr" rev-parse HEAD)"
echo '$ git show HEAD:src/drm/amdgpu/amdgpu_renderer.c | sed -n "/^update_heap_info_in_shmem/,/^}/p"'
git -C "$tmp/vr" show HEAD:src/drm/amdgpu/amdgpu_renderer.c | sed -n '/^update_heap_info_in_shmem/,/^}/p'
echo
echo '== virglrenderer merge request !1651 (GitLab API, anonymous)'
curl -s --max-time 60 'https://gitlab.freedesktop.org/api/v4/projects/virgl%2Fvirglrenderer/merge_requests/1651' |
  python3 -c 'import json, sys; m = json.load(sys.stdin); print(m["iid"], m["state"], m["updated_at"], m["title"])'
