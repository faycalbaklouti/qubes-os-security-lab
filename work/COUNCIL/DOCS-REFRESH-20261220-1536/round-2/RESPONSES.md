# DOCS-REFRESH-20261220-1536, round 2: responses

Author: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). Critic: GPT 6.3 Astra (cut and reader). Result of the round: clean, 0 open reader points. `git diff --shortstat`: 5 files, 23 insertions, 11 deletions, before and after this round, because no edit followed it. `docs.patch` is this round's input byte for byte.

The round-1 answers given to this round as context still said "22 insertions". That line was wrong, because the README quote shared a line with the sentence before it. It now reads 23, which is the count the round-1 and round-2 inputs both have.

## Cut

1. "Kicksecure's own fix for the sdwdate finding ([advisory 34][a2-34]) is in `master` but not yet in a release." Rejected. It makes the fix the subject, an eight-word noun phrase with a possessive on a project name (D0 S2, W2, W12), where the README's entries write the actor and the verb ("marmarek merged", "Zrubi reworked"). "Not yet in a release" doesn't say which release, while "No sdwdate release has the fix yet" does and matches advisory 34.

## Reader

- Answer 2, "The tracker still lists the fix as having received no response": this describes the pages before the change, which answer 3 says the change moves. I searched every Markdown page outside `work/` and `ops/` for the upstream-status states and counts. No other page repeats the counts, and README line 337 names the states without numbers.
- Answer 2, effects of the sdwdate and paranoid-restore findings: no change, for the reason given in round 1. Each entry links its advisory, and two README rows describe both findings already.
- Answer 5, "Does 'advisory 34' point to the sdwdate finding rather than the onion-grater finding also numbered 34?": one report, advisory 34, covers the onion-grater, sdwdate and qubes-whonix findings. So "the sdwdate finding of advisory 34" names the right one. No change.
- Answer 5, "What exactly remains unresolved in paranoid restore?": advisory 67-LOW, which the entry links, says it. Its status table and Fix section carry the rework and Zrubi's words (previous refresh). No change.
- Answer 6, the check-time sentence: kept, for the reason given in round 1.
- Answer 6, "On 20 December 2026 marmarek requested changes." in advisory 20's fix section: kept. Readers of that section learn the review state there, and the next sentence quotes the review.
- Answer 6, the quote's second occurrence: kept, for the reason given in round 1. Each page is read on its own.
- Answer 6, "marmarek requested changes on 20 December 2026." in WORKAROUNDS 25.4: kept. It is the one new fact there. It tells a user that the permanent fix is still under review, as section 20 says for #712.
- Answer 7: no change needed.
