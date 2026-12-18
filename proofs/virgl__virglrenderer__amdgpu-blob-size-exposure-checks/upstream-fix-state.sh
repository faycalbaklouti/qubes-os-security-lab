#!/bin/sh
# Shows where the fix for the amdgpu blob size stands upstream: whether virglrenderer main or a release
# has the check, which merge requests changed since the audit, which mention a blob size, and which
# months of 2026 the virglrenderer-devel archive lists. Needs git, curl, python3 and network access.
set -u
date -u +%FT%TZ
api=https://gitlab.freedesktop.org/api/v4/projects/virgl%2Fvirglrenderer
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git clone -q --filter=blob:none https://gitlab.freedesktop.org/virgl/virglrenderer.git "$tmp/vr"
echo "== virglrenderer main is $(git -C "$tmp/vr" rev-parse HEAD); newest tag $(git -C "$tmp/vr" tag --sort=-creatordate | head -1)"
echo '$ git grep -n "ALIGN_POT(obj->base.size, getpagesize()) != blob_size" HEAD -- src/drm'
git -C "$tmp/vr" grep -n 'ALIGN_POT(obj->base.size, getpagesize()) != blob_size' HEAD -- src/drm
echo
echo '== merge requests of any state updated since 14 December 2026 (iid, state, last update, title)'
curl -s --max-time 60 "$api/merge_requests?state=all&updated_after=2026-12-14T00:00:00Z&per_page=100" |
  python3 -c 'import json, sys; [print(m["iid"], m["state"], m["updated_at"][:16], m["title"]) for m in json.load(sys.stdin)]'
echo
echo '== merge requests of any state that match "blob size" (iid, state, created, title)'
curl -s --max-time 60 "$api/merge_requests?state=all&search=blob%20size&per_page=100" |
  python3 -c 'import json, sys; [print(m["iid"], m["state"], m["created_at"][:10], m["title"]) for m in json.load(sys.stdin)]'
echo
echo '== issues of any state updated since 14 December 2026'
curl -s --max-time 60 "$api/issues?state=all&updated_after=2026-12-14T00:00:00Z&per_page=100" |
  python3 -c 'import json, sys; d = json.load(sys.stdin); print(len(d), "issues"); [print(i["iid"], i["state"], i["title"]) for i in d]'
echo
echo '== months of 2026 in the virglrenderer-devel archive'
curl -s --max-time 60 https://lists.freedesktop.org/archives/virglrenderer-devel/ | grep -o '[A-Z][a-z]* 2026:' | sort -u
