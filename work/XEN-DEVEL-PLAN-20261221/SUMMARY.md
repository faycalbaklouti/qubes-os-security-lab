# XEN-DEVEL-PLAN-20261221: summary

I classified 82 verified, unfixed Xen findings under Xen's own AGENTS.md 5.1 and planned patches for the ordinary bugs. 18 findings become 17 xen-devel patches in 10 series. 22 findings are security issues under Xen's rules, and 14 of those haven't been mailed yet; they make 9 reports. 12 findings need a stub domain's privileges and wait for the user's decision, planned as 10 patches in 4 series. The rest are tracker notes (24), already fixed upstream (5) or not upstream code (1).

Nothing was posted, mailed, pushed or queued. The plan was checked against xen.git `staging` 28bd01fa26a3 (21 Dec 2026 10:20 +0100), `master` 4d908c5ec815 and stable-4.19 f671f965a517, 4.21 5304bfb1577b and 4.22 59e7e3917930.

## Counts per route

| Route | Findings | What happens next |
|---|---:|---|
| xen-devel | 18 | 17 patches in 10 series (S1 to S10 in SERIES.md); X44-0322-01 and V-009-02, and X44-0021-02 and V-003-01, share a patch |
| security@, not mailed | 14 | 9 reports (list at the end of SERIES.md) |
| security@, already with the team | 8 | recheck items 3, 8, 9, 11, 12, 23, 27, 29; nothing to do here |
| stubdom: pending user | 12 | 10 patches in 4 series (S11 to S14), 2 kept as tracker notes |
| tracker note only | 24 | stays in the tracker, reason per row |
| already fixed | 5 | X44-0011-02 (3b5ad9efd286), item 14 (5642a6055c), p1-0005, p1-0012 (XSA-549), s1-0006 (867580e850) |
| not upstream | 1 | p1-0010, a regression of our own earlier xenstored patch |

## Decisions the user or orchestrator has to make

1. **Signed-off-by.** Xen's AGENTS.md says the human is the author and sender, and only a natural person's `Signed-off-by:` is accepted. Stefano Stabellini wrote on 15 Dec (2026-12/msg01088) that patches without one can't be taken. Our rules forbid a pseudonym in that tag. So the user's 21 Dec decision ("report all normal bugs with proposed patches to xen devel normal") can only lead to committed patches if the user signs off under a real name. Otherwise each mail is a bug report with a proposed patch that a maintainer would have to take over. The patch lanes can work either way, because the sender adds the tag.
2. **Stub-domain findings** (S11 to S14). Xen's 5.1 step 1 makes them ordinary public bugs; the Qubes OS threat model counts a compromised stub domain as an attacker. The same decision covers three recheck items outside this plan's filter that also need a device model's privileges: items 1 and 2 (ioreq, Qubes grade sec:high) and item 4 (bind_pt_irq, sec:mid). If they go public, item 4's fix belongs at the head of S12.
3. **Four changes from the earlier triage**, all caused by 5.1's "if you cannot rule one of them out, treat it as a security issue":
   - X44-0053-01 (vLAPIC WARN per guest instruction) and X44-0130-02 (compat XENMEM_exchange printk per hypercall). B1 said "not security". Xen's 5.2 lists guest messages without rate limiting, and XSA-152 treated exactly this as a security issue. Neither fix is posted publicly; both stay out of xen-devel until the security team answers.
   - s1-0002 (INVEPT skipped when `vpid=0` or VPID is missing) and s1-0003 part 2 (the VT-d fault handler reads one register past the fault record array, which a passed-through device can drive). Both were tracker-only hardening.
   - Items 24 and 25 (xenstored quota bypass, and stale permissions matching a reused domain ID), which went to xen-devel as RFCs on 11 Dec without security@ in Cc. Item 35 (M2P write for a freed page).
   - The libelf and libxenguest fixes for guest kernel images (s1-0009, the libxenguest part of s1-0010, the inflate part of s1-0011, s1-0014), because de-privileged pygrub makes the kernel image guest input (XSA-55 class).
4. **Pacing.** I recommend sending S3 first: it continues the thread Jan Beulich answered. After that, small waves and a pause for reactions, because Jan wrote on 14 Dec that the project has to work out how it takes such contributions. The send order is in SERIES.md.

