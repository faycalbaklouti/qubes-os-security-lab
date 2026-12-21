# XEN-WAVE-TRIAGE-B1-20261221: summary

None of the first ten confirmed leads of the Xen per-file review is a security issue, under the Qubes threat model or under Xen's own rule, and all ten are `bug:low`. I agree with every verifier on the defect, its reach and its effect. One Minor qubes-issue is planned, for the two ways a qube can flood the hypervisor log, and it waits for a lab run. Six tracker notes cover the rest. Two leads are duplicates of items we already have. Nothing was posted, mailed, queued or pushed.

## Counts

Per route, counting items after merges (a lead with two routes counts in both):

| Route | Items | Leads |
|---|---:|---|
| xen-security | 0 | |
| qubes-issue | 1 | X44-0053-01 + X44-0130-02 (one issue, two triggers; file after the lab) |
| qubes-patch | 0 | none of the defects is in a Qubes patch |
| tracker-note | 6 | X44-0021-02 + V-003-01; X44-0053-01; X44-0216-03; X44-0202-01; X44-0212-05; X44-0133-01 + X44-0159-02 |
| hold | 0 | |
| duplicate | 2 | X44-0159-01 (of V-001B-01); X44-0130-02 (of tracker patch `p1-xen-419/0002`, advisory 45) |

Per kind:priority under the Qubes threat model: `bug:low` for all ten leads. No `sec`, no `mid` or `high`. None is a host crash or hang. The worst effects are log floods, a C1 limit on idle CPUs, and host firmware ranges visible to any qube.

Under Xen's own security rule (`AGENTS.md` section 5 in xen.git `staging`), none qualifies. The libvirt config leak (X44-0216-03) needs a stub domain's privileges, which that rule makes an ordinary bug. The log floods aren't printed in a context that stalls the host.

## Per lead

| Lead | Verdict | Duplicate | Kind | Xen policy | Lab | Route |
|---|---|---|---|---|---|---|
| X44-0021-02 | agree | none | bug:low | no | not needed | tracker-note (with V-003-01) |
| X44-0053-01 | agree | none | bug:low | no | needed | tracker-note + qubes-issue |
| X44-0216-03 | agree | none | bug:low | no | not needed | tracker-note |
| X44-0202-01 | agree | none | bug:low | no | not needed | tracker-note |
| X44-0159-01 | agree | V-001B-01 | bug:low | no | not needed | duplicate |
| X44-0159-02 | agree | none (merged with X44-0133-01) | bug:low | no | not needed | tracker-note (with X44-0133-01) |
| X44-0212-05 | agree | none | bug:low | no | not needed | tracker-note |
| X44-0133-01 | agree | none | bug:low | no | not needed | tracker-note (with X44-0159-02) |
| X44-0130-02 | agree | tracker `p1-xen-419/0002` | bug:low | no | needed | duplicate + qubes-issue (merged) |
| V-003-01 | agree | none (merged with X44-0021-02) | bug:low | no | not needed | tracker-note (with X44-0021-02) |

## Notes for the orchestrator

- **The one issue needs a lab lane first.** `FACTS-X44-0053-01.md` gives the gate. Trigger A must be shown from an unprivileged PVH or HVM test domain (any nested Xen). Trigger B needs an emulated xAPIC: a throwaway qube on amd1bm with the shipped package, or nested Xen on the Intel lab host booted with `apicv=0`. Without trigger B, file with trigger A only; without either, file nothing. The writer should read only that fact sheet, with `PROOF_URL` for the lab's proof folder.
- **Don't argue for a log cap.** Keep the issue at `bug:low` even if the lab measures a fast `hypervisor.log` growth. A qube's own console log already grows as fast (advisory 60, RECHECK item 28), and the maintainer closed the log-cap PR qubes-vmm-xen#230 on 11 Dec.
- **The held tracker item `p1-xen-419/0002`** (advisory 45, "Held: impact unconfirmed") is the same defect as X44-0130-02. Its hold can be updated with the lab result.
- **X44-0159-01** belongs with V-001B-01, X44-0005-05 and X44-0018-01, one root cause in another batch; I'd make that one tracker note.
- **Re-judge X44-0133-01 and X44-0159-02** if the lab for X44-0157-02 (the AMD walk behind the same call) shows a long non-preemptible stall. One privilege check on the sub-op would fix both.
- **The urgent-count drift** (X44-0021-02, V-003-01) can't be shown on our hosts. Nested VMs expose no deep C-states, and perf2bm, perf3bm and amd1bm have 6, 6 and 8 CPUs, so one credit2 runqueue each. That is why it stays a tracker note under the user's "verified" bar for issues.
- **Six tracker notes:** their content (what breaks, who reaches it, how to see it, the fix in words) is in `TRIAGE.md`, one section per item.
- **Searches:** the full-text xen-devel search on lore.kernel.org wasn't possible. It now answers with an Anubis proof-of-work page (HTTP 403), and aws2 has no Chrome for a headless browser. I searched patch subjects on Patchwork instead (22 queries). The other searches are listed in `TRIAGE.md`.

