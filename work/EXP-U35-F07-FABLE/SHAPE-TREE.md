# Tree for the shape review (round 10)

The exact tree that would ship: `16a0432ce6a57363b9a2a393eabfedb1cbe25702`, commit
ff1e0496d8c4d99d081c75479b01227925a0dec2 on virglrenderer main 00f0626ffb5f93f7b5afbb082f2cae5ac98f6c18 (the upstream
head, checked with `git ls-remote` at 13:44 UTC on 15 Dec 2026).

Why a new round: shape round 6 passed this tree under an earlier commit (19ec8c37) whose message has since changed. After
plan rounds 7 and 8 the two Gemini `Assisted-by:` trailers were removed. After patch round 9, one sentence about
`map_fixed` was made conditional (round-9 RESPONSES.md, Astra 2 and Neon 1). The code is the same 11 lines:
`git patch-id --stable` gives 0798699552283bbad62583635a618a772dd6307a for 19ec8c37, 2c538391 and ff1e0496, and
`git diff 2c538391 ff1e0496` is empty.

`git diff --numstat 00f0626f ff1e0496`: 11 0 src/drm/amdgpu/amdgpu_renderer.c. The full file after the change is
amdgpu_renderer.c-with-patch.c. drm_context.c has the common lookup that removes the object from the blob table,
msm_renderer.c the sibling check, and virgl_context.h the get_blob contract. All four come from this tree. A read-only
checkout of this tree, for searching the rest of the repository, is at /srv/lanes/EXP-U35-F07-FABLE/tmp/ro-ff1e0496.

Who wrote the code: anthropic/claude-opus-5-5 on 14 Dec, derived again unchanged by anthropic/claude-fable-5-2 on
15 Dec. The message is Claude Fable 5.2's, edited by Claude Opus 5.5 (the trailers, and the one sentence above). So only
reviewers from another family count for this round.

`style_check.py --kind shape --git <checkout> --base origin/main`: tree 16a0432c, 11 changed non-test code lines,
0 failures, 0 warnings. `style_check.py --kind commit-msg --repo virgl/virglrenderer`: 0 failures, 0 warnings.

Proof: RESULTS-r7.md has the harness and CI-image results on this tree, under commit a7ae41da. The final run repeats
them on commit ff1e0496 after this round, so the published logs name the submitted commit.
