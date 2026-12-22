The cherry-pick stopped on a conflict and left the docstring intact. I ran `git cherry-pick -x` with [the original commit](https://github.com/QubesOS/qubes-core-admin/commit/5bf99a91701c47b12c34daf10fa8546f6db46e24) from [the R4.3 parent](https://github.com/QubesOS/qubes-core-admin/commit/16d5a7333423497c0dcfd4ced50a69e958b0743b). The original changes a return in a `shutdown()` block that R4.3 doesn't have.

`git range-diff` shows the nine docstring lines disappearing in [the published backport](https://github.com/QubesOS/qubes-core-admin/commit/a1bc31ab89204764f3124dc09e092e6e95d0c1dc), not in the original. I can't tell from the commit how those lines were lost.

I won't make a patch designed to drop validation. For a backport that touches validation, I'd review both diffs, check that prerequisite changes are on R4.3, and run a rejection test there even if Git reports no conflict.

Written with AI assistance (git cherry-pick verification and reply by GPT 6.2 Sol; reviewed by Gemini 4 Neon).
