#!/bin/bash
# Final proof run r9: build the harness-only trees from the commit the shape round passed and stage the inputs.
# usage: prepare.sh <final commit>
set -eu
FINAL=$1
L=/srv/lanes/EXP-U35-F07-FABLE
G=$L/tmp/virglrenderer
RI=$L/work/run-r9
ID=(GIT_MASTER=1 GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
    GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com)
gitI() { env "${ID[@]}" git -c commit.gpgsign=false "$@"; }

cd "$G"
for wt in r9-revert r9-v130 r9-nofree; do
  git worktree remove --force "$L/tmp/$wt" 2>/dev/null || true
  git branch -D "harness/$wt" 2>/dev/null || true
done
git worktree add -q -b harness/r9-revert "$L/tmp/r9-revert" "$FINAL"
(cd "$L/tmp/r9-revert" && gitI revert --no-edit HEAD >/dev/null)
git worktree add -q -b harness/r9-v130 "$L/tmp/r9-v130" virglrenderer-1.3.0
(cd "$L/tmp/r9-v130" && gitI cherry-pick "$FINAL" >/dev/null)
git worktree add -q -b harness/r9-nofree "$L/tmp/r9-nofree" "$FINAL"
(cd "$L/tmp/r9-nofree" &&
  grep -q '      amdgpu_renderer_free_object(dctx, &obj->base);' src/drm/amdgpu/amdgpu_renderer.c &&
  sed -i '/^      amdgpu_renderer_free_object(dctx, &obj->base);$/d' src/drm/amdgpu/amdgpu_renderer.c &&
  git add -A && gitI commit -q -m 'harness only: the blob size check without the free')

rm -rf "$RI/src" "$RI/harness"
mkdir -p "$RI/src" "$RI/harness"
cp "$L/work/run-r7/IMAGE" "$L/work/run-r7/run-all.sh" "$L/work/run-r7/run-ci.sh" "$L/work/run-r7/run-harness.sh" "$RI/"
cp "$L/work/run-r7/harness/fuzz_drm.c" "$L/work/run-r7/harness/verify_virgl.c" \
   "$L/work/run-r7/harness/fuzzer-input-blob-size.bin" "$RI/harness/"
mk() { git archive --format=tar -o "$RI/src/$1.tar" "$2"; git log -1 --format='%H %s (tree %T)' "$2" > "$RI/src/$1.commit"; }
mk main origin/main
mk patched "$FINAL"
mk reverted harness/r9-revert
mk 1.3.0 virglrenderer-1.3.0
mk 1.3.0-patched harness/r9-v130
mk draft-no-free harness/r9-nofree
git diff origin/main "$FINAL" > "$RI/src/patched.diff"
cd "$RI"
for f in src/*.commit; do echo "$f: $(cat "$f")"; done
echo "reverted tree equals main tree: $([ "$(git -C "$G" rev-parse harness/r9-revert^{tree})" = "$(git -C "$G" rev-parse origin/main^{tree})" ] && echo yes || echo NO)"
echo "no-free diff against the final commit:"; git -C "$G" diff --stat "$FINAL" harness/r9-nofree
(cd "$RI" && find IMAGE run-all.sh run-ci.sh run-harness.sh src harness -type f | sort | xargs sha256sum) > "$RI/inputs.sha256"
echo "PREPARED $(date -u +%FT%TZ)"
