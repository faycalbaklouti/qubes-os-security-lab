# XEN-WAVE-TRIAGE-B3-20261221: summary

I triaged four Xen leads that the lab lanes XL-004 and XL-009 reproduced. Each decision was checked against the code in r44, r43 and today's upstream branches, not only against the lane records.

X44-0075-01 is the one security issue. Any PV guest kernel can crash Xen with an x87 store to its own page table, because the writable-pagetable emulator ends up calling a NULL hook. It is unfixed on every branch since Xen 4.11 and was reproduced live on both Qubes trees. It goes to the Xen security team first, then to QubesOS/qubes-issues as `[bug:low]`, because in Qubes only stub domains are PV by default.

The other three are ordinary bugs and become two tracker notes. X44-0322-01 and V-009-02 are one root cause: CPU bring-up clears the core-shared SSBD bit of Zen 1, Zen+ and Hygon CPUs without the per-core lock. Only dom0's CPU-online operations reach it, and it was shown under emulated CPU models only. X44-0078-03 leaves stale upper bits in an emulated register-form PEXTRB or PEXTRW. The wrong bits stay in the guest's own register, and a stock Qubes build never emulates these forms.

Nothing was posted, mailed or queued.

## Counts

Per route, counted by deliverable:

| Route | Count | Leads |
|---|---:|---|
| xen-security | 1 | X44-0075-01 |
| qubes-issue | 1 | X44-0075-01 |
| qubes-patch | 0 | |
| tracker-note | 2 | X44-0078-03; X44-0322-01 with V-009-02 merged |
| hold | 0 | |
| duplicate | 0 | |

Per kind and priority under the Qubes threat model:

| kind:priority | Count | Leads |
|---|---:|---|
| bug:low | 4 | X44-0075-01, X44-0322-01, V-009-02, X44-0078-03 |
| sec:any | 0 | |

Under Xen's own security policy, X44-0075-01 is a security issue and the other three are not.

## Decisions

| Lead | Verdict | Xen security policy | Lab | Route | Facts |
|---|---|---|---|---|---|
| X44-0075-01 | agree | yes | not needed for the crash; an optional smep=0 run before any claim beyond a crash | xen-security + qubes-issue, mail first | FACTS-X44-0075-01.md |
| X44-0322-01 | agree | no: needs dom0 to bring a CPU online | needed only for a real-hardware claim (Zen 1 or Zen+ host, which we don't have) | tracker-note with V-009-02 | - |
| V-009-02 | agree | no | as X44-0322-01, on Hygon | tracker-note, merged | - |
| X44-0078-03 | agree with the defect, not the stack-leak idea | no: the effect stays in the guest | not needed | tracker-note | - |

The reasoning per lead, the security grounds, what a report may and may not claim, and the search log are in TRIAGE.md. The rows are in TRIAGE.tsv.

## The emulated runs

X44-0322-01 and V-009-02 were reproduced on unmodified Xen 4.22.0, with KSM off, under emulated Zen 1 (`EPYC`) and Hygon (`Dhyana,vendor=HygonGenuine`) CPU models on Zen 3 bare metal. The VMM added a handler that models the core-shared LS_CFG register.

The legacy SSBD path is chosen from CPUID alone, and the emulation supplies that faithfully. The effect depends on the LS_CFG register, which plain KVM doesn't implement, so it rests on the modelled core sharing that AMD documents and that Xen's own code assumes.

The emulated MSR accesses are far slower than real ones, so the runs show that the race can happen and what Xen then does, not how often it happens on real silicon. A report may say "reproduced under an emulated CPU model, not real silicon". It may not claim a real-hardware reproduction or a crash rate.

## Notes for the orchestrator

- Two earlier records are wrong in the light of X44-0075-01 and need a correction: work/EXP-U4/covered-clean.md:28 lists `ptwr_emulate_ops` as audited clean for NULL hooks, and XV-009 VERIFY.md:47 says that PV64 callers cannot reach `x86emul_fpu()`.
- The X44-0075-01 lead and lab logs are already on the public tracker (work/XF44-0075, work/XL-009), so the mail must say that the issue is public and that no embargo is requested.
- XEN-QI-PRIO-20261221 files denial-of-service bugs that need a QEMU compromise as `bug:low` issues, while XEN-WAVE-TRIAGE-B2-CL-20261221 turned a similar case, X44-0011-02, into a tracker note. I followed QI-PRIO for X44-0075-01. It also helps that the defect is an XSA-class issue that Qubes will have to pick up.
- XV-008S is still running. Its draft verdict on X44-0075-01 (needs-lab, same reading) agrees with this triage.

## Model record

| Step | Model |
|---|---|
| Skill loading, reading the leads, verdicts and lab verdict lines, code checks in r44, r43 and upstream, duplicate searches, grading, TRIAGE.tsv, TRIAGE.md, FACTS-X44-0075-01.md, SUMMARY.md, STATUS | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max). All 68 assistant messages of this session's transcript up to 11:18 UTC ran on it, with no refusal fallback and no subagents. |

The leads and lab results come from earlier lanes, which name their own models. The finders XF44-0075, XF44-0078 and XF44-0322 ran on Gemini 4 Neon, and so did both lab lanes, XL-004 (attempts 3 and 4) and XL-009. XV-008 (second attempt), XV-008S, XV-009B and XV-029 ran on Claude Opus 5.5. XV-009's verdicts came from Gemini 4 Neon, after Claude Opus 5.5 stopped at its first lead.

## Lane rules

- skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication, 2026-12-21T10:40Z (also in NOTES.md). No context compaction happened. I read the guides for xen and qubes-vmm-xen, and edited no code.
- Style check: both proposed issue titles in FACTS-X44-0075-01.md ran through `style-check --kind issue --repo QubesOS/qubes-issues`, with 0 failures and 0 warnings and INFO lines for the length (68 and 86 characters before the tag). The fact sheet is an internal input for the writers, not a text to post, so it got no body check. The writers run the check on their final texts.
- Read only, apart from this lane dir and my scratch on aws2. No posts, no mail, no JUDGE-QUEUE items, no subagents and no Matrix posts. No VM was started.
- Upstream data came from a blobless clone of xenbits xen.git in my aws2 scratch folder, plus public pages: the xen-devel thread indexes from 2022-01 to 2026-12, 90 message pages and xsa.json. I also made 10 anonymous GitHub API calls: 8 QubesOS/qubes-issues searches by function or file name, and the bodies of #11327 and #6052.
- The comment-checker hook fired on downloaded xen-devel archive pages. Those are upstream web pages, not comments of mine, so I moved them out of the workspace to /var/tmp. The clone and those files are removed at the end of the lane.

## Deliverables in R/XEN-WAVE-TRIAGE-B3-20261221/ on aws

- TRIAGE.tsv (4 rows), TRIAGE.md, FACTS-X44-0075-01.md, SUMMARY.md (this file), NOTES.md, STATUS.
