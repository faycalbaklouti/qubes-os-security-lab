# Responses, RESUBMIT-CODE-gui-agent-windows-15 round 1 (plan)

Written by Claude Opus 5.5 (lane RESUBMIT-CODE-gui-agent-windows), 15 Dec 2026, after the round ran at 13:17-13:32 UTC from an unsupervised copy of this lane's session (see the lane's SUMMARY.md). Critiques counted: GPT 6.3 Astra and Gemini 4 Neon. Gemini 4 Carbon timed out after 900 s and returned only an opening line, so it is "not done" and not counted.

Decision: option A, keep head 582914b63b483b152e00bcb162e5f7d548975f27 (tree 8c30669529b5ca649e7c070cfc5ed9d5d230a2e7). Both valid critiques chose A. `git diff --shortstat e32cf3a0` before and after this round: 6 files changed, 20 insertions(+), 15 deletions(-) (no change).

## BLOCKING

1. Astra and Neon: the live proof covers Windows 11 in seamless mode only; fullscreen mode, the registry value used on the next start, mouse scaling during a resize and Windows 10 are not shown.
   Outcome: partly rejected with evidence, the rest out of scope as its own tracker item.
   - Registry value: rejected. On base, `SetVideoMode()` sets `g_ScreenWidth = width; g_ScreenHeight = height;` and then writes `g_ScreenWidth`/`g_ScreenHeight` with `CfgWriteDword()` (resolution.c 180-184 at e32cf3a0). The head writes `width`/`height` directly at the same point on the same branch. The same values are written at the same moment, so the next-start value can't change. No live run can show more than the diff does here.
   - Mouse scaling: answered in FACTS.md with what the code does, without the plan's unsupported comparison. `HandleButton()`/`HandleMotion()` scale by `g_ScreenWidth`/`g_ScreenHeight`. After an agent-initiated mode change the head updates them when the capture restarts, which follows every mode change because DXGI duplication fails on it; on base they were updated in `SetVideoMode()`. After an in-guest change (the bug) base kept the old values until the next `SetVideoMode()`, and the head corrects them at the restart.
   - Fullscreen mode and Windows 10: out of scope, tracker item 1 in TRACKER-NOTES.md. The code stays exactly as approved, nothing new ships, and the PR text already lists Windows 10 as not covered. FACTS.md keeps both as stated limits. The lab hosts have only Windows 11 qubes today.

## NON-BLOCKING

Astra:
1. Mouse-scaling wording. Fixed in the facts: FACTS.md says "Pointer scaling uses the previous size until the capture restarts"; the plan's sentence is marked unsupported in PLAN.md's choice section.
2. The byte-size multiplication appears twice (capture.c `ShareFramebuffer()`, main.c `StartFrameProcessing()`). Accepted as a recorded count, no code change: page count computed in 2 places on base (both through `FRAMEBUFFER_PAGE_COUNT`) and 2 on head (both `NUM_PAGES((size_t)w * h * 4)`). omeg asked to replace the local macros with `NUM_PAGES` (r4875759309); the capture context keeps no page count, so a shared field would be new machinery nobody asked for.
3. Distinguish the capture snapshot used for the dump from the globals used for screen creation. Accepted into FACTS.md ("why this design"): the one writer sets the globals from the capture before the screen window is created, and the dump takes its size and grant count from the same capture values.
4. Lead with the symptom. Accepted for FACTS.md and the prose step.
5. "Over the 30-line mark only because of what omeg asked for". Accepted: DECISION.md gives the scope reason instead (a 6-line fix of the grants call would leave screen creation, the resize thread and the dump with different sources for the active size, which is what omeg asked to fix).

Neon:
1. Commit message. Accepted: keep the signed, approved commit; DECISION.md has one sentence for each style-check WARN (`gui-agent:` prefix is used in this repository's history; one body line is 73 characters).
2. C3.7 counts and the `SendScreenGrants()` parameters. Accepted: counts in DECISION.md; the shape round asks the critics directly whether the width/height parameters are a second place doing the same job.
3. Full list of readers of the globals. Accepted: SHAPE-CONTEXT.md and FACTS.md list `SetSeamlessMode()`, `SendWindowMap()`, `ProcessNewFrame()`, `PageToRect()`, `HandleConfigure()`, `HandleButton()`, `HandleMotion()` and `SetVideoMode()`.
4. Full URLs, tree hash, hygiene checks. Accepted: SHAPE-CONTEXT.md and DECISION.md carry the review URLs, the tree hash, line endings (LF, unchanged), no `version` edit, the author identity and the signature.
