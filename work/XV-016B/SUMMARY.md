# XV-016B summary

All 25 leads that the reviewer lanes XF44-0146 to XF44-0155 raised on Xen r44 have a verdict, and none was refuted. Five need a lab test: two pirq bugs that the stub domain of an HVM qube with a passed-through device can reach, and three AMD IOMMU bugs. Two more are real in r44 but already fixed upstream, so they are backport questions. The similar-code search found no new location, all 19 sampled clean rows agree with the reviewers, and no lane needs a redo.

This lane ran on Claude Opus 5.5 and worked from the code only: no test was run, and no test or fix code was written. For 17 leads that is a check by a second model family. For the other 8 (X44-0147-01 to -07 and X44-0149-01) it isn't. Those two reviewer lanes were configured for Gemini 4 Neon, but their LEAD texts came from Claude Opus 5.5 through the refusal fallback (see Models).

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| needs-lab | 5 | X44-0146-01, X44-0146-02, X44-0153-01, X44-0154-01, X44-0155-01 |
| code-note | 11 | X44-0146-04, X44-0147-04, X44-0147-06, X44-0147-07, X44-0149-01, X44-0150-01, X44-0152-02, X44-0153-03, X44-0153-04, X44-0154-02, X44-0154-03 |
| duplicate | 9 | X44-0146-03 and X44-0147-02 (EXP-U39-03), X44-0147-01 (EXP-U39-04), X44-0147-03 (EXP-U55-01), X44-0147-05 (EXP-U39-07), X44-0152-01 (upstream db85cf0d08), X44-0153-02 (upstream 847d34f232), X44-0155-02 (X44-0154-02), X44-0155-03 (X44-0154-03) |
| confirmed-source | 0 | |
| refuted | 0 | |

## What to act on

- X44-0146-01 and X44-0146-02 are new, and the stub domain of an HVM qube with a passed-through device (sys-net, sys-usb) reaches both through `PHYSDEVOP_map_pirq`. In X44-0146-01, pirq 0 reads as "no pirq", so one irq can get two pirqs, and the second unmap or the guest's destruction writes through a NULL radix-tree slot in Xen. In X44-0146-02, each MSI map with an explicit pirq that is already in use leaks one irq and its vector, until MSI setup fails for every domain. X44-0146-01 is the same code as r43 lead X43-0048-01.
- X44-0153-01, X44-0154-01 and X44-0155-01 affect AMD hosts only. The first is a nested IOMMU completion wait that can return before its own invalidation is done. The second is IO page faults from a driver domain's device, logged at host level without a rate limit and each with a full BDF scan in softirq context. The third is translation turned off between `amd_iommu_suspend()` and S3 entry although `force_iommu` is set. VERIFY.md says what each test should observe.
- X44-0152-01 swaps the IVMD read and write flags, and X44-0153-02 never sets the size flag of the IOTLB invalidation. Upstream fixed both in October 2026 with db85cf0d08 and 847d34f232, which dev-qubes 119f9b8f47 has. r44, the Xen of Qubes OS 4.4, still has both. I couldn't check whether stable-4.22 has them: the lab clone carries only dev-qubes, and xenbits answered with a bot check.
- X44-0154-02 is a code-note only because dom0 starts S3, but its effect is certain. On an AMD host whose IOMMU interrupt runs in XT (x2APIC) mode, every resume from S3 takes `iommu->lock` twice in `enable_iommu()` and hangs. It is unchanged in dev-qubes, and its r43 twin is X43-0050-02.
- A second-family check is still missing for X44-0147-01 to -07 and X44-0149-01. Four of them (X44-0147-01, -02, -03, -05) are duplicates of EXP-U39 and EXP-U55 records that have their own verifiers. The other four are code-notes (X44-0147-04, -06, -07, X44-0149-01) and need one review by a Gemini or GPT model to count as checked by another family.

## Similar code

