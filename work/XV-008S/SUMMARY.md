# XV-008S summary

This is the second-family review of the 21 leads that the Gemini 4 Neon reviewers of lanes XF44-0068 to XF44-0077 noted in Xen chunks X44-0068 to X44-0077. Those chunks are r44's HVM emulation group: vlapic.h, the VMX headers, msr.h, vpmu.h, xstate.h, msr.c and the x86 instruction emulator. I worked from the code only. I ran no tests, wrote no test code, queued nothing and posted nothing, and I didn't open XV-008's lane dir.

## Result

One lead needs a lab test: X44-0075-01, with X44-0077-01 as the same defect seen at `put_fpu()`. A 64-bit PV guest kernel that stores with an x87 instruction to one of its own page-table pages makes Xen call through the NULL `ops->put_fpu` hook of the PV page-table emulator.

- Attacker: a 64-bit PV guest kernel. Under Qubes defaults that is a compromised Linux stub domain of an HVM qube.
- Boundary: PV guest to Xen.
- Precondition: the writable-pagetables VM assist, which a PV guest can turn on for itself (domain.h:780-797).
- Shown: the code path, from source only. The expected effect is a host crash (a fatal page fault on SMEP hardware, or a CET-IBT fault). Only a test can confirm it, and VERIFY.md says what the test should observe.

The same code is in r43, dev-qubes and upstream staging as of 18 Dec 2026, and no XSA covers it. It is the same class as XSA-551 (a PV guest makes Xen use a NULL emulator pointer).

The other 20 leads are real faults or deviations in the code. None of them lets a Qubes guest affect Xen or another domain beyond the already public XSA-551.

| Verdict | Count | Leads |
|---|---:|---|
| needs-lab | 1 | X44-0075-01 |
| code-note | 8 | X44-0070-01, X44-0072-02, X44-0072-04, X44-0073-02, X44-0073-05, X44-0074-02, X44-0075-04, X44-0075-05 |
| duplicate of an earlier lead | 5 | X44-0069-01 (X44-0060-02), X44-0072-01 (X44-0031-04), X44-0073-03 (X44-0072-02), X44-0075-03 (X44-0078-02), X44-0077-01 (X44-0075-01) |
| duplicate of XSA-551 | 2 | X44-0073-01, X44-0074-01 |
| duplicate of an upstream commit that r44 lacks | 5 | X44-0072-03 (55c49b1e98), X44-0072-05 (66fa78f377), X44-0073-04 (7d48ef45b6), X44-0074-03 (c6b07445df), X44-0075-02 (ec134dbd15) |
| refuted or confirmed-source | 0 | |

My own reading of the duplicates: X44-0077-01 is needs-lab like X44-0075-01. X44-0072-05 is unreachable under Qubes defaults, because MOVDIRI is opt-in, and a code-note where it is enabled. The two XSA-551 leads are a host crash from a PV guest, as the XSA says. The other nine stay inside the calling guest.

XSA-551 (upstream 2bd1a40c2a34, stable-4.22 0de4c39a86, stable-4.19 43da705865) is in neither r44 nor r43, nor in the qubes-vmm-xen `main` or `release4.3` queues. The tracker already lists it as NOT-INCLUDED and maps it to item 11327-05.

