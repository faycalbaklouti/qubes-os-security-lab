# XV-045 summary

skills loaded: none, 2026-12-21T08:55Z. This lane writes internal lane notes only: no patch, commit message, submitted text, tracker note or proof README.

I checked the 20 leads written by the ten reviewer lanes XF44-0344, -0345, -0346, -0348, -0349, -0350, -0351, -0352, -0353 and -0354; XF44-0345 and XF44-0354 have none. For each lead I read the code in r44, its callers and the checks before it, compared the dev-qubes code and r43, and searched `xsa-history.tsv`, the tracker and the earlier lane records. Then I ran the similar-code search, re-reviewed sampled ledger rows and re-ran the ledger checks.

Every one of these chunks is BOOT code, and no lead is something a qube can trigger under Qubes defaults. 19 of the 20 are real defects in the code. They are reached from boot-time inputs (the dom0 kernel image, EFI firmware data, the EFI config), from dom0 (S3 under tboot, MCFG reservation, CPU and memory hot-add), or from a dom0 utility (`readnotes`). The one lead with guest reach, X44-0344-01, is a speculation-hardening gap whose loaded value only feeds a compare. X44-0351-01 is refuted: no caller can produce the size it would need.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| code-note | 11 | X44-0344-01, X44-0344-02, X44-0344-03, X44-0349-01, X44-0349-02, X44-0350-01, X44-0350-02, X44-0351-02, X44-0352-01, X44-0353-01, X44-0353-02 |
| duplicate | 8 | X44-0344-04 (X44-0369-01), X44-0346-01 (XF44-0290 note), X44-0348-01, -02 and -03 (tracker p1-xen-419 patches 0007, 0009 and 0008), X44-0349-03 (upstream cf76c4b8c79f, in dev-qubes, not in r44), X44-0352-02 (X44-0321-04), X44-0353-03 (tracker s1-xen-boot patch 0009) |
| refuted | 1 | X44-0351-01 |
| needs-lab | 0 | |
| confirmed-source | 0 | |

Every duplicate is also a real defect that would be a code-note on its own. X44-0369-01, the record behind X44-0344-04, has no verifier verdict yet; this lane confirms it in the code.

The one lead with practical weight is X44-0344-02. When Xen was launched through tboot, the S3 integrity walk follows VT-d superpage entries as if they were tables, and keeps the contiguity-marker bits 52-55 in the address. Superpages with nonzero markers are the normal state of dom0's IOMMU tables, so from the code it looks like a fatal page fault on S3 suspend whenever the VT-d hardware has superpages. Qubes' optional Anti Evil Maid boots through tboot and documents S3 under tboot, so AEM users who suspend could hit it. Only dom0 starts S3, so it is a code-note and not a security issue. It is worth a tracker note, and a test on an Intel TXT machine would settle it: expect a fault in `vhash_update()` called from `update_iommu_mac()` on suspend, and a clean suspend with `iommu=no-superpages`.

Corrections to the reviewers' own analysis, none of which changes a class:

- X44-0344-01 was filed as a security lead with a high trigger rating, and two srat.c functions were moved to G. The reach from PV64 stub domains is real, but the only effect is a speculative compare. XF44-0309 had already seen the same index and judged it not exploitable.
- X44-0351-01: the wrap needs a size within about 1 MiB of 2^64, which no caller can pass.
- The reviewers did not find these earlier records: X44-0369-01 (for X44-0344-04), XF44-0290's note (for X44-0346-01), X44-0321-04 (for X44-0352-02) and tracker patch s1-xen-boot/0009 (for X44-0353-03). XF44-0348 did find its tracker patches.

Newer code: QubesOS/xen `dev-qubes` HEAD `119f9b8f47a2` has every lead location unchanged except X44-0349-03, which cf76c4b8c79f fixes. The tracker's stable-4.22 comparison of 15 Dec lists that fix as staging only, so r44 lacks it. r43 has the same code at every lead except X44-0349-03, which came in with 4.22.0.

## Similar code

