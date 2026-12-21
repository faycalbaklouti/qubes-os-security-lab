# XV-R01 summary

This lane gave a second review, from another model family, to the 19 leads of the redo lanes XF44-0044-R, XF44-0045-R, XF44-0053-R and XF44-0147-R (Xen chunks X44-0044, X44-0045, X44-0053 and X44-0147). It also ran the variant search, the clean-row sample and the ledger checks. I ran no tests and wrote no test code.

## Verdicts

| Verdict | Count | Leads |
|---|---|---|
| needs-lab | 3 | X44-0147R-02, X44-0147R-04, X44-0147R-06 |
| code-note | 3 | X44-0044R-01, X44-0045R-01, X44-0045R-03 |
| refuted | 2 | X44-0045R-02, X44-0045R-04 |
| duplicate | 11 | X44-0044R-02 to -06, X44-0053R-01, X44-0147R-01, -03, -05, -07, -08 |
| confirmed-source | 0 | |

The three needs-lab leads are all in the MSI code, and a compromised stub domain reaches each of them:

- X44-0147R-02: the MSI map path adds and frees descriptors on `pdev->msi_list` under `d->pci_lock`, while config-space writes and the MSI restore walk the list and write into its entries under `pcidevs_lock()`. A stub domain can drive both sides at once, so Xen can walk or write freed memory.
- X44-0147R-04: with memory decoding off, Xen relies on a MASKALL bit the guest set itself and can clear again, so a vector Xen reported as masked or freed can fire. Whether a guest or stub domain can turn decoding off is the first thing a test has to settle.
- X44-0147R-06: enabling MSI-X while MSI is in use leaves both descriptors on the list. The next MSI restore (for example after S3 resume) then writes the MSI control value into the MSI-X control register, and with decoding off it reaches a BUG().

Two of the duplicates repeat leads that earlier lanes judged needs-lab: X44-0053R-01 (X44-0050-02, XV-006) and X44-0147R-05 (X44-0147-04, XV-016). Two of them add a point to existing tracker items. For advisory 87-LOW (X44-0147R-01): the use count wraps, and a compromised device model can do this without an MSI capability. For EXP-U39-04 (X44-0147R-03): the unbind path, which skips the `-EBUSY` the shipped-build runs hit on bind, was never run live.

I disagree with one earlier verdict. XV-005 recorded the missing CPL check in the CLGI handler as code-note V-005-02 and said it hadn't checked the hardware ordering. I refuted it as X44-0045R-02, because the processor raises the CPL #GP before the instruction intercept, the rule Xen's other SVM instruction handlers rely on.

Variants: 51 `xenidx.py` runs (one `similar` and two `query` runs for each of the 17 leads I didn't refute) gave one new location, V-R01-01 (`pdev_dump_msi()`, the same lock mismatch, reachable only through a dom0 debug key): code-note.

## Sample of clean rows

Each lane's clean rows were drawn with `awk -F'\t' 'NR>1 && $7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes R01)`.

| Lane | Clean rows | Sampled | Agree |
|---|---|---|---|
| XF44-0044-R | 23 | 3 | 3 |
| XF44-0045-R | 0 (2 lead, 1 unreachable) | 0 | none to sample |
| XF44-0053-R | 43 | 3 | 3 |
| XF44-0147-R | 29 | 3 | 3 |

All 9 sampled rows hold up; SPOTCHECK.tsv has the reasons.

## Ledger checks

`ledger_check.py` passes for all four ledgers (`OK` with 30, 3, 46 and 46 rows, exit 0). Each LEDGER.times has one line per ledger row:

| Lane | Rows | Distinct times | Most rows at one time | Span | Session (started.at to ended.at) |
|---|---|---|---|---|---|
| XF44-0044-R | 30 | 30 | 1 | 08:21:10-08:37:29 (16.3 min) | 08:16:10-08:49:13 |
| XF44-0045-R | 3 | 3 | 1 | 08:34:14-08:38:07 (3.9 min) | 08:16:14-08:45:17 |
| XF44-0053-R | 46 | 8 | 9 | 08:20:05-08:30:11 (10.1 min) | 08:16:18-08:35:36 |
| XF44-0147-R | 46 | 21 | 6 | 08:24:17-08:40:11 (15.9 min) | 08:16:22-08:55:55 |

None was written in one go. XF44-0053-R wrote its rows in 8 batches in file order, spread over half its session, and its sampled rows held up. XF44-0045-R's short span covers its 3 functions at three separate times, the same case XV-005 accepted for first-wave XF44-0045. So REDO.tsv has only its header.

## Files

In R/XV-R01/ on aws: VERIFY.md (verdict lines first), VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, NOTES.md, xenidx/ (RUNS.tsv and the 51 run outputs), STATUS. There are no proof-for-publish folders, and nothing was queued.

## Models

| Step | Model |
|---|---|
| Lead verification (19 leads), earlier-report and dev-qubes checks | anthropic/claude-opus-5-5 |
| Variant search (51 xenidx runs and the hit review) | anthropic/claude-opus-5-5 |
| Clean-row sample, ledger_check and LEDGER.times audit | anthropic/claude-opus-5-5 |
| These notes | anthropic/claude-opus-5-5 |

My transcript (out.jsonl) had 145 assistant messages when I wrote this summary, all from provider `anthropic`, model `claude-opus-5-5`. No refusal-fallback model answered any part. The reviewed lanes ran only on ai-gateway `gemini/gemini-4-neon`, so this review comes from another model family.