## How it was checked

- The cited code in the r44 and r43 trees on aws2, with the callers and callees the verdicts depend on.
- Every function a lead depends on, compared with r44 on upstream `RELEASE-4.22.0`, `stable-4.22` `59e7e39179`, `staging` `4d908c5ec8`, r43, `RELEASE-4.19.6` and `stable-4.19` `f671f965a5`. The source was my own blobless clone from xenbits. Every difference I found was read, and none touches a lead.
- The Qubes patch lists of both trees, the qubes-vmm-xen `xen.logrotate` and patch 1004 on both branches, and the Qubes installer's Xen command line.
- Duplicates in `xsa-history.tsv`, the tracker at `5d6126390bf4`, `ACTIONS.md`, `submissions.md`, `RECHECK.md` and its review, the JUDGE-QUEUE dirs, Patchwork, and 15 searches of QubesOS/qubes-issues (all answered, no rate limit hit).
- Read-only `xl info` on perf2bm, perf3bm and amd1bm for their CPU counts. No lock was taken, nothing was changed, and no VM was started.

## Models used

| Step | Model |
|---|---|
| Reading the leads and verdicts, code checks on r44, r43 and upstream, duplicate searches, kind and priority, routes, `TRIAGE.tsv`, `TRIAGE.md`, `FACTS-X44-0053-01.md`, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max) |

From this session's transcript: all 75 assistant messages counted before this summary came from `claude-opus-5-5` through the `anthropic` provider. No refusal fallback answered, there was no context compaction, and no subagent was started.

The leads come from earlier lanes, whose records name their models. The finders XF44-0021, 0053, 0130, 0159, 0202, 0212 and 0216 ran on Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`). XF44-0133 ran on Gemini 4 Neon with retry turns on Gemini 4 Carbon. The verifiers XV-003, XV-006, XV-014, XV-017, XV-021, XV-022 and XV-023 ran on Claude Opus 5.5.

## Lane rules

- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T08:28Z (also in `NOTES.md`). No compaction happened, so they weren't loaded again.
- No repository was edited and no code was written for submission, so no repository guide applied.
- Style check:
  - Both proposed issue titles ran through `style-check --kind issue --repo QubesOS/qubes-issues`. There was no title FAIL or WARN, only INFO lines with the length (71 and 61 characters before the tag). The FAILs in those runs came from the placeholder body used to test the titles.
  - I also ran `style-check --kind issue` on this lane's own files. They are internal and are not posted.
  - FAILs (TRIAGE.md 16, FACTS-X44-0053-01.md 34, SUMMARY.md 32) are only rules for public posts: the missing disclosure sentence, lane, run and host names, model names, and the bold labels of the fact sheet's bullets (the format the earlier fact sheets use). These files exist to name lanes, hosts and models, so none was changed.
  - WARN W11, at least three identifiers in a sentence (42): kept, because a fact sheet and a triage note must give file, function and line for each claim; the writer turns them into prose.
  - WARN S6, long sentences or semicolons (37): mostly table cells and lists of line numbers; kept, since splitting them would separate a claim from its reference.
  - WARN S11, several parentheses (29): line references in parentheses after each claim; kept for checkability.
  - WARN W12, possessive chains (4): `dom0's hypervisor.log` and similar; kept because they name exactly what is meant.
  - WARN lead (2): TRIAGE.md and SUMMARY.md open with the overall result rather than a user-visible symptom; right for internal summaries.
  - The writer lane must run the check on its final issue text.
- Read only, apart from this lane dir and the aws2 scratch folder. The 102 MB upstream clone in scratch was deleted at the end. No subagents, no Matrix posts, no JUDGE-QUEUE items.

## Deliverables in this directory

- `TRIAGE.tsv`: ten rows, one per lead.
- `TRIAGE.md`: the grounds and reasoning per lead, the code-comparison table and the search log.
- `FACTS-X44-0053-01.md`: the fact sheet for the one planned issue. It covers X44-0053-01 and X44-0130-02.
- `SUMMARY.md` (this file), `NOTES.md` and `STATUS`.