Upstream December 2026 commits that r44 lacks, all with guest-internal effects: 55c49b1e98 (RDRAND/RDSEED), 66fa78f377 (16-bit MOVDIRI), c6b07445df (EVEX.V'), ec134dbd15 (FNSTSW AX), 2cf865c367 and 84fa4675ed (16-bit MOVNTI and MOVD), and 24e562a98d (MOVNTI register form). 7d48ef45b6 (CR8_LEGACY) is in RELEASE-4.22.1 and in dev-qubes, but not in 4.22.0. dev-qubes (head 119f9b8f47) has none of the December commits.

## Similar code

VARIANTS.md has four new locations, V-008S-01 to V-008S-04, with none needing a lab test:

- V-008S-01: 16-bit MOVNTI and MOVD. A duplicate of the upstream commits above, guest-internal.
- V-008S-02: a non-volatile MXCSR read, like X44-0075-05. Code-note.
- V-008S-03: the read-only MMIO and MMCFG tables have the same NULL `put_fpu` call, but only dom0 reaches them. Code-note.
- V-008S-04: LOCK is rejected only after the source read for non-VEX instructions too. Code-note.

VARIANTS.md also lists the hits that earlier records already cover (XV-007 V-007-03, XV-029 V-029-01, XSA-551, and X44-0079-01) and the hits I checked and found fine.

## Clean-row sample

I re-reviewed 23 clean rows: 3 per lane, drawn with `shuf -n 3 --random-source=<(yes 008S)`. Lane 0068 has only 2 clean rows, and lanes 0072 and 0074 have none. I agree with all 23 verdicts, so no lane needs a redo and REDO.tsv has only its header.

One reason is wrong. The `amd_like` row of lane 0075 says that every emulation path sets `cpu_policy`, but r44's `pv_emulate_sw_interrupt()` doesn't (XSA-551). The function itself is correct, and its callers on that path are not reached with address size 0, so this needs no redo.

## Ledger checks

`ledger_check.py` prints OK for all ten ledgers. Each LEDGER.times has one line per function, and the lines are spread over the session:

| Lane | Functions | First line | Last line | Session (start to last output) |
|---|---:|---|---|---|
| XF44-0068 | 2 | 01:06:02 | 01:07:02 | 01:00:43 to 01:11:01 |
| XF44-0069 | 29 | 01:08:49 | 01:21:42 | 01:00:47 to 01:29:35 |
| XF44-0070 | 20 | 01:05:00 | 01:15:38 | 01:00:50 to 01:22:08 |
| XF44-0071 | 6 | 01:06:31 | 01:25:50 | 01:00:54 to 01:31:27 |
| XF44-0072 | 4 | 01:19:16 | 01:28:21 | 01:00:58 to 01:36:16 |
| XF44-0073 | 6 | 01:18:37 | 01:25:31 | 01:06:20 to 01:37:53 |
| XF44-0074 | 1 | 01:21:18 | 01:21:18 | 01:06:24 to 01:30:26 |
| XF44-0075 | 12 | 01:08:58 | 01:21:31 | 01:06:27 to 01:43:00 |
| XF44-0076 | 15 | 01:18:47 | 01:46:41 | 01:11:51 to 01:50:09 |
| XF44-0077 | 22 | 01:17:04 | 01:29:50 | 01:11:54 to 01:41:27 |

All times are 21 Dec 2026, UTC. XF44-0068's two lines are one minute apart, so by the rule its ledger was written in one go, and SPOTCHECK.tsv says so for its rows. The lane has no further clean rows to sample, and XF44-0074 has a single function and no clean rows, so neither check needs more rows.

## Model record

| Step | Model (from the transcripts) |
|---|---|
| Lead verification, similar-code review, clean-row re-review, ledger checks, all files in this dir | anthropic/claude-opus-5-5, thinking max: all 1,736 assistant messages of this lane's out.jsonl, no other model |
| Reviewer lanes XF44-0068 to XF44-0077 | ai-gateway gemini/gemini-4-neon: 125 to 415 assistant messages per lane, no other model answered |

The two reviews therefore come from different model families. The provider's safety filter declined some of my turns while I traced X44-0075-01. Each declined turn ran again on claude-opus-5-5, so no other model did any part of the work.

skills loaded: clear-human-communication 2026-12-21, for these notes. This lane prepared no patch, commit message or submission text, so the code and description skills weren't needed.

Other lanes' files I read: the verdicts of XV-004, XV-007, XV-009, XV-009B and XV-029 on the earlier leads I cite, the tracker, and xsa-history.tsv. Some of those lines mention XV-008's verdicts. My verdicts come from my own reading of the code.

## Files

- VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv (header only), SUMMARY.md and STATUS.
- variant-searches/: `jobs.json` (the 63 searches), `results.json` (their output), `run_xenidx.py` (the driver that ran them in one process) and `ledger_pass.sh` (the ledger checks and the seeded sampling).

There are no proof-for-publish folders, and nothing was queued.
