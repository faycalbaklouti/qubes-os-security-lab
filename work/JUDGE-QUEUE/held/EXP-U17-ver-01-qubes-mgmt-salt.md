# EXP-U17-ver-01-qubes-mgmt-salt: held

Judge: JQ-EXP-U17-ver. Record written 2026-12-13T01:58:43Z. Planned title: "qubessalt: create a fresh unique DispVM per salt_call() [sec:mid]".

Status: held by orchestrator decision of 2026-12-13, awaiting patch revision and second-family code review. Basis: /srv/qubes-lab/runs/completion-20261212/EXP-U17-sec2/SUMMARY.md. That second review ran on google/gemini-4-neon after anthropic/claude-fable-5-2 declined, so it is incomplete. It found two patch defects: the retry/except handling and the cleanup window before the try:. A revision lane plus a Fable code review will re-queue this item.

## Failed gates
- Security claim not confirmed on Claude Fable 5.2 (gate 2, second review).
- The patch needs revision (gate 2, maintainer view).

## Evidence
- /srv/qubes-lab/runs/completion-20261212/EXP-U17-sec2/SUMMARY.md: Fable 5.2 declined, so the whole review ran on google/gemini-4-neon (thinking xhigh), the same model that produced EXP-U17-ver. The review calls itself incomplete for all three items. Security impact may not be claimed publicly.
- The same review's maintainer-view check of commit 9748b2fd says it needs revision, and I confirmed both points in the patch text:
  1. The retry loop catches only qubesadmin.exc.QubesValueError. On R4.3.2 that exception covers both a name collision and a misconfigured management template, so a template error is retried 10 times and then reported as "Failed to allocate unique management DispVM name". On qubes-core-admin main a duplicate raises QubesVMAlreadyExistsError (a QubesException), which the client maps to QubesException, so the loop doesn't catch real collisions on R4.4.
  2. features['internal'], features['gui'], netvm and auto_cleanup are set before the try:, so a failure there leaks an unstarted DispVM.
- It can't go out as a [bug:*] PR that claims no security impact. The patch needs revision either way. Without the security angle, what's left (concurrent qubesctl runs whose targets share a 21-character prefix) is a code-analysis finding with no open user report: #10243 and #10171 are different disp-mgmt problems, and #11358 is our own report. Rule 7g keeps that in the tracker.
- Spacing wasn't the blocker: we have no PRs in QubesOS/qubes-mgmt-salt, which has 0 open PRs.

## What would unblock it
1. Revise the patch: catch (QubesValueError, QubesException), clear the domains cache, and retry only if the name now exists (otherwise re-raise); move the four property writes inside the try:.
2. Rebuild the RPM and re-run the end-to-end set on Qubes OS 4.3.2: the paranoid-restore takeover before and after, the parallel shared-prefix regression, and a misconfigured-template run that must fail with the real error.
3. Get a non-refusing review on Claude Fable 5.2 that confirms the security impact: root in the target qube via a restored disp-mgmt-<target> AppVM after qvm-backup-restore --paranoid-mode followed by qubesctl.
4. Then re-queue as a new PR with [sec:mid]. Add the short companion issue only if the PR alone doesn't explain the problem (rule 7d).
