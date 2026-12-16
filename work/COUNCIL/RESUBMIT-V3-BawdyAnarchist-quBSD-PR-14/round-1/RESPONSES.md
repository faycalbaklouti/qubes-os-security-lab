# Responses to round 1 (plan), RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14

Author: Claude Opus 5.5 (lane RESUBMIT-V3-BawdyAnarchist-quBSD), 16 Dec 2026. One critic: GPT 6.3 Astra (`openai_gpt-6.3-astra.md`), verdict "blocks submission", 5 blocking and 11 non-blocking points. Its CHOICE is the plan's (B for the code, T2 for the text). Every point gets one of the skill's outcomes: fixed (here: in the plan, the decision record or the facts, since no code or text existed yet), out of scope, or rejected with the reason.

`git diff --shortstat ff1a077 <head>` before this round (PR head `286891d`) and after (new commit `2887993`, tree `30ed3291`): `1 file changed, 2 insertions(+), 2 deletions(-)` both times. The code didn't change in answer to this round.

## Blocking

1. Verification in the visible description. Fixed in the plan. The opening keeps one short factual clause of what was shown: the real broker, two Xephyr displays, and the second display reading the first one's copy after a Ctrl tap and a plain `v`. The release (FreeBSD 14.5) and the counts (3 of 3 served, 3 of 3 denied) move into the bold Testing and verification fold. D2.1 item 2 asks the grounds to end with "one short factual clause of what was shown (without narrating test steps)", and D2.5 keeps the environment and results out of the visible text.

2. The security claim exceeds the demonstration. Partly fixed, partly rejected.
   - Fixed: the test clients were `xclip` processes on the host talking to the Xephyr displays `:11` and `:12`, not programs inside jails (`clip-test.sh`). The text will describe what was observed, a transfer between two Xephyr displays through the real broker. The jail boundary comes from the design: each jail's GUI runs in its own Xephyr display, and the broker's spec, line 123, promises to keep a focused jail from reading the clipboard without a paste. FACTS.md will mark that link as design, not observation.
   - Rejected: the Shift case was reproduced. `clip-main.log` has "Shift pressed+released, then Insert: PASTE_SERVED" in all 3 runs, and `clip-fix.log` has "denied" in all 3 (proof page, table row "Shift pressed and released, then plain `Insert`"). DECISION.md named only the Ctrl case in its proof table. That table now names both.

3. Regression evidence unspecified. Fixed in the plan. Both plain folds quote the Ctrl+V and Shift+Insert lines (PASTE_SERVED on `ff1a077` and with the fix) next to the two decisive lines. They all come from one command per build, `sh clip-test.sh main` and `sh clip-test.sh fix`, so they fit the existing two folds.

4. The proof permalink can't document this revision's authorship. Rejected. The brief for this rework says: "Don't put a model list on the proof page yourself: before the pre-judge the pipeline writes a 'Models used for each step' table from that field into the proof page and points the body's proof links at that commit." The page already carries such a block for #13, between `<!-- models: BawdyAnarchist/quBSD#13 -->` markers (tracker `6a2a079`). The queue item's `models` field for #14 lists patch, text, review and kind judgement, with the earlier test attribution kept, and the pipeline turns it into the same kind of block.

5. `Fixes #13` assumes an unpublished edit. Fixed: the trailer is `Related to #13`. The issue edit (RESUBMIT-V3-ISSUES-other-1-quBSD-13) is queued separately and may land after this body. Until then #13 still lists six items, and two of them, which our 12 Dec comment calls low priority, aren't this PR. `Related to` is true either way, and closing #13 stays the maintainer's call.

## Non-blocking

1. State ownership and scope: no change. The plan keeps the two assignments in `process_x_events()`.
2. Simultaneous modifiers: fixed in DECISION.md. The sentence described the fixed code as if it were today's. It now reads: "With the fix, releasing either Ctrl key clears the shared flag, so a `v` while the other Ctrl key is still held is denied." It stays a recorded limitation, outside the patch.
3. Commit and revision: fixed in DECISION.md. "The force-push costs nothing" became "No review comments would be displaced". push.md tells the judge to check `refs/pull/14/head` with `git ls-remote` and to push with `--force-with-lease` against `286891d`.
4. Testing: fixed in DECISION.md and FACTS.md. "The binaries would be the same" became "The tested source files are byte-identical". The reverted arm is recorded as not run on its own: its source is the stock file that was run, and no separate command or result exists for it.
5. Untested behaviour: fixed. Middle-click paste and lease expiry stay in the testing fold as untested. "A copy was made in the last 20 seconds" stays, but it cites the implementation (`COPY_LEASE_MS 20` at line 70, multiplied by 1000 in the lease check at line 169), not the spec, whose "10-second" lease doesn't match. The duration matters to the precondition, which is how common the case is.
6. Security lead: fixed in FACTS.md as the suggested opening: "A program in the focused Xephyr display can read text copied in another display without the user pasting it", then the opt-in condition and the key sequence. The writer has the last word on wording.
7. Cause and fix: fixed in FACTS.md, with the critic's wording as the hint: "The broker treats Ctrl as held after release, so a plain `v` counts as Ctrl+V. The same mistake affects Shift+Insert." The release now clears the matching flag.
8. Title and priority: no change. The title is the new subject plus `[sec:low]`, on the PR only. The tag is our submission rule, not a quBSD convention, and #13's queued title carries the same tag.
9. Prose calibration: fixed. The maintainer's commit messages are subject-only, and the long ones carry the whole explanation. PLAN.md now says "their commit messages (all subject-only)" instead of "longer commit messages", and the example file names each by hash. The empty body of #11 is dropped as an example, because it shows no prose preference. The third example is the maintainer's short technical answer on #2 (29 Mar 2022), next to their #9 comment on the broker. FACTS.md says the repository has no merged PR with a body.
10. Regeneration and disclosure: fixed. The body is regenerated from FACTS.md and the final diff, and the judge edits #14 in place with no new comment. The disclosure says what the records support: "no manual check was recorded", instead of "no person re-ran them".
11. Final review: planned as the critic lists. Next is a shape round (`--kind shape`) on tree `30ed3291`, then FACTS.md, the body, a cut-only prose round with title.txt, and the final `style-check` runs (shape, commit-msg, pr-body).

## Choice

B and T2, as the critic also chose, with the corrections above. The trailer is `Related to #13`. The next round of this item is the shape round on the final tree.
