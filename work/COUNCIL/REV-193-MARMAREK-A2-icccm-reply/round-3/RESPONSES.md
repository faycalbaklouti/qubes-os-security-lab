# Responses: REV-193-MARMAREK-A2-icccm-reply round 3 (reply, cut-only with a reader test)

Author: Claude Opus 5.5 (PI_MODEL claude-opus-5-5), 2026-12-16 ~19:30 UTC. Critic: GPT 6.3 Astra. Result: clean, 5 cuts applied, reader 0 open points.

Why this round: the pre-judge held REV-193-MARMAREK-A2-reply-icccm at 19:13:36Z because its lead ("The first commit only moved ...") misnamed the commits. The live PR has three commits, and its first, 6889d7ed, is the override-redirect check. The input names the two new commits by short hash (plan REV-193-MARMAREK-A2-icccm-reply-commits round 1, clean).

## Cuts: all 5 taken; the final text is the cut text byte for byte

1. DELETE " in two commits". Taken. The next two sentences still name both commits, so the hold's point stays fixed.
2. "the `MSG_UNMAP` handling" -> "`MSG_UNMAP` handling". Taken.
3. "when the qube unmaps it after minimizing it" -> "when the qube minimizes then unmaps it". Taken. The order of events stays the same as in FACTS-reply-icccm.md (the qube unmaps a window it had minimized).
4. "5 of 5 tries" -> "5/5". Taken.
5. "The next map by the qube" -> "The qube's next map". Taken.

## Reader test

- Points 1-4 restate the lead correctly: the move into handle_unmap(), the switch to XWithdrawWindow(), and the synthetic UnmapNotify ICCCM 4.1.4 requires.
- Point 6, skimmed sentences:
  - "2931bcdb only moves `MSG_UNMAP` handling into a new `handle_unmap()`." KEPT. It is the required fact of this hold: it tells marmarek which of the PR's commits does what, so the reply can't be read as describing 6889d7ed. He asked for this move, so one short sentence confirms it was done and is free of behaviour change.
  - "All normal-use checks with the qube's own GUI agent passed." KEPT. It is the only regression result in the reply. Rounds 1-2 and the judge kept it.
  - The disclosure. KEPT. It is required.
- Points 5 and 7 (override-redirect and remap handling, other window managers, no testing fold). The reply already says remapping restores management, gives the 110 override-redirect runs and names the xfwm4-only limit. A review-thread reply has no fold; the proof link carries the details.

## Checks after the cut

- Hash to change, against the live PR (anonymous API, 19:16Z): 2931bcdb = "xside: move MSG_UNMAP handling to handle_unmap()", cd07eadd = "xside: withdraw the window on MSG_UNMAP". Both match the text.
- style-check --kind reply: recorded in the lane NOTES.md and the queue item's notes.
