# XV-027 summary

I gave a second review, from another model family, to the 16 leads that the Gemini 4 Neon reviewer lanes XF44-0255, XF44-0256 and XF43-0001 to XF43-0008 wrote. Thirteen are duplicates (twelve of earlier records, and one of another lead in this set), three are code-notes, and none is new needs-lab work. Three of the twelve duplicates are r43 copies of r44 leads that R/XV-001B already rated needs-lab, so their lab runs should include the shipped 4.19.6 hypervisor. No lane needs a redo.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| duplicate | 13 | X44-0255-01, X44-0256-01, -02, -03, -04, X43-0001-01, -02, X43-0002-01, -02, X43-0003-01, X43-0005-01, X43-0006-01 (earlier records), X43-0006-02 (of X43-0005-02 in this set) |
| code-note | 3 | X44-0256-05, X44-0256-06, X43-0005-02 |
| needs-lab | 0 | none new; X43-0002-01, X43-0002-02 and X43-0003-01 keep the needs-lab of X44-0003-01, X44-0003-02 and X44-0004-01 |
| confirmed-source | 0 | |
| refuted | 0 | |

The variant searches (48 xenidx runs) found two new locations. V-027-01, the vMCE bank index without `array_index_nospec()`, is the r43 copy of X44-0026-01, which R/XV-003 judged code-note. V-027-02, an `atoi()` offset in xenstored's directory paging, is refuted.

## Clean-row sample

All 23 sampled rows agree: each one the reviewer marked clean, I also find clean (SPOTCHECK.tsv). Lanes with fewer than 3 clean rows got fewer samples: XF43-0003 has 1, XF43-0004 has none (its 5 rows are unreachable or not built), and XF43-0006 and XF43-0008 have 2 each. The sample came from `shuf -n 3 --random-source=<(yes 027)` over the rows with verdict clean (spotcheck-sample.sh and spotcheck-sample.txt).

## Ledger checks

All ten ledgers pass `ledger_check.py` (ledger-checks.txt). The local copies were byte-identical to the files in R on the lab host (sha256 compared).

Every LEDGER.times exists and has one line per ledger row, in order. Two lanes wrote rows in batches. XF44-0255 wrote 53 rows in 7 bursts of 3 to 9 rows, one second apart, between 3 and 10 minutes into its 19-minute session. XF43-0005 wrote 50 rows at 11 distinct times, 14 of them in one second, over 16.5 minutes. In both transcripts each batch is a printf per row with its own `date -u` timestamp, interleaved with reads of the next functions. So the ledgers grew with the review and were not written in one go, and I didn't add either lane to REDO.tsv.

XF43-0003 and XF43-0004 have times spanning under 2 minutes, so they literally meet the "within a few minutes" condition. Their 4 and 5 rows were written separately, 19 and 29 seconds apart on median, and for chunks of 61 and 95 lines that is the whole review. I read the rule as a test for a ledger written in one go, and these weren't. The orchestrator can add them to REDO.tsv if it wants the literal reading.

## For the orchestrator

- XSA-548 (X43-0001-02) is still missing from the newest fetched qubes-vmm-xen `release4.3` (60777e8, 4.19.6-9) and `main` (9b0525d). The tracker already records the gap in work/XEN-11325-CHECK/ANSWER.md, so this lane queued nothing.
- X44-0256-02 (`@releaseDomain` readable by every domain). The earlier priority judge, R/PRIORITY-ENTRY-XEN-F02-20261217, asked for a check by a family other than Gemini, and this is that check, from source only. The mechanism holds. Any guest can also learn whether a domid exists from the -ESRCH that `EVTCHNOP_bind_interdomain` returns (xen/common/event_channel.c:395-396). So what the xenstore change adds is push delivery and the moment of shutdown, and the judge should weigh that when setting the priority.
- X43-0006-01 found one consequence that EXP-U26 doesn't mention: with `vpmu=1`, the early return in `vpmu_arch_destroy()` leaves a stale per-CPU `last_vcpu` pointer. That setting isn't the default and isn't security supported. It can go into EXP-U26's vPMU paragraph, and the same `CONFIG_XENOPROF=n` fix removes it.
- XF43-0005 and XF43-0006 both say the notes in scope.tsv for the oprofile files miss the VMX MSR entry point. I confirm it (r43 vmx.c:3409-3411 on the read side). Those chunks are class G already, so the wave's classes don't change.

## Model record

| Step | Model |
|---|---|
| Reading the leads and the code, verdicts and reasoning (VERIFY.md) | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
| Variant searches and review of the hits (VARIANTS.md) | Claude Opus 5.5; xenidx ranks functions with Qwen3-Embedding-0.6B and judges nothing |
| Clean-row sample, ledger gate, LEDGER.times review (SPOTCHECK.tsv, REDO.tsv) | Claude Opus 5.5 |
| This summary and STATUS | Claude Opus 5.5 |

Source: my transcript (out.jsonl), where all 360 assistant messages carry `"model":"claude-opus-5-5"` from provider anthropic. The provider declined the first attempt of the opening turn, and the refusal fallback ran it again on Claude Opus 5.5. No Gemini or GPT model answered any part of this lane. The reviewed lanes ran on Gemini 4 Neon (per the brief); I didn't recheck their transcripts.

## Notes

skills loaded: none, checked 2026-12-21T06:35Z. This lane writes no patch, commit message, submitted text, tracker note or proof README. These files are internal lane notes, so the writing skills weren't needed.

Hosts. aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, held the trees, the index searches, ledger_check.py and the reviewer files I copied for reading. The lab host, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88, held the upstream clone, the tracker and the earlier lane dirs, which I only read; I wrote only this lane dir there. I booted no lab VM and ran no CPU-heavy job.

Nothing was queued, posted or mailed, and there is no proof folder.

Files: VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv (header only), SUMMARY.md, STATUS, plus run_variants.py and variants-raw.tsv (the 48 searches), spotcheck-sample.sh and spotcheck-sample.txt, and ledger-checks.txt.
