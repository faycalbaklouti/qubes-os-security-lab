#!/bin/bash
# Builds the lane dir content in work/lane-out and copies it to the lab host. Safe to run again: it replaces the
# proof, proof-for-publish and tools folders and overwrites the top-level files. SUMMARY.md and STATUS are copied
# only when they exist in work/, so STATUS can be written last.
set -eu
L=/srv/lanes/EXP-U35-F07-FABLE
W=$L/work
O=$W/lane-out
R=/srv/qubes-lab/runs/completion-20261212/EXP-U35-F07-FABLE
P=proof-for-publish/virgl__virglrenderer__amdgpu-gem-blob-size
rm -rf "$O"
mkdir -p "$O/proof" "$O/tools" "$O/proof-for-publish"
cp "$W/PLAN.md" "$W/SHAPE-TREE.md" "$W/RESULTS-r3.md" "$W/RESULTS-r5.md" "$W/mr-title.txt" "$W/mr-body.md" \
   "$W/mr-body.visible.md" "$W/models-line.txt" "$W/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch" \
   "$W/virglrenderer-amdgpu-blob-size.bundle" "$L/NOTES.md" "$O/"
git -C "$L/tmp/virglrenderer" log -1 --format=%B amdgpu-blob-size > "$O/commit-msg.txt"
cp -r "$W/$P" "$O/proof-for-publish/"
cp -r "$W/run-copy-r5" "$O/proof/run-r5"
cp "$W/recipe-test.out" "$O/proof/recipe-test.out"
cp "$L/tmp/dupscan-r5.out" "$O/proof/dupscan-r5.out"
python3 "$W/compare_runs.py" "$W/run-copy/logs/harness-run.log" "$W/run-copy-r5/logs/harness-run.log" \
  > "$O/proof/compare-r3-r5.txt"
cp "$W/make_traces.py" "$W/assemble_mr_body.py" "$W/compare_runs.py" "$W/aws4-r5/gated-run-all.sh" \
   "$W/gated-recipe.sh" "$W/recipe-from-readme.sh" "$W/sync_lane.sh" "$O/tools/"
for f in SUMMARY.md STATUS; do [ -f "$W/$f" ] && cp "$W/$f" "$O/"; done
tar -C "$O" -cf - . | ssh -o BatchMode=yes -o ConnectTimeout=20 aws \
  "mkdir -p $R && cd $R && rm -rf proof proof-for-publish tools && tar -xf - && find . -type f | wc -l"
( cd "$O" && find . -type f -print0 | sort -z | xargs -0 sha256sum ) > "$W/lane-out.sha256"
ssh -o BatchMode=yes -o ConnectTimeout=20 aws "cd $R && sha256sum -c --quiet" < "$W/lane-out.sha256" && echo "SYNC-OK $(wc -l < "$W/lane-out.sha256") files verified on the lab host"