## Scope and inputs

- Wave triage: B1 (10 leads), B2-CL (3 leads) and B3 (4 leads, STATUS done at 11:21 UTC, so included). Every lead has a row.
- Recheck (61 items) with its review and the priority judge. Included: items in xen.git that are still unfixed somewhere and graded `bug:*` under the Qubes threat model. The priority judge's grade came first where it exists, so items 3, 8, 9, 11, 12, 14, 23, 24, 5-01, 5-03 and 5-05 are in. Item 5 is split into its eight findings and item 36 into its tracker patches, as REVIEW.md asked. The REVIEW.md list of items the recheck missed is included too: the vIO-APIC, DMOP, S3, EPT paging-write, multicall, libxl parser, libxl QMP, vchan-socket-proxy and get_paged_frame findings.
- Left out on purpose: recheck items graded `sec:*` that the priority judge didn't regrade (1, 2, 4, 10, 13, 15, 28), item 16 (intended) and item 6 (unreleased Linux branch). Also left out: everything that isn't xen.git code (Linux, Windows PV drivers, QEMU and Qubes patches: items 31 and 37 to 61).
- Duplicate checks: our records (ACTIONS.md, the submission manifest, docs/submissions.md, JUDGE-QUEUE), the xen-devel thread indexes of Sep to Dec 2026, patchwork.kernel.org (project xen-devel) and staging history since October. Our own earlier RFCs exist for items 7, 21, 22, 26, 30 and for 24 and 25 (now security@). The new versions in S1, S3, S8, S9 and S11 are `[PATCH v2]` of them, never fresh threads. No one else has posted a patch for any planned bug. Two related upstream items: the unmerged September urgent-count refactor (affects S6), and 6002a24607, a different AMD-Vi alias fix (doesn't cover S4 1/2).

## Notes for the orchestrator

- The xenlab kit images are Xen 4.22.0 and 4.19.6 with the Qubes patches, not staging. Proofs on the kit must say so; staging builds for the patches themselves run in the CI containers.
- X44-0020-01 with V-002-01 and X44-0075-01 were triaged today for "mail first". ACTIONS.md has no mail for them yet.
- Two `Fixes:` lines are candidates only and must be confirmed by the patch lanes: S4 1/2 (2ca9fbd739b8) and S6 (a76255b42665 or 207589dbacd4).
- The comment-checker hook fired on xen-devel archive pages I downloaded. They are upstream web pages, not comments of mine, so I moved them to `/var/tmp/XEN-DEVEL-PLAN-20261221` on aws2 and deleted them at the end.

## Lane rules

- Skills loaded: qubes-code-quality (with `references/repos/xen.md`), qubes-description-quality, clear-human-communication, qubes-submission-council, 11:24 UTC. No context compaction happened.
- Read only: the upstream clone is scratch on aws2; the only writes on aws are this lane dir. No VM was started, nothing was mailed, posted, pushed or queued, and no subagents ran.
- Style check: these are internal planning files, not texts to post, so they got no `style-check` run. The patch lanes run it on every commit message and cover letter. The commit prefixes in SERIES.md come from `git log` of each file.
- Network: anonymous fetches of the xen-devel archive (4 thread indexes, 1 message) and 16 patchwork API queries. No GitHub API calls.

## Model record

| Step | Model |
|---|---|
| Skill loading, reading the triage, recheck, review, priority, tracker and ACTIONS.md inputs, upstream clone, SUPPORT.md and AGENTS.md reading, code checks on staging and stable branches, blame and `git log -S`, `get_maintainer.pl`, archive and patchwork search, classification, PLAN.tsv, SERIES.md, SUMMARY.md, NOTES.md, STATUS | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max). All assistant messages of this session's transcript ran on it (59 when checked before writing), with no refusal fallback and no subagents. |

The inputs come from earlier lanes, which list their own models in their SUMMARY.md files.

## Deliverables in R/XEN-DEVEL-PLAN-20261221/ on aws

PLAN.tsv (82 rows, 13 columns), SERIES.md, SUMMARY.md (this file), NOTES.md, STATUS.
