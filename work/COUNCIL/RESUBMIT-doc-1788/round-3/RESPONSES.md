# Responses to council round 3 (shape), QubesOS/qubes-doc#1788

Author: Claude Fable 5.2, 14 Dec 2026. Result of the round: clean, three verdicts "ship" on tree `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83` (commit `8fd757e103c1065026e206fa4858e3090180e784`, file `TREE` in this folder). The two critics outside the author's model family, GPT 6.3 Astra and Gemini 4 Neon, both say ship; Claude Opus 5.5, same family as the author, says ship too and is not the review the rule counts.

`git diff --shortstat` against main `43dfee9c`: 6 insertions, 2 deletions before and after the round. Nothing was edited after the round: the patch file given to the critics (`inputs/0001-Emergency-restore-v4-extract-only-verified-parts.patch`) is the commit that is in the bundle.

| Critic | Point | Outcome |
|---|---|---|
| GPT 6.3 Astra | Five answers, nothing to delete. Behaviour beyond the fix: space for one decrypted part; `\|\| break` now also covers a failed `cat`; a later failure leaves a shortened image of verified data; a failed last part without file data can still let `tar` return zero. "Keep the claim limited to which bytes reach extraction." | No change to the commit. The limits are facts 14, 15 and 25 of `FACTS.md`, and the sentence about the claim is in its notes for the prose step. |
| Gemini 4 Neon | Five answers, no blocking and no non-blocking point. Notes that `$f_enc` stays unquoted, in line with the review of qubes-doc#1052 and with `name-with-space-test.out`. | No change. |
| Claude Opus 5.5 | Optional: "Step 8 now stores one of them at a time" could read "Each step now stores one decrypted part at a time", because step 6 stores its part the same way. "Leave it as is ... it's not wrong." | Left as is. The sentence answers `ef940956`, which is about the data parts of step 8. An edit after this round would need a new round, for a wording the critic calls optional. |
| Claude Opus 5.5 | An interrupt during step 8 leaves the decrypted part in `/tmp`. "Change nothing"; the PR text may mention it in one clause. | No change. Passed to the prose step as fact 26 of `FACTS.md`. |
| Claude Opus 5.5 | The only removal-only option is one temporary file shared by steps 6 to 8 (two lines fewer), and it isn't worth it. | Agreed, not done: step 8 would fail for a reader who starts there, and "repeat steps 7, 8, and 9" would find the file gone. |

Mechanical check on the same tree: `style-check --kind shape --base origin/main` prints tree `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83`, 0 failures, 0 warnings (`PR-1788/style-shape.txt`).
