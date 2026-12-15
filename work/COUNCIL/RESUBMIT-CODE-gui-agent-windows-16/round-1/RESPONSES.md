# Responses, RESUBMIT-CODE-gui-agent-windows-16 round 1 (plan)

Written by Claude Opus 5.5 (lane RESUBMIT-CODE-gui-agent-windows), 15 Dec 2026, after the round ran at 13:17-13:27 UTC from an unsupervised copy of this lane's session (see the lane's SUMMARY.md). Critiques counted: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon.

Decision: option A, keep head dc8ae589b996051196587172613a72ddc943ce24 (tree 28c40f8126bcf6c951ca34147380ec7ff86e199d). All three critiques chose A. `git diff --shortstat e32cf3a0` before and after this round: 1 file changed, 6 insertions(+) (no change).

## BLOCKING

1. Astra, Neon and Carbon: no live run of the patched agent in a Windows qube.
   Outcome: out of scope for this keep item, recorded as its own tracker item (TRACKER-NOTES.md item 2) with what a valid run needs. Reasons it isn't done here:
   - The code stays exactly as approved and nothing new ships, so the run changes no decision. It changes only what the PR text may claim, and FACTS.md keeps "the patched agent was not run in a live Windows qube" as a stated limit until the run exists.
   - The only patched binary (12 Dec EWDK build, `Build succeeded. 0 Warning(s) 0 Error(s)`, gui-agent.exe sha256 d71a1d08...) has no record of its source commit. The first version of the patch (check inside `SynthesizeKeycode()`) logs the same text, so a valid run needs either a build from dc8ae589 or a test that shows the head's own behaviour (no CapsLock toggle for an invalid keycode).
   - The one bare-metal host with a Windows 11 snapshot had its main lock held by another lane's package swaps, each of which restarts qubesd. A qube clone during a qubesd restart once left thin volumes suspended on the other host, so the clone has to wait for that lock.
   - An attempt at 13:25-13:33 UTC (the unsupervised copy) never reached the qube: the test GUI daemon wasn't executable for the desktop user, so its runs show nothing either way. Its qube and files were removed.
2. Neon: the must-keep-working list is incomplete (seamless and fullscreen, Windows 10 and 11, CapsLock sync, Ctrl+Shift+Del, the last valid keycode).
   Outcome: same tracker item. For every keycode below 256 the check is false and `HandleKeypress()` runs exactly as on base, so the paths named are unchanged by the diff. Correction (written after round 2 started, so the round-2 critics saw the earlier wording): the published 10 Dec Wine driver run (tracker Trace 49, 11:43 UTC) tested the first version of the patch, with the check inside `SynthesizeKeycode()` (its log line reads `SynthesizeKeycode: ignoring invalid keycode 0x41414141`). No record shows a run of the head, which moved the check into `HandleKeypress()` at 16:13. FACTS.md says so, and the PR text must not claim a run of the head.
3. Carbon: no plan for rewriting the PR text (missing `Models used:` line, a heading, the code-first lead, no folded traces).
   Outcome: accepted, handed to the prose step. The queue item is `pr-keep` with FACTS.md; the prose step writes the body again from it (D2.9), and the judge runs style-check on that body. This lane doesn't write the body.

## NON-BLOCKING

Astra:
1. Keep the single check right after `VchanReceiveBuffer()`. Agreed, unchanged.
2. One table bounds two. Accepted as recorded rationale: `g_KeycodeToScancode[256]` and `g_KeycodeName[256]` are declared with the same size in xorg-keymap.h; one `ARRAYSIZE()` bound covers both.
3. Warn and return `ERROR_SUCCESS`. Agreed: it matches `HandleConfigure()` ("Ignoring invalid resolution") and `HandleServerData()` ("got unknown msg type %d, ignoring").
4. Keep the approved commit, no new helper or version bump. Agreed.
5. "untrusted message" contradicts the trust model. Fixed in the facts: FACTS.md says "a malformed keypress message from the GUI daemon"; PLAN.md's choice section records the correction.
6. Lead with the crash. Accepted for FACTS.md and the prose step.
7. Say that a test build of the GUI daemon sent the keycode. Accepted for FACTS.md; no host or lane names in public text.
8. Don't conflate an in-bounds index with a mapped key. Accepted: FACTS.md says "every keycode below 256 is processed as before".

Neon:
1. Trust wording. Same as Astra 5.
2. Keep the commit, CI status, commit-msg WARN. Accepted: DECISION.md keeps the commit, names the red build job (a Windows builder vchan timeout before this component, already explained on the PR) and gives the WARN sentence.
3. Commit-message wording (tense, five identifiers in one sentence). Accepted as a known style limit; the commit stays because it is approved and signed and the tree wouldn't change. The prose step doesn't copy those sentences.
4. Siblings, URLs, C3.7 count, the second table. Accepted: `HandleKeymapNotify()` indexes `g_X11ToVk[256]` only with its constant `modifierKeys` list (largest value 135), so it needs no check; the count is 0 places on base, 1 on head; review URLs are in SHAPE-CONTEXT.md.
5. Internal identifiers in the plan. Accepted: FACTS.md and anything public name test qubes by role and leave out host and lane names.

Carbon:
1. Keep the commit or force-push to rerun CI. Accepted: keep; a retry is the maintainers' button, and the red job was a builder timeout before this component was built.
2. One `ARRAYSIZE()` bound. Same as Astra 2.
3. Lead sentence and two-identifier limit. Accepted for FACTS.md.
4. Trust wording. Same as Astra 5.
5. Passive "crashes the agent instead of being ignored" and the long verification sentences. Accepted for FACTS.md.
