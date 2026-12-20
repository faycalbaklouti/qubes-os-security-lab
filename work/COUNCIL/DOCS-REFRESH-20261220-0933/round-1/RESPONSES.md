# Round 1: answers (author Claude Opus 5.5)

Result: clean, 0 open reader points. Critic: GPT 6.3 Astra (cut and reader). `git diff --shortstat` before the round: 5 files changed, 24 insertions(+), 13 deletions(-); after the answers: see round 2's input.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | Advisory 34 status row, split into "Kicksecure independently fixed sdwdate ... No release has the fix yet." | Taken in part. The sentence is split in two. Kept "the sdwdate finding" and "on its own": Kicksecure fixed one finding, not sdwdate as a whole |
| 2 | Advisory 34 Upstream section, "No sdwdate release has the fix, including the latest tag" | Rejected. The new wording drops "yet" and reads awkwardly. The old one says plainly that the newest tag lacks the fix, which is what a reader can check |
| 3 | Advisory 67 "Shown", "Both tested commit b4f3f4ce." | Rejected. A table row is read on its own. "commit b4f3f4ce" alone doesn't say which code was tested, and the base trees without the pull request were tested too |
| 4 | Advisory 67 "Not shown", "The 20 December rework." | Rejected for the same reason: "rework" of what, read in the row alone |
| 5 | Advisory 67 "Fix" row, "The author, Zrubi," | Rejected. In that cell the sentence before is about our comment, and "the author" read as its author once in my own draft. "Zrubi, who wrote the pull request," names the role, which matters: the author is not a maintainer |
| 6 | Advisory 67 Fix section, "On 20 December Zrubi [reworked the pull request] to avoid core changes ..." | Rejected. The section is read on its own, and the role (author, not maintainer) explains why the next sentence waits for the maintainers |
| 7 | "On this point the author wrote:" to "Zrubi wrote:" | Taken in part: "On this point Zrubi wrote:". "On this point" ties "Not addressed in this update" to the paranoid-restore question, because the quoted comment has four points |
| 8 | "Zrubi will add a rule if the maintainers choose one." | Taken. It matches the comment ("If the maintainers tell me what they want here, I will add it.") |
| 9 | Rewrite of the upstream-status page's first sentence | Rejected. Older text this refresh didn't change |
| 10 | Upstream-status row, "the author, Zrubi," | Rejected. Same wording as advisory 67's Fix row on purpose, and only two words longer |
| 11 | DELETE "No fix yet." | Taken. The new sentence ("Not addressed in this update") carries the current state, so the row's old closing sentence now repeats it |
| 12 | Frontiers row, drop "for the same bug" | Taken. The row is the sdwdate patch's row |
| 13 | Defects record, "Five affect new code ..." | Rejected. Older text this refresh didn't change |
| 14 | Defects record, "It used container tests ..." | Rejected. Older text this refresh didn't change |
| 15 | Defects record, "the author force-pushed commit 2a475361. None of these tests ran on the rework." | Taken. One proposition per sentence |
| 16 | Defects record, "The author moved the assignment to `domain-create-on-disk` on 20 December 2026, as announced." | Taken in part: "to the `domain-create-on-disk` event", so the identifier stays named as an event |

## Reader points

- Answer 5, "Why does the patch index still introduce its table as the state on 18 December when it includes a 20 December fix?" Taken. I checked every row of the table on 20 December: all open items are open in the snapshot of 09:44:44 UTC with the same labels and no new answers, and #11360 is closed with its R4.3 stable labels (GitHub API, about 10:05 UTC). So the table's lead-in now says "State on 20 December 2026", and the opening says "That day several other issues and pull requests were still open".
- Answer 5, "The upstream status entry should make clear that the extension is unmerged and the rework untested." Taken in part. The row's first sentence now says the feature is one "that an open pull request adds", like the qubes-dev row of the same section names unreleased code. The untested rework stays on advisory 67 ("Not shown" and the Fix section), because the upstream-status page records upstream's state, not our test coverage.
- Answer 6, skimmed sentences. The two check-time sentences hold the page's verification times, so they stay. "The fixed findings follow at the end." is older navigation text and stays. "No fix yet." is deleted (cut 11).
- Answer 2, "The effect on users isn't stated in the visible text" (sdwdate). The reader saw only the diff. The advisory's section "sdwdate reads whole responses and follows redirects" and its patch notes state the effect (797 MiB of memory for a 255 KB answer). No change.
- Answer 7: no Testing and verification section, as expected for tracker pages. No change.
