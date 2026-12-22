The cherry-pick stopped on a conflict in my replay. I ran `git cherry-pick -x` with [the original commit](https://github.com/QubesOS/qubes-core-admin/commit/5bf99a91701c47b12c34daf10fa8546f6db46e24) from [the R4.3 parent](https://github.com/QubesOS/qubes-core-admin/commit/16d5a7333423497c0dcfd4ced50a69e958b0743b). The original changes a return in a `shutdown()` block that R4.3 doesn't have. Git left all nine docstring lines intact when it stopped. [The published backport](https://github.com/QubesOS/qubes-core-admin/commit/a1bc31ab89204764f3124dc09e092e6e95d0c1dc) drops them, but the diff doesn't show how.

I won't make a patch designed to drop validation. A clean three-way cherry-pick means Git merged the text without a conflict, not that the release branch preserves the same behavior.

I'd compare the backport diff with the original, check for any missing prerequisites, and test that R4.3 still rejects invalid input.

Written with AI assistance (git cherry-pick verification and reply by GPT 6.2 Sol; reviewed by Gemini 4 Neon).
