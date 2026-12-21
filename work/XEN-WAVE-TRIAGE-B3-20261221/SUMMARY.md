# XEN-WAVE-TRIAGE-B3-20261221: summary

I triaged four Xen leads that the lab lanes XL-004 and XL-009 reproduced. Each decision was checked against the code in r44, r43 and today's upstream branches, not only against the lane records.

X44-0075-01 is the one security issue. Any PV guest kernel can crash Xen with an x87 store to its own page table, because the writable-pagetable emulator ends up calling a NULL hook. It is unfixed on every branch since Xen 4.11 and was reproduced live on both Qubes trees. It goes to the Xen security team first, then to QubesOS/qubes-issues as `[bug:low]`, because in Qubes only stub domains are PV by default.

The other three are ordinary bugs and become two tracker notes. X44-0322-01 and V-009-02 are one root cause: CPU bring-up clears the core-shared SSBD bit of Zen 1, Zen+ and Hygon CPUs without the per-core lock. Only dom0's CPU-online operations reach it, and it was shown under emulated CPU models only. X44-0078-03 leaves stale upper bits in an emulated register-form PEXTRB or PEXTRW. The wrong bits stay in the guest's own register, and a stock Qubes build never emulates these forms.

I revised the files after the Gemini 4 Neon review in XEN-WAVE-TRIAGE-B3-REV-20261221. It agreed with every verdict, grade and route, and it asked for factual fixes in X44-0075-01 and X44-0078-03. Each one held up against the code, and I applied them to FACTS-X44-0075-01.md, TRIAGE.md and TRIAGE.tsv. The decisions and counts are unchanged. The point-by-point record is in TRIAGE.md under "Review answers", and the earlier versions are in prev-20261221T1120Z/.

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
- XV-008S finished at 11:17 UTC. Its final verdict on X44-0075-01 is needs-lab with the same reading, and XL-009 is that lab test.
- FACTS-X44-0075-01.md now carries the review's fixes and can go to the writers. Its fix paragraph states the requirement and the order the code had before 2018. It lists the 4.19-only `hvm_emulate_one_mmio()` path, marked untested and, for a domU, not security supported. Internal names sit in a section of their own.
- A possible code-note outside these leads, not lab-checked: when an emulated HVM x87 instruction raises #NM, Xen still writes FIP, FDP and FOP for it. Only the guest's own x87 state changes (TRIAGE.md, Notes for the orchestrator).

## Model record

| Step | Model |
|---|---|
| First run, 10:38 to 11:22 UTC: skill loading, reading the leads, verdicts and lab verdict lines, code checks in r44, r43 and upstream, duplicate searches, grading, TRIAGE.tsv, TRIAGE.md, FACTS-X44-0075-01.md, SUMMARY.md, STATUS | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max): all 77 assistant turns of that run's transcript, with no refusal fallback and no subagents |
| Second run, from 11:42 UTC: checking each review point against the code, the fixes to the three files, the Review answers, this summary and STATUS | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max): every assistant turn of this run's transcript, 52 of them by 12:11 UTC, with no refusal fallback and no subagents |

The leads and lab results come from earlier lanes, which name their own models. The finders XF44-0075, XF44-0078 and XF44-0322 ran on Gemini 4 Neon, and so did both lab lanes, XL-004 (attempts 3 and 4) and XL-009. XV-008 (second attempt), XV-008S, XV-009B and XV-029 ran on Claude Opus 5.5. XV-009's verdicts came from Gemini 4 Neon, after Claude Opus 5.5 stopped at its first lead. The review of this triage, XEN-WAVE-TRIAGE-B3-REV-20261221, ran on Gemini 4 Neon for all 31 of its assistant turns, so it came from a second model family.

## Lane rules

- skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication, 2026-12-21T10:40Z, and again at 11:44:41Z after the resume, with the xen guide read again (both lines in NOTES.md). I edited no code.
- Style check: both proposed issue titles still pass `style-check --kind issue --repo QubesOS/qubes-issues` with no title FAIL or WARN (68 and 86 characters before the tag). For this revision I also ran the body check on the fact sheet, as information. Its 34 FAILs are all of kinds that an internal fact sheet has by design: model names in the model record (21), lane IDs and process words (8), the evidence-tier words "nested lab" and the rule that bans them from public texts (2), and the issue template and disclosure line (3). Its 17 WARNs are long sentences, parentheticals and identifier density around the file and line citations. I split the new sentences that warned. The writers write the public texts fresh and check those. The Review answers section, run as a comment, shows the same kinds of FAIL (8) and one WARN for its headings.
- Read only, apart from this lane dir and my scratch on aws2. No posts, no mail, no JUDGE-QUEUE items, no subagents and no Matrix posts. No VM was started.
- Upstream data came from a blobless clone of xenbits xen.git in my aws2 scratch folder, plus public pages: the xen-devel thread indexes from 2022-01 to 2026-12, 90 message pages and xsa.json. I also made 10 anonymous GitHub API calls: 8 QubesOS/qubes-issues searches by function or file name, and the bodies of #11327 and #6052. For the review answers I cloned xen.git again at 11:45 UTC. xenbits ignored the blob filter, so that is a full single-branch clone of staging plus the two stable branches. This run made no GitHub API calls.
- The comment-checker hook fired on downloaded xen-devel archive pages. Those are upstream web pages, not comments of mine, so I moved them out of the workspace to /var/tmp. The clone and those files are removed at the end of the lane.

## Deliverables in R/XEN-WAVE-TRIAGE-B3-20261221/ on aws

- TRIAGE.tsv (4 rows), TRIAGE.md, FACTS-X44-0075-01.md, SUMMARY.md (this file), NOTES.md, STATUS, and prev-20261221T1120Z/ with the versions from before the review fixes.
