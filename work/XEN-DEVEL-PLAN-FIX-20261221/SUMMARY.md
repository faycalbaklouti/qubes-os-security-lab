# XEN-DEVEL-PLAN-FIX-20261221: summary

I revised the Xen reporting plan so that every Xen Project mail is a patchless bug report, and checked each point of the Gemini 4 Neon review against xen.git. The plan now has 22 xen-devel reports (19 new threads and 3 follow-ups in our own threads), 8 reports for security@xenproject.org, and 5 findings that are already on xen-devel and need no new mail. Nothing was posted, mailed, pushed or queued.

All review points were applied. Three needed a correction from the code: item 1 keeps the Fixes commit of our own RFC (85a787c97be0), not the code move 108788e81706; item 4 keeps fbe487b996b5; and row 52 also affects stable-4.17, through a backport. CHANGES.md has the evidence for every row.

## Counts per route (PLAN.tsv, 85 rows)

| Route | Rows | Mails |
|---|---:|---:|
| xen-devel, new patchless report | 23 | 19 (N1 to N19) |
| xen-devel, follow-up in our own thread | 3 | 3 (T1 msg00883, T2 msg00877, T3 msg00879) |
| xen-devel, already reported, no new mail | 5 | 0 (rows 3, 6, 7, 16, 44) |
| security@, not mailed yet | 11 | 8 (S1 to S8; S1 in progress) |
| security@, already with the team | 8 | 0 |
| tracker note only | 29 | 0 |
| already fixed | 5 | 0 |
| not upstream | 1 | 0 |

The security@ count includes row 31, which merges into S8 for stable-4.17 to 4.21. Row 66 (item 35) is a held tracker note.

## What changed against the original plan

- No patches anywhere: SERIES.md is replaced by REPORTS.md, the Signed-off-by decision is gone, and so is the S2 3/3 test commit.
- Stub-domain findings are public xen-devel reports (rows 44 to 50, 52, 53, 55), and recheck items 1, 2 and 4 are added (T2, N11, T3). Rows 51 and 54 are plain tracker notes.
- Existing RFC threads are continued, not reopened. Five of them need no mail at all, because the first mail already had the description, reproducer and proof (vHPET msg00936, VT-d msg00926, libxenvchan msg00784, PoD msg00937). The VT-d RMRR fix 2/2 stays unsent, as msg01030 and msg01164 promised.
- security@ drops rows 66, 67, 69 and 70 (no harm path, unused pointer, dead function, every access checked) and adds row 31's dom0 decoder path to S8. Rows 60 to 62 have claim-bar gates, and row 63 is written as source-verified.
- Fixes commits were corrected for rows 7, 8, 12, 13, 45, 46, 47, 48, 50, 52, 55, 63, 64 and 65, and releases were corrected for rows 1, 18, 56, 80 and 82. Cc fixes: Daniel P. Smith on N7 (scheduler) and on item 7, and Jason Andryuk on N18.

## For the orchestrator

1. Retire `JUDGE-QUEUE/items/XEN-U39-03-mail.json` and `XEN-U39-05-mail.json` (security@, both held). They cover items 5-03 and 5-05, which are now public reports N13 and N14. Without that, the same finding would go to both channels.
2. `XEN-11325-RFC.json` (held) covers item 1. T2 on xen-devel replaces any further mail about it.
3. Proof work before writing, as listed in REPORTS.md: N2, N3, N4, N6, N7, N10, N16, N17, T1 (on the xenlab kit or containers), plus the gates of S3, S4 and S8. The others have published proof pages.
4. Send order: security@ first (S1 in progress, then S2 once its proof page is up, S6, S7, S5, S8, S4, S3). On xen-devel, a pilot of N1 and T1, then waves of two or three mails per maintainer group, pausing when anyone asks.
5. Qubes OS issues: no new ones. Only #11325, #11435 and #11437 stay as trackers of the upstream fix.

## Inputs and checks

- Read in full: the original PLAN.tsv, SERIES.md, SUMMARY.md, NOTES.md, and REVIEW.md with its SUMMARY.md.
- xen.git: a shared clone of the earlier lane's mirror in my scratch dir, fetched from github.com/xen-project/xen at 13:2x UTC. Heads: staging and master 28bd01fa26a3, stable-4.17 8c9ebf3f31a4, 4.18 8ebd3d91128b, 4.19 f671f965a517, 4.20 fd2ecf4e2b7b, 4.21 5304bfb1577b, 4.22 59e7e3917930. I used `git blame`, `git log -S`, `git log -L`, `git tag --contains` and `merge-base --is-ancestor` for every commit cited, and `scripts/get_maintainer.pl --no-git -f` on 36 files.
- Records: ACTIONS.md; the JUDGE-QUEUE items, held and done dirs; docs/submissions.md; the lanes XEN-X0020-MAIL, DOCS-PROOF-X0075, XEN-VTD-REPLY-20261214, XEN-RECHECK and XEN-QI-PRIO; tracker proofs at 7aa9765817721365bdbc62be77855b9d8e049244.
- Network: the xen-devel archive pages (2026-12 thread index, about 15 messages, 2026-09/msg01570), and lore.kernel.org Atom feeds for 9 threads (raw messages sit behind a bot check, so Message-IDs come from the feeds). No GitHub API calls.
- Duplicate check: every planned mail was checked against our threads and queue items. Results are above and in REPORTS.md. No one else has a public patch for any planned bug. Jan's `[PATCH] ioreq: avoid insufficiently set up servers` (msg00620) is a different ioreq bug.

## Lane rules

- skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality with `references/repos/xen.md`, at 2026-12-21T13:2xZ. No context compaction happened.
- Planning only. No subagents, no VMs, nothing mailed, posted, pushed or queued. The only writes on aws are this lane dir.
- These are internal planning files, not texts to post. The style-check run on REPORTS.md and CHANGES.md (`--kind issue`) is in `style-check.txt` for reference. The writer lanes run it on every mail.

## Model record

| Step | Model |
|---|---|
| Reading inputs, code and history checks on all branches, archive and record checks, classification, PLAN.tsv, REPORTS.md, CHANGES.md, SUMMARY.md, STATUS | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max). All 247 assistant messages of this session's transcript (counted before writing this file) ran on it. No refusal fallback, no subagents. Fable was down at lane start (family.note) |

The review being answered was done by Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh), per its own SUMMARY.md. The original plan was Claude Opus 5.5.

## Files in R/XEN-DEVEL-PLAN-FIX-20261221/ on aws

PLAN.tsv (85 rows, 15 columns: the original 13, plus `id`, `report`, `proof` and `status` in place of `series` and `test_plan`), REPORTS.md, CHANGES.md, SUMMARY.md, style-check.txt, STATUS.