VARIANTS.md has no new location. I ran 16 `similar` runs and 38 queries, and checked the top 10 of each. The only real hit is the unlzma repeat match at position 0, which reads one byte before the output buffer. It is already X44-0357-03 and tracker patch p1-xen-419/0006. Every other top hit has the missing check, takes no outside value, or is already reported.

## Sampled rows

Only two lanes have rows marked `clean`: XF44-0344 (1) and XF44-0346 (5). I drew samples with `shuf -n 3 --random-source=<(yes 045)`, then 3 more from the remaining clean rows the same way, because every ledger was written in one go:

- XF44-0344: its 1 clean row;
- XF44-0346: 3 clean rows, then its other 2.

For the eight lanes with fewer than 3 clean rows, I re-checked `unreachable` rows drawn the same way, up to 3 rows per lane (XF44-0345 has only 2), to test their reach calls: 25 extra rows. All 31 sampled rows agree with the reviewers. No clean row should have been a lead, and no row misses a guest-supplied value.

## Ledger checks

`ledger_check.py` passes on all ten ledgers (`OK X44-<chunk> rows=<n>`, exit 0).

LEDGER.times has one line per function in every lane, but all ten ledgers were written in one go:

| Lane | Rows | Times in LEDGER.times | Minutes into the session | Session |
|---|---:|---|---:|---|
| XF44-0344 | 40 | 3 distinct, within 52 s (07:56:17-07:57:09Z) | 16.5 | 07:39:49-08:00:07Z |
| XF44-0345 | 2 | 1 (07:46:18Z) | 6.4 | 07:39:52-07:49:26Z |
| XF44-0346 | 21 | 1 (07:54:02Z) | 14.1 | 07:39:56-07:57:14Z |
| XF44-0348 | 8 | 1 (07:49:06Z) | 9.1 | 07:40:00-07:55:03Z |
| XF44-0349 | 41 | 1 (07:48:13Z) | 8.2 | 07:40:04-07:51:22Z |
| XF44-0350 | 6 | 1 (07:51:19Z) | 11.2 | 07:40:08-07:53:56Z |
| XF44-0351 | 6 | 1 (07:50:38Z) | 10.4 | 07:40:12-07:54:00Z |
| XF44-0352 | 15 | 2 distinct, 1 s apart (07:54:10-07:54:11Z) | 8.5 | 07:45:38-07:57:26Z |
| XF44-0353 | 20 | 1 (07:57:19Z) | 11.6 | 07:45:42-08:00:15Z |
| XF44-0354 | 30 | 1 (07:54:02Z) | 8.3 | 07:45:46-07:56:34Z |

The session times come from each lane's `started.at` and `ended.at` on aws2. Following this lane's brief, the timing goes into the reason column of every sampled row in SPOTCHECK.tsv. A lane goes into REDO.tsv only if one of its sampled rows is wrong, and none is, so REDO.tsv has only its header.

## Model record

| Step | Model (from the transcripts) |
|---|---|
| Lead verification, newer-code and earlier-report checks, similar-code search, spot checks, ledger and timing checks, all files in this lane | anthropic/claude-opus-5-5: all 71 assistant messages in this lane's out.jsonl (counted just before these files were written) come from it, and no refusal fallback answered |
| The ten reviewer lanes being checked | ai-gateway gemini/gemini-4-neon, the only model in every lane's transcript (assistant messages: 0344 34, 0345 23, 0346 24, 0348 23, 0349 18, 0350 27, 0351 23, 0352 16, 0353 23, 0354 15) |

So this check comes from a different model family than every reviewer it checks.

## Hosts and files

The code reading, the index runs and the transcript checks ran on aws2 (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`). The dev-qubes comparison and the tracker and lane searches ran on the lab host (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`), read only. No lab, VM, test or build was started.

Files in this lane dir:

- VERIFY.md, VARIANTS.md, SPOTCHECK.tsv and REDO.tsv;
- `xenidx/`: the 54 index outputs, the script that ran them and the top-10 summary;
- `evidence/`: the dev-qubes diff, the file hashes, the earlier-record searches, the sampling script and picks, the ledger timing and model counts, and the helper scripts.

Nothing was queued, and there is nothing to publish.
