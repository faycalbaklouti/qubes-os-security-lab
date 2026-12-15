# EXP-U17-ver-03-sys-gui-gpu: held

Judge: JQ-EXP-U17-ver. Record written 2026-12-13T01:58:43Z. Planned title: "sys-gui-gpu: restrict ask input policy target to sys-gui-gpu [sec:low]".

Status: held by orchestrator decision of 2026-12-13, awaiting patch revision and second-family code review. Basis: /srv/qubes-lab/runs/completion-20261212/EXP-U17-sec2/SUMMARY.md. That second review ran on google/gemini-4-neon after anthropic/claude-fable-5-2 declined, so it is incomplete. It rated this patch ready, so the revision step may leave it unchanged; what's missing is the second-family review. A revision lane plus a Fable code review will re-queue this item.

## Failed gates
- Security impact not confirmed on Claude Fable 5.2 (gate 2, second review).
- Without that confirmation, it's a code-analysis bug with no open user report (gate 1, rule 7g).

## Evidence
- /srv/qubes-lab/runs/completion-20261212/EXP-U17-sec2/SUMMARY.md: technical verdict confirmed [sec:low] and the patch is ready. It adds target=sys-gui-gpu next to default_target=sys-gui-gpu on both ask lines, a combination qrexec's docs and tests support. The review is still incomplete, though: Fable 5.2 declined, and the review ran on google/gemini-4-neon, the same model as EXP-U17-ver.
- The judge rules allow claiming security impact only for items that review confirmed on Fable 5.2. Posting it as [bug:low] instead would break rule 7g. I searched qubes-issues and found no open user report. #9980 ("The 'ask' policy for qubes.InputMouse for sys-gui-gpu doesn't work") led to the current lines; marmarek filed it and it closed as fixed on 2025-06-07.
- The patch and proof are otherwise good. Commit a0751b19 applies to main e0836d5 and cherry-picks cleanly onto release4.3 823040c. It was live-verified with the built RPM 4.3.19-2: Salt render, qubes-policy-lint, FilePolicy targets_for_ask, and a qrexec-policy-exec allow/deny regression.
- Spacing wasn't the blocker: our only PR in the repo, #101, was opened on 2026-12-11 at 20:40 UTC, more than 24 hours earlier, and it doesn't overlap.

## What would unblock it
- A non-refusing review on Claude Fable 5.2 that confirms the security impact: sys-usb input reaching a root input-proxy-receiver in dom0 through an allow:dom0 answer to the sys-gui-gpu prompt. Then re-queue as a new PR with [sec:low] using the existing commit a0751b19 (sign before pushing), and say in the body that the release4.3 cherry-pick is clean.
- Or a user report about the prompt offering dom0 as a target.
