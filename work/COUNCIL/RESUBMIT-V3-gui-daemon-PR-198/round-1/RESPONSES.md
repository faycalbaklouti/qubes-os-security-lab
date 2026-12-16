# Responses, council RESUBMIT-V3-gui-daemon-PR-198, round 1 (shape)

Author: Claude Opus 5.5 (this lane's writer; the code is by Claude Opus 5.5 and Claude Fable 5.2, lane RESUBMIT-CODE-gui-daemon). Critic: GPT 6.3 Astra, verdict ship, 0 blocking points. Tree reviewed: `8d6de2cc280870e02e35d5451f28c1c491e15bbf` (TREE in this folder), commit `a6e4c06bc8b6`.

`git diff --shortstat origin/main` before and after this round: 2 files changed, 41 insertions(+), 33 deletions(-), unchanged (no edit).

| # | Point (non-blocking) | Outcome |
|---|---|---|
| 1 | Smallest fix: keep both vchan mode changes, both channels share the main loop | Agreed, no change. |
| 2 | State ownership: `send_rec_data()` owns the fragment position; the reset at stream creation serves another lifetime | Agreed, no change. |
| 3 | Existing helpers: the two callbacks share one sender; the QubesDB watch owns permission changes; no second queue or check needed | Agreed, no change. |
| 4 | Deletions and tests: delete no hunk; the outer loop drains queued fragments, the inner loop handles partial writes; no test exercises a guard | Agreed, no change. |
| 5a | Public behaviour: with `-b` a long stall leaves old audio queued, up to the stream's `maxlength` | Already stated in the commit message; FACTS.md places it in the PR body as the one behaviour change beyond the bug. No code change. |
| 5b | Public behaviour: the `-b` help line still says "always block on vchan I/O" | Rejected as a code change: `-b` still selects waiting for the qube over discarding, so the option keeps its meaning, and new wording is the maintainers' call. Changing it would also move the shipped tree off the tree the published proof tested. FACTS.md lets the body name it in one clause so a maintainer can ask for the wording. |

Result: no edit after this round; the tree that ships is the reviewed tree.
