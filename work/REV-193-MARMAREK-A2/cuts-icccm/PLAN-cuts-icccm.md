# PLAN: take the icccm-body round-3 cuts (REV-193-MARMAREK-A2-revision-icccm, hold of 16 Dec, round 2)

Author: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`), session 01a2801c, 16 Dec 2026 ~18:35 UTC.

## What the hold and the orchestrator ask

The pre-judge held the item because the body is not the text of the last council round: icccm-body round 3 (cut-only) proposed 8 body cuts and the lane took none. The orchestrator decided (ORCHESTRATOR-DECISIONS.md, 2026-12-16 18:25Z): take every round-3 body cut that keeps the facts, at least cut 1 (it keeps the "default xfwm4, no user action" ground and drops the run counts the testing fold already has, as marmarek asked on 15 Dec); keep the title; requeue with the same tree 04b30a80 and bundle, with `"priority": "maintainer"`.

## Options

1. Take all 8 cuts as the council's cut text gives them and restore only a required fact a cut removed. **Chosen.** It is what the council's next-step line and the orchestrator ask, and it closes the disclosure plan critic's open point (run counts in visible line 1).
2. Take only cut 1. Rejected: the orchestrator asks for every cut that keeps the facts, and each of the other 7 keeps its facts (checked below).
3. Run a new prose round on the result. Rejected: the result is the round-3 cut text plus one restored word group, so it already is the last round's text; a new cut round would produce new untaken cuts and repeat this hold.

## Each cut against the facts

| cut | fact kept? |
|---|---|
| 1 line 1: counts dropped | Yes, except the "what was shown" ground that the 14 Dec rule and style-check's security-grounds check need in a `sec` item's first lines (the raw cut text FAILs on it). Restored without first person or procedure (round 1 point 1): "This was demonstrated on Qubes OS 4.3.2's default xfwm4 desktop without user action: the qube minimized its window or timed its map and unmap messages." The counts stay only in the testing fold. |
| 2 "blocks ... only on mapped windows" | Yes, same rule and the xfwm4 framing fact. |
| 3 "bypass the window manager" | Yes. |
| 4 "rejects ... mapped or framed ... pending map request" | Yes, all three conditions and "maps these windows as managed". |
| 5 XWithdrawWindow() sentence | Yes: synthetic UnmapNotify, root window, after unmapping, ICCCM 4.1.4. |
| 6 "before withdrawal completes" | Yes: the check is still needed while the frame or map request exists. |
| 7 1.5 s remap sentence in the fold | Yes: the qube unmaps before MapRequest, remap with override-redirect 1.5 s later is managed, why. |
| 8 "Full logs, test kit and screenshots" | Yes, wording only; the pinned link at tracker 1229df25 is unchanged. |

## Changes from round 1 of this plan

- Line 1 restoration reworded as above (no "I reproduced this").
- The two pinned taskbar screenshots are embedded in the testing fold with `![alt](url)` and before/after captions (same URLs at tracker 1229df25).
- The testing paragraph gets two paragraph breaks, before "The earlier reproducer" and "Normal use"; no word changes.
- This round reviews the exact body to be queued (body-icccm.md) against the round-3 cut text (cut-body-icccm-r3.md); diff-vs-cut.txt shows every changed byte.

## Changes from round 2 of this plan

- Line 1 opens with the symptom, then the control sentence (attacker, control and boundary stay in the first two sentences).
- Both run-7 trace folds name their command; two new plain folds quote the 13 must-keep PASS lines and the build and lint log verbatim, each with its command.
- "the previous PR head" and the parallel list in the normal-use sentence.
- The body to queue is sha256 02fe616d; diff-vs-r2.txt shows the change from the round-2 body.

## Changes from round 3 of this plan

- The `main` reproducer counts are attributed to run 1 (same host and boot as run 7), with a new plain fold quoting its command and three verbatim lines; the fold paragraph names run 7.
- The fold's first sentence is split; the normal-use list ends at "tray docking"; the build fold explains the pre-rebase commit IDs.

## Title

Kept as `xside: do not change override-redirect of a managed window [sec:high]`, as the orchestrator decided. The round-3 title cut "preserve override-redirect" changes the meaning (the fix refuses a change, nothing is lost otherwise), and the title reader misread it.

## What stays the same

Tree 04b30a80, commits b3116024 and b128b31c on e8336df4, the bundle, the patch, both commit messages, the proof README r4 and its pinned link, the disclosure sentence (unchanged by the cutter), the reply item. Only body-icccm.md changes: its sha256, `planned_sha256`, `council_last_round` note, `"priority": "maintainer"` and the notes in the item are updated in place.

## Checks

style-check `--kind pr-body` on the new body (sha256 4e6a6cf3, after rounds 1-3 of this plan): 0 FAIL, 6 WARN, all S6 on the disclosure sentence that the 16 Dec rule requires in one sentence (the line 1 S6 WARN of rounds 1-3 is gone with cut 1). RESPONSES.md in this plan round's folder answers every point, and a dated addendum to icccm-body round-3 RESPONSES.md records that the cuts were taken.
