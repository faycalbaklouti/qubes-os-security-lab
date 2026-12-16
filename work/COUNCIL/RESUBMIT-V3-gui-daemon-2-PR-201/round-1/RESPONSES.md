# Responses, council RESUBMIT-V3-gui-daemon-2-PR-201, round 1 (plan)

Author: Claude Opus 5.5 (this lane's writer). Critic: GPT 6.3 Astra, verdict blocks submission (4 blocking points).

`git diff --shortstat origin/main` before and after this round: 1 file changed, 18 insertions(+), 16 deletions(-), unchanged. The tree moved from 6ec1c6d2 to c9ecae89: two comments reworded, same line count; `.text` of the built `qubes-guid` is identical (sha256 701e9e09..., `PR-201/binary-compare.txt`).

## Blocking

| # | Point | Outcome |
|---|---|---|
| 1 | No normal-use regression check for moving the raise before `XMapWindow()` | Answered by existing evidence on the identical machine code. The published lock-screen proof (tracker `proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/`, commit 135db2a4) has an unlocked control arm: with both commits the popup is drawn in 82 of 244 frames on the unlocked desktop (stock 76 of 226), and above a qube window under it in 79 of 246 frames (`screens/5-fix-unlocked-over-window.png`, `e2e-unlocked-stacking.log`); qube windows and notifications work, and locking with a qube window open hides it and unlocking works. Those runs used 4.3.20 plus the two commits; the three changed functions are the same in 4.3.20 and `main` (w2b `build/functions-v4.3.20-vs-main.txt`). No new run. |
| 2 | Verification plan incomplete (screenshot pair, permalink, folds) | Accepted. The Testing spoiler embeds the before/after pair from that proof (`frames/1-stock-locked-floaters-hit-00030.png`, `screens/2-fix-locked-floaters.png`, raw permalinks at 135db2a4), the regression result, limits and both proof links; then plain folds with the decisive lines of the frame counts and of the stacking run. |
| 3 | Disclosure and its record | Accepted. `Related to QubesOS/qubes-issues#10465`, then the one-sentence disclosure. The item's `models` field names the IF9 lane for the earlier code and runs, marked as a self-report without a readable transcript; every line of this branch was written in this lane. |
| 4 | The new comment over-claims ("never ... not even for a moment") | Accepted, fixed in the owner: the comment now says the window "isn't shown above a screensaver while the stacking order is queried", as the critic proposed. Same line count, identical machine code. |

## Non-blocking

| # | Point | Outcome |
|---|---|---|
| 1 | Keep the default names and `--help` text | Agreed, no change. |
| 2 | Keep the traversal and the raise decision in their owners | Agreed, no change. |
| 3 | Search comment obscures the reason | Accepted: "Unmapping keeps the stacking order, so our own window can already be below such a window when it is mapped again." Same line count. |
| 4 | Commit structure; commit 2's first sentence | Kept two commits. The sentence was split earlier in this lane (style-check 0 warnings). |
| 5 | Proof reuse record; "about half" wording | Accepted: FACTS.md gives full tree IDs, base and package versions, keeps the real-locker frames apart from the stand-in stacking run, and states the 14,922 of 30,068 samples instead of "about half". |
| 6 | Opening sentence | Accepted for FACTS.md: "Popups from a qube can appear above the xfce4-screensaver lock screen on Qubes OS 4.3." |
| 7 | Overlap wording with #193 and #194 | Accepted: "These changes overlap with #193 and #194." |
| 8 | Input capture wording | Accepted: FACTS.md says "The tests showed a popup above the locker; they didn't test input." Kind stays `[bug:mid]` (the 14 Dec cross-family kind check kept it). |
