# Tree for the shape review (round 5)

The exact tree that would ship: `798e8e38ebae66c3985c215412445c2cccc4ee20` (commit
3e917e432994e574d2e19345cb61130eae45f021 on virglrenderer main 8b5ac358b3cb84253f0b853c5dcf22c1633a5af2, the upstream
head at 17:31Z on 14 Dec 2026, checked with `git ls-remote`).

Why a new round: upstream main moved from 9dd17211 to 8b5ac358 after round 4. The six new commits are vkr/Vulkan work
for Android hardware buffers; none touches src/drm, src/virglrenderer.c or src/virgl_resource.*, and meson.build only
gains a venus-only define for Android hosts. The round-4 commit 7342aab was cherry-picked onto the new main without
conflicts. Its hunk and message are byte-identical: `git patch-id --stable` gives 0798699552283bbad62583635a618a772dd6307a
for both, `git log -1 --format=%B` is the same, and `git diff 7342aab 3e917e43` equals `git diff 9dd17211 8b5ac358`.
Only the tree hash changed, so the shape review is repeated on this tree.

`git diff --numstat 8b5ac358 3e917e43`: 11 0 src/drm/amdgpu/amdgpu_renderer.c. The full file after the change is in
ctx-amdgpu_renderer.c-after.c and the common helpers in ctx-drm_context.c, both taken from this tree (byte-identical to
the round-4 copies). Author of the code: anthropic/claude-opus-5-5, so only reviewers from another family count for this
round.

`style_check.py --kind shape --git <checkout> --base 8b5ac358`: tree 798e8e38, 11 changed non-test code lines,
0 failures, 0 warnings. `style_check.py --kind commit-msg --repo virgl/virglrenderer`: 0 failures, 0 warnings.

Proof: RESULTS-r3.md has the results on the round-4 tree (ba2d71ca on 9dd17211). The same harness and CI jobs run again on
this tree (main 8b5ac358, main + this commit, the commit reverted) in the project's CI image, and those results are
recorded for this tree before anything is queued.
