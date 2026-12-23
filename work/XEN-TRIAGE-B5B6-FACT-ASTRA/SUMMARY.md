# B5 and B6: record verification

I checked the metadata of all 19 rows. Fifteen need a reference or evidence-label correction. Four had no metadata discrepancy. None is marked `EXACT`: I did not validate potential Xen vulnerabilities against source code or determine which releases are affected.

| Batch | Rows | Local sheets | Corrections | No metadata discrepancy | Duplicate rows |
|---|---:|---:|---:|---:|---:|
| B5 | 10 | 7 | 9 | 1 | 2 |
| B6 | 9 | 4 | 6 | 3 | 2 |
| Total | 19 | 11 | 15 | 4 | 4 |

Duplicate rows overlap the other columns. The count follows the records' own direction, not every mention of an ID. B5 counts V-023-01 and V-024-01. B6 counts X44-0137-02 and X44-0146-02. B6 treats X44-0005-01 as a merged sibling, not an earlier-batch duplicate.

## Count and reference corrections

- B5 `TRIAGE.md:16` says “all 21 cited files”. The TSV tree column names 17 distinct files, the fact tables name 25, and their union is 27. Specify the subset searched rather than calling 21 the complete set.
- B6 `TRIAGE.md:27` lists 19 files. The TSV tree column names 22, the fact tables name 22, and their union is 28. The 19-item list includes `hvm/rtc.c` but omits the TSV's `apic.c`, `hvm/irq.c`, `xstate.c` and `passthrough/pci.c`. Describe the 19 as the listed subset. Neither inventory proves what earlier reviewers searched.
- B6 `TRIAGE.md:3` conflates eight rows with lab records and eight completed reproductions. Its own line 133 and `SUMMARY.md:36` document the exception. The original B4 reference in TSV line 8 also predates `B4-FIX-ASTRA` and `B4-REV2`.
- All six nonempty B6 sheet paths use an absolute root unavailable here. Five resolve to local B6 sheets and the sixth should reference the revised B4 sheet. The other five rows without a sheet across both batches use `-` intentionally.

## What reconciles

Both input TSVs have 11 columns. All 19 distinct IDs occur in their batch's `TRIAGE.md` and `SUMMARY.md`. B5 has eight local sheet references to seven files. B6 has five local references to four files, plus one B4 reference. All 11 sheets are accounted for.

B5's priority counts are 3, 2 and 5 for `sec:low`, `bug:mid` and `bug:low`. Its two `bug:mid` rows share one record. B6 has one `sec:mid`, two `sec:low`, one `bug:mid`, four `bug:low` and one conditional row. Its two `sec:low` rows share one record. The route totals reconcile when merged reports count once and subsets are not added again.

The archive changesets match the two `xenwave/meta/*/manifest.json` files. The r44 manifest says Xen 4.22.0-1, packaging revision `9b0525df4bcc`, 64 patches. The r43 manifest says Xen 4.19.6-9, `60777e871b5a`, 84 patches. These are not the upstream archive commit IDs. The stated packaging prefixes match wherever supplied.

The check found no out-of-file ranges among the parsed numeric references in the TSV tree columns and the fact tables. This is not symbol verification. Six B5 sheets use “same logic” in 11 r43 cells without a locator. This affects seven rows because two share a sheet.

The lab reports contain all 18 full build-ID entries copied into the sheets and the three abbreviated IDs in the shared B6 sheet. These are text matches, not binary verification. Some named raw files are absent locally. See `FACT-CHECK.md` for the distinction between a local file, a manifest entry and a report reference.

## Search scope and limits

I compared IDs, stated aliases, titles, file references and explicit duplicate labels in `xenwave/earlier-reviews.tsv`, `docs/submissions.md`, both `docs/audits/xen-per-file-2026-12*.md` files and the tracker work records. The earlier-review index has 3,674 data rows and no direct match for the batch IDs or the checked aliases. Shared source filenames alone do not establish duplication. The December audit index at lines 93 and 95 lists V-001B-03 and V-026-01 as verification entries, not new reports.

The checks do not establish technical equivalence, novelty, exact vulnerable lines, function behavior, introducing commits or release impact. No live testing, upstream decision or posting took place. Only the four deliverables in this lane were written.