No new location. Each lead got `xenidx.py similar` and two `query` runs (75 runs), and the patterns that can be checked across the tree were grepped in full. VARIANTS.md lists what was read and why each hit isn't new. It also has two notes for the fixes. The fix for X44-0154-01 should cover the other event codes printed at iommu_init.c:582. The fix for X44-0154-02 should settle the lock order between `enable_iommu()` and `iov_adjust_irq_affinities()`.

## Clean-row sample and ledgers

| Lane | Clean rows | Sampled | Agree | ledger_check | LEDGER.times |
|---|---:|---:|---:|---|---|
| XF44-0146 | 0 | 0 | | OK | 2 rows over 10 min |
| XF44-0147 | 29 | 3 | 3 | OK | 46 rows over 20 min |
| XF44-0148 | 0 | 0 | | OK | 2 rows 36 s apart |
| XF44-0149 | 1 | 1 | 1 | OK | 25 rows over 15 min |
| XF44-0150 | 2 | 2 | 2 | OK | 5 rows within 1.6 min, written in one go |
| XF44-0151 | 4 | 3 | 3 | OK | 11 rows over 14 min |
| XF44-0152 | 0 | 0 | | OK | 37 rows over 11 min |
| XF44-0153 | 9 | 3 | 3 | OK | 19 rows over 13 min |
| XF44-0154 | 11 | 6 | 6 | OK | 55 rows over 8 min, 36 of them on four timestamps, written in one go |
| XF44-0155 | 1 | 1 | 1 | OK | 8 rows over 7 min |

All 19 sampled rows agree with the reviewers. The rows were picked with `shuf -n 3 --random-source=<(yes 016B)` over each lane's clean rows. For XF44-0154 the second three came from the same command over the clean rows left after the first three. XF44-0146, XF44-0148 and XF44-0152 have only lead or unreachable rows, so nothing could be sampled there. XF44-0148's two times are close together, but with no clean rows that changes nothing. The XF44-0147 and XF44-0149 ledgers were written partly by Claude Opus 5.5 and partly by Gemini 4 Carbon, so their sampled rows carry the same caveat as their leads. REDO.tsv has only its header.

## Models

| Step | Model |
|---|---|
| Leads and ledgers (input) | Gemini 4 Neon in all ten reviewer lanes, with Gemini 4 Carbon in XF44-0146, 0147, 0148, 0149 and 0151. In XF44-0147 and XF44-0149 Claude Opus 5.5 also answered through the refusal fallback and wrote every LEAD text. |
| Lead verification and earlier-report checks | anthropic/claude-opus-5-5 |
| Similar-code search (xenidx runs, greps, reading the hits) | anthropic/claude-opus-5-5 |
| Clean-row re-review, ledger_check and LEDGER.times checks | anthropic/claude-opus-5-5 |
| Text of every file in this lane dir | anthropic/claude-opus-5-5 |

The counts come from the transcripts (out.jsonl), as assistant messages by model. This lane has 442, all from Claude Opus 5.5 at provider anthropic. XF44-0147 has 86 from Claude Opus 5.5, 56 from Gemini 4 Carbon and 11 from Gemini 4 Neon. XF44-0149 has 29, 50 and 11. The other eight reviewer lanes ran only on Gemini. Several attempts of this lane were stopped, mostly by the provider's safety filter while reachability was being traced, and each one re-ran on Claude Opus 5.5. No Gemini or GPT model answered any part of this lane.

## Files

- VERIFY.md: the 25 verdict lines first, then the reasoning for each lead with file:line.
- VARIANTS.md: the similar-code checks. It has no new location.
- SPOTCHECK.tsv: the 19 re-reviewed clean rows. REDO.tsv: header only.
- XENIDX-RUNS.txt: raw output of the 75 xenidx runs. NOTES.md: the skills-loaded and host lines.

Nothing in this lane is meant to be posted, so there is no proof-for-publish folder and no judge item.
