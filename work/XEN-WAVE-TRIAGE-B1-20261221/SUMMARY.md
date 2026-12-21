# XEN-WAVE-TRIAGE-B1-20261221: summary

None of the first ten confirmed leads of the Xen per-file review is a security issue, under the Qubes threat model or under Xen's own rule, and all ten are `bug:low`. I agree with every verifier on the defect and its effect. An independent Gemini 4 Neon review found two errors in my first pass's reach (X44-0053-01 on Intel hosts with `apicv=0`, X44-0216-03's attacker). Both rows are corrected, and no route or tag changed. One Minor qubes-issue is planned, for the two ways a qube can flood the hypervisor log, and it waits for a lab run. Six tracker notes cover the rest. Two leads are duplicates of items we already have. Nothing was posted, mailed, queued or pushed.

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

Under Xen's own security rule (`AGENTS.md` section 5 in xen.git `staging`), none qualifies. The kernel of an HVM qube can start the libvirt config leak (X44-0216-03). But the toolstack destroys the qube after each failed reset, so a guest can't repeat the leak or exhaust dom0 memory. The log floods aren't printed in a context that stalls the host, because the WARN path never switches the serial console to its spin-when-full mode.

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

- **The one issue needs a lab lane first.** `FACTS-X44-0053-01.md` gives the gate. Trigger A must be shown from an unprivileged PVH or HVM test domain (any nested Xen). Trigger B needs an emulated xAPIC page: a throwaway qube on amd1bm with the shipped package, or nested Xen on the Intel lab host started with QEMU `-cpu host,-vmx-apicv-xapic`. The nested Xen's boot log must then not list `APIC MMIO access virtualisation`. `apicv=0` doesn't hide the feature, so the first pass's Intel gate would have given a false negative. The lab also checks that several vCPUs repeating trigger B don't stall another domain. Without trigger B, file with trigger A only; without either, file nothing. The writer should read only that fact sheet, with `PROOF_URL` for the lab's proof folder.
- **Don't argue for a log cap.** Keep the issue at `bug:low` even if the lab measures a fast `hypervisor.log` growth. A qube's own console log already grows as fast (advisory 60, RECHECK item 28), and the maintainer closed the log-cap PR qubes-vmm-xen#230 on 11 Dec.
- **The held tracker item `p1-xen-419/0002`** (advisory 45, "Held: impact unconfirmed") is the same defect as X44-0130-02. Its hold can be updated with the lab result.
- **X44-0216-03 and X44-0226-04** (another batch, needs-lab in XV-024) share their trigger, a failed suspend-channel init during a soft reset, but leak different things. The tracker note for X44-0216-03 should link it.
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
- After the review, in a second session: the VMX APIC-access code, the vLAPIC base check, the serial driver's full-buffer path and every caller of its log-everything mode on r44 and r43. Also the libxl soft-reset entry, the suspend node's permissions, `xl`'s failure path, the libvirt soft-reset handler in 10.5.0 (Qubes OS 4.3) and 12.8.0 (R4.4), the lab host's QEMU VMX properties (read only), and the model mix of the transcripts cited in the fact sheet. Xen's `AGENTS.md` was read from the GitHub mirror, because xenbits gitweb now serves an Anubis page too.
- Read-only `xl info` on perf2bm, perf3bm and amd1bm for their CPU counts. No lock was taken, nothing was changed, and no VM was started.

## Models used

| Step | Model |
|---|---|
| First pass: reading the leads and verdicts, code checks on r44, r43 and upstream, duplicate searches, kind and priority, routes, `TRIAGE.tsv`, `TRIAGE.md`, `FACTS-X44-0053-01.md`, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max) |
| Independent review of the first pass (lane XEN-WAVE-TRIAGE-B1-REV-20261221) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Second pass: code re-check of the two disputed rows, the corrected rows and fact sheet, `Review answers`, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max) |

From the transcripts, counting distinct assistant messages that carry a provider and a model:
- the first session (`attempt-1/out.jsonl`) has 164, all from `claude-opus-5-5` through the `anthropic` provider;
- the second session (`out.jsonl`) had 64 when this summary was written, all from the same model and provider;
- the review lane has 40, all from `ai-gateway/gemini/gemini-4-neon`, with no errors.

The first summary gave 75, counted before it was written; the counts above cover each whole transcript. No refusal fallback answered in either of my sessions, neither was compacted, and no subagent was started.

The leads come from earlier lanes, whose records name their models. The finders XF44-0021, 0053, 0130, 0159, 0202, 0212 and 0216 ran on Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`). XF44-0133 ran on Gemini 4 Neon with retry turns on Gemini 4 Carbon. The verifiers XV-003, XV-006, XV-014, XV-017, XV-021, XV-022 and XV-023 ran on Claude Opus 5.5.

## Lane rules

- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T08:28Z (also in `NOTES.md`). No compaction happened in the first session.
- skills loaded again at the start of the second session, before its first code read: the same three skills, 2026-12-21T09:45Z (also in `NOTES.md`).
- No repository was edited and no code was written for submission, so no repository guide applied.
- Style check:
  - In the first pass, both proposed issue titles ran through `style-check --kind issue --repo QubesOS/qubes-issues`. There was no title FAIL or WARN, only INFO lines with the length (71 and 61 characters before the tag). The FAILs in those runs came from the placeholder body used to test the titles. The second, alternative title was dropped after the review, because it named `hypervisor.log` growth that nobody measured.
  - I ran `style-check --kind issue` on this lane's own files again after the second pass. They are internal and are not posted. The numbers below are from that run.
  - FAILs (TRIAGE.md 36, FACTS-X44-0053-01.md 55, SUMMARY.md 46) are only rules for public posts: the missing disclosure sentence, lane, run and host names, model names, the missing issue-template headings, and the bold labels of the fact sheet's bullets (the format the earlier fact sheets use). These files exist to name lanes, hosts and models, so none was changed.
  - WARN W11, at least three identifiers in a sentence (52): kept, because a fact sheet and a triage note must give file, function and line for each claim on both trees; the writer turns them into prose.
  - WARN S6, long sentences or semicolons (45): mostly table cells, list items and lists of line numbers; kept, since splitting them would separate a claim from its reference.
  - WARN S11, several parentheses (36): line references in parentheses after each claim; kept for checkability.
  - WARN W12, possessive chains (7): `dom0's hypervisor.log`, `the L1 Xen's boot log` and similar; kept because they name exactly what is meant.
  - WARN lead (2): TRIAGE.md and SUMMARY.md open with the overall result rather than a user-visible symptom; right for internal summaries.
  - The writer lane must run the check on its final issue text.
- Read only, apart from this lane dir and the aws2 scratch folder. The 102 MB upstream clone in scratch was deleted at the end. No subagents, no Matrix posts, no JUDGE-QUEUE items.

## Deliverables in this directory

- `TRIAGE.tsv`: ten rows, one per lead.
- `TRIAGE.md`: the grounds and reasoning per lead, the code-comparison table, the search log, and `Review answers` (the code evidence for each point of the review).
- `FACTS-X44-0053-01.md`: the fact sheet for the one planned issue. It covers X44-0053-01 and X44-0130-02.
- `SUMMARY.md` (this file), `NOTES.md` and `STATUS`.
