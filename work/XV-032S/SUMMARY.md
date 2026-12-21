# XV-032S summary

I reviewed the 15 leads of the Gemini 4 Neon reviewer lanes XF43-0047 to XF43-0056 (r43, Xen 4.19.6 as Qubes OS 4.3 ships it), from the code, as a reviewer of another model family. Every lead has a verdict line in VERIFY.md. Eleven are duplicates of records already verified, and four are refuted because their code is unreachable under Qubes defaults. Lanes XF43-0049, XF43-0053, XF43-0054 and XF43-0056 had no leads. The variant search added two locations, and 31 of 31 sampled clean rows held up. No lane needs a redo.

## Verdicts

| Verdict | Leads |
|---|---|
| duplicate | 11: X43-0047-01, -02, -03; X43-0048-01; X43-0050-01, -02, -03; X43-0051-01, -02, -03; X43-0055-01 |
| refuted | 4: X43-0052-01 to -04 (VT-d ATS, off unless `ats` is on the Xen command line) |
| code-note, needs-lab, confirmed-source | 0 |

What the duplicates point at:

| Earlier record and its verdict | r43 leads here |
|---|---|
| needs-lab, no lab run recorded: X44-0146-01 (pirq 0 aliasing, XV-016), X44-0154-01 (AMD fault storm, XV-016), X44-0155-01 (AMD suspend ignores `force_iommu`, XV-016), X44-0180-01 (`write_cr4()` race, XV-019) | X43-0048-01, X43-0050-01, X43-0051-01, X43-0055-01 |
| code-note: X43-0044-02 and -03 (XV-031), X44-0154-02 and -03 (XV-016) | X43-0047-01; X43-0050-02, X43-0051-02; X43-0050-03, X43-0051-03 |
| confirmed-source, low weight: X44-0133-01 (XV-014) | X43-0047-02 |
| proof and RFC: EXP-U4-04 (`[bug:low]`) | X43-0047-03 |

The r43 code is identical to the r44 twin in every case. The exceptions are two r43-only gaps that upstream has fixed and r43 lacks, neither of them in `stable-4.19`:
- `b04114ae2d` (the `p2m_remove_entry()` old-entry check, first in 4.21.0).
- `83187a21fd` (drop a stray MSI enable in `enable_iommu()`, first in 4.20.0). Under r43 in XT mode, that stray call writes bit 0 of the IOMMU's PCI COMMAND register. It is harmless, and I record it as a code-note under X43-0051-02.

Variants (VARIANTS.md):
- V-032S-01, `hvm/ioreq.c:179`: a duplicate of QubesOS/qubes-issues#11325. On r43, a grant or PoD entry at the stored legacy ioreq gfn makes the enable step succeed instead of crashing the domain. So a #11325 fix for r43 can't trust the return value of `p2m_remove_page()`.
- V-032S-02, `p2m.c:1207`: code-note. `clear_mmio_p2m_entry()` warns about a wrong MFN but clears the entry anyway. Only a device model or dom0 can call it, on its own target.

## Sample agreement

| Lane | Rows sampled | Agree |
|---|---|---|
| XF43-0047 | 5 (3 + 2 extra; the lane has 5 clean rows) | 5 |
| XF43-0048 | 1 (its only clean row) | 1 |
| XF43-0049 | 3 | 3 |
| XF43-0050 | 6 (3 + 3 extra) | 6 |
| XF43-0051 | 3 | 3 |
| XF43-0052 | 2 (its only clean rows) | 2 |
| XF43-0053 | 2 (its only clean rows) | 2 |
| XF43-0054 | 3 | 3 |
| XF43-0055 | 3 | 3 |
| XF43-0056 | 3 | 3 |

That is 31 of 31 (100%). The samples came from `shuf -n 3 --random-source=<(yes 032S)`. For the extra rows I ran `-n 6` with the same source and took, in order, the rows not already in the first three. Two rows carry a note that doesn't change the verdict: `iommu_reset_log()` returns with event interrupts off if the hardware log-run bit never clears, and `iommu_msi_mask()` takes the two locks in the opposite order to `enable_iommu()`, which can't race at boot or resume.

## Ledger checks

`ledger_check.py` printed OK for all ten ledgers. LEDGER.times:

