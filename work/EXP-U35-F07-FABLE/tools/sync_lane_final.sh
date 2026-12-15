#!/bin/bash
# Final lane dir on the lab host: older files move to superseded/, new ones are verified by sha256.
# The local council records are copied over COUNCIL/ because council.py copies a round before its
# RESPONSES.md exists. SUMMARY.md and STATUS are copied only when present, so STATUS can come last.
set -eu
L=/srv/lanes/EXP-U35-F07-FABLE
W=$L/work
O=$W/lane-out
R=/srv/qubes-lab/runs/completion-20261212/EXP-U35-F07-FABLE
C=/srv/qubes-lab/runs/completion-20261212/COUNCIL
P=virgl__virglrenderer__amdgpu-gem-blob-size
SSH="ssh -o BatchMode=yes -o ConnectTimeout=20 aws"

rm -rf "$O"
mkdir -p "$O/proof" "$O/tools" "$O/proof-for-publish"
cp "$W/PLAN.md" "$W/RESULTS-r9.md" "$W/final-checks.txt" "$W/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch" \
   "$W/virglrenderer-amdgpu-blob-size.bundle" "$L/NOTES.md" "$O/"
cp "$W/shape-r10/SHAPE-TREE.md" "$O/SHAPE-TREE.md"
cp "$W/mr-r12/mr-title.txt" "$W/mr-r12/mr-body.md" "$W/mr-r12/mr-body.visible.md" "$W/mr-r12/testing.md" \
   "$W/mr-r12/models-line.txt" "$O/"
git -C "$L/tmp/virglrenderer" log -1 --format=%B amdgpu-blob-size > "$O/commit-msg.txt"
cp -r "$W/pf-r9/$P" "$O/proof-for-publish/"
cp -r "$W/run-copy-r9" "$O/proof/run-r9"
mkdir -p "$O/proof/recipe-r9"
cp "$W/recipe-r9/recipe.out" "$W/recipe-r9/recipe.sh" "$W/recipe-r9/run-recipe-aws2.sh" "$W/recipe-r9/folder.sha256" \
   "$O/proof/recipe-r9/"
cp "$L/tmp/dupscan-r12.out" "$O/proof/dupscan-final.out"
python3 "$W/compare_runs.py" "$W/run-copy-r7/logs/harness-run.log" "$W/run-copy-r9/logs/harness-run.log" \
  > "$O/proof/compare-r7-r9.txt"
mkdir -p "$O/tools/run-r9"
cp "$W/run-r9/run.sh" "$W/run-r9/prepare.sh" "$W/run-r9/run-all.sh" "$W/run-r9/run-harness.sh" "$W/run-r9/run-ci.sh" \
   "$O/tools/run-r9/"
cp "$W/make_traces.py" "$W/assemble_mr_body.py" "$W/compare_runs.py" "$W/sync_lane_final.sh" "$W/final-checks.sh" "$O/tools/"
for f in SUMMARY.md STATUS; do [ -f "$W/$f" ] && cp "$W/$f" "$O/"; done

$SSH "cd $R && if [ ! -d superseded ]; then mkdir superseded && for f in *; do [ \"\$f\" = superseded ] || mv \"\$f\" superseded/; done; fi; rm -rf proof proof-for-publish tools; ls superseded | wc -l"
tar -C "$O" -cf - . | $SSH "cd $R && tar -xf - && find . -path ./superseded -prune -o -type f -print | wc -l"
( cd "$O" && find . -type f -print0 | sort -z | xargs -0 sha256sum ) > "$W/lane-out.sha256"
$SSH "cd $R && sha256sum -c --quiet" < "$W/lane-out.sha256" && echo "SYNC-OK $(wc -l < "$W/lane-out.sha256") files verified on the lab host"

tar -C /srv/lanes/council -cf - EXP-U35-F07 EXP-U35-F07-MR | $SSH "mkdir -p $C && cd $C && tar -xf - && for d in EXP-U35-F07/round-* EXP-U35-F07-MR/round-*; do [ -f \$d/SUMMARY.md ] && [ -f \$d/RESPONSES.md ] || echo MISSING \$d; done; echo COUNCIL-COPIED"
