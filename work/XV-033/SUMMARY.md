# XV-033 summary

All 18 leads of XF43-0057 to XF43-0066 have a verdict, and only one of them is new. The other 17 repeat items that were already judged: tracker items, the stime2tsc report mailed on 16 Dec, or r44 copies of the same code that XV-011, XV-022, XV-023 and XV-024 judged. The new lead, X43-0065-03, is a code-note. The variant searches found one new location, V-033-01, which needs a lab test. In it, r43 lacks the upstream fix for the local APIC count overflow in reprogram_timer().

## Counts

| Verdict | Leads |
|---|---:|
| duplicate | 17 |
| code-note | 1 |
| needs-lab | 0 |
| confirmed-source | 0 |
| refuted | 0 |

What the 17 duplicates repeat:

| Earlier verdict or item | r43 leads |
|---|---|
| needs-lab: X44-0216-01, X44-0226-04, V-023-01, X44-0218-01, X44-0218-02 | X43-0064-01, X43-0064-05, X43-0065-01, X43-0066-01, X43-0066-02 |
| code-note: V-011-02, X44-0216-02, X44-0216-04, X44-0218-03 to -06 | X43-0058-01, X43-0064-02, X43-0064-04, X43-0066-03 to -06 |
| confirmed-source: X44-0216-03 | X43-0064-03 |
| reported or in the tracker: the XEN-KITS-stime2tsc mail, EXP-U16 and 08-LOW, C-04, V-023-03 with tracker fix dbebc8f | X43-0057-01, X43-0062-01, X43-0062-02, X43-0065-02 |

The functions behind the five needs-lab duplicates are byte-identical in r43, r44 and dev-qubes. So the lab tests planned for the r44 items cover Qubes OS 4.3 as well.

The needs-lab count in STATUS is the variant V-033-01. None of the 18 leads is needs-lab on its own.

## For the next steps

- **V-033-01.** Upstream commit 4f14d97a62, first tagged in 4.22.0-rc1, saturates the local APIC count. qubes-vmm-xen release4.3 (4.19.6-9) doesn't carry it. A lab run should check what a far single-shot timer does on a host without the TSC-deadline timer. If it shows an effect, the Qubes OS 4.3 fix is a backport of that commit. XF43-0011-01's text named this branch, but XV-028 closed that lead as a duplicate of the mailed report, which covers only the TSC-deadline branch.
- **X43-0065-03.** device_qemu_timeout() opens a xenstore transaction and then reads and writes outside it. Only QEMU-backed devices of a paused or dying domain reach it, and Qubes creates none of them. It is not a security issue, so it stays in this lane's records.
- **X43-0062-01 and X43-0062-02.** Qubes' own console service, admin.vm.Console, connects to the pty with socat and never runs the xl console client. Both console-client defects therefore matter only when someone in dom0 runs `xl console`.

## Clean-row sample

I sampled 25 clean rows: three from each of eight lanes, the single row of XF43-0061, and none from XF43-0060, which has no clean rows (4 not-built, 4 unreachable). I agree with all 25 (SPOTCHECK.tsv). Five of my notes point to the lead that owns a problem near the sampled function. One notes a small dom0-only leak on an error path of libxl__device_list(), which isn't a lead.

## Ledger checks

ledger_check.py passes on all ten ledgers, and the copies I checked are byte-identical to the lab host files. Every LEDGER.times has one line per function. In each lane with more than one function, the lines are written in batches over 3.3 to 10.6 minutes of a 9 to 23 minute session, so no ledger was written in one go (ledger-check.txt). REDO.tsv has only its header.

## Models

| Step | Model |
|---|---|
| Findings of XF43-0057 to XF43-0066 | ai-gateway/gemini/gemini-4-neon (all 447 assistant messages in the ten finder transcripts) |
| Lead verification, earlier-report checks, variant searches and triage, spot checks, ledger checks | anthropic/claude-opus-5-5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | anthropic/claude-opus-5-5 |
| Ranking of variant search hits | Qwen/Qwen3-Embedding-0.6B inside xenidx.py (an embedding model, no review) |

This lane ran on anthropic/claude-opus-5-5 only. Its transcript (session 01a29745) holds 82 assistant messages up to the writing of this file, all from that model. Three earlier turns hit a provider safety stop during lead verification and were retried on claude-opus-5-5. No refusal-fallback model answered, and Fable was unavailable at the start (family.note). So the second review comes from another model family than the finders.

No fix code or test code was written. The only scripts are the search helpers in variants/.

## Files

- VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md and STATUS.
- ledger-check.txt, with the gate output and the LEDGER.times table, and spotcheck-sample.txt, with the sample and the command that drew it.
- variants/, with the 54 raw xenidx outputs, the commands, the merged hit list and the two scan scripts.
- No proof-for-publish folder and no queue item: this lane prepares nothing to send out.