| Lane | Rows | Distinct times | Span | Session (start to STATUS) | Judged |
|---|---|---|---|---|---|
| XF43-0047 | 6 | 6 | 4.2 min | 29 min | written in one go (all rows within a few minutes) |
| XF43-0048 | 1 | 1 | 0 | 31 min | one function, can't spread |
| XF43-0049 | 11 | 11 | 6.5 min | 12 min | spread |
| XF43-0050 | 55 | 7 | 6.0 min | 21 min | written in one go (batches of 5 to 10 rows with the same second) |
| XF43-0051 | 9 | 9 | 8.0 min | 20 min | spread |
| XF43-0052 | 6 | 6 | 6.1 min | 19 min | spread, borderline; both clean rows were sampled anyway |
| XF43-0053 | 2 | 2 | 2.5 min | 15 min | two functions, both sampled |
| XF43-0054 | 21 | 21 | 9.1 min | 25 min | spread |
| XF43-0055 | 27 | 27 | 13.6 min | 25 min | spread |
| XF43-0056 | 3 | 3 | 1.8 min | 11 min | three functions, all sampled |

My rule for "written in one go": at least five rows sharing one timestamp, or a ledger of five or more rows whose times all fall within five minutes. The extra rows of XF43-0047 and XF43-0050 were all correct, so REDO.tsv has only its header.

## For the orchestrator

- Lab: the four needs-lab records above apply to Qubes OS 4.3 unchanged, so a lab run on a 4.3 host (Xen 4.19.6) covers these leads too. Hardware fit: X44-0154-01 and X44-0155-01 need an AMD host (amd1bm). X44-0180-01 needs a CPU without INVPCID, so not amd1bm, whose Zen 5 has INVPCID. X44-0146-01 needs an HVM qube with a passed-through device and a stub domain.
- Tracker note, non-security: AMD hosts with XT-mode IOMMU interrupts hang on S3 resume (`enable_iommu()` takes `iommu->lock`, then `set_x2apic_affinity()` takes it again), and resume doesn't reset the software ring pointers. Both are unfixed in staging and dev-qubes. They are only worth a public item if a user report exists.
- r43 backport gap: `b04114ae2d` matters for the #11325 fix on r43 (V-032S-01).
- Correction for XV-031's reasoning on X43-0044-02: on r43 a hole is refused by the old check (it reads as `p2m_mmio_dm`), so the M2P case needs a PoD entry. The verdict stays code-note.

## Model record

| Step | Model |
|---|---|
| Lead verification (reach, defect, effect) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Newer-code and earlier-report checks | Claude Opus 5.5 |
| Variant search and analysis | Claude Opus 5.5; `xenidx.py` used the Qwen3-Embedding-0.6B model for retrieval only |
| Clean-row spot checks and ledger checks | Claude Opus 5.5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | Claude Opus 5.5 |

The model is from `PI_MODEL` and `PI_PROVIDER` of this session. No refusal happened, so no fallback model answered any part. The reviewer lanes ran on `ai-gateway/gemini/gemini-4-neon xhigh` (their `lane.conf`), so this check comes from another family.

## Independence and limits

- The brief said not to read XV-032's files. Two tracker-wide greps on the lab host printed a few lines from its tracker copy (`work/XV-032/`) by accident. The first, a grep for `b04114ae`, printed VERIFY.md:41, SUMMARY.md:27, 47 and 48, and VARIANTS.md:15, 34 and 35. The second, a grep for `clear_mmio_p2m_entry`, printed VARIANTS.md:46. I had already reached my verdict and analysis for X43-0047-01 from the code before the first grep. I took the duplicate reference X43-0044-02 from XF43-0044 and XV-031 records, which the same command found with XV-032 excluded. V-032S-01 overlaps XV-032's V-032-02; I report it as a duplicate of #11325 from my own reading, which differs from that header on the hole case.
- No tests were run, as the brief says. I did not judge the ATS leads for a non-default `ats=1`. I did not read Qubes patch 0520, which is the #11325 fix. I did not measure the cost of the AMD fault storm.
- I prepared no text for posting or for the tracker, queued nothing and made no proof folder, so the style check had nothing to check.
- Skills loaded: qubes-code-quality, qubes-description-quality and clear-human-communication, and I read the xen repository guide (NOTES.md). Hosts: this lane ran on aws2 (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), and code on the lab host was read over `ssh aws` (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`).
