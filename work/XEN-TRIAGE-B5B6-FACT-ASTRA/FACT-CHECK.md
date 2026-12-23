# B5 and B6 record check

All 19 rows have a matching Markdown entry. Fifteen have a citation, portability or evidence-label correction below. The other four have no discrepancy in the metadata checked. None has a full `EXACT` verdict.

This is a partial check. `bounds` means the parsed line numbers fit the named files, not that the lines contain the claimed symbols. `labels` means the release identifiers agree with the local manifests, not that a defect affects either release. `gap` means the sheet lacks a corresponding locator. I did not validate vulnerability sites, function semantics, introducing commits, affected releases or technical equivalence between findings. I did not run tests or clear any submission.

`of` points to an existing record. `from` means another record names this row as its target. The four `of` rows are the duplicates counted in the batch summaries. Related records, reverse links and a shared sheet alone do not add to that count. A dash means no additional record identified in the checks described here, not a claim of novelty.

| batch | lead | source_lines_ok | r44_r43_ok | duplicate_hits | facts_corrections |
|---|---|---|---|---|---|
| B5 | X44-0179-01 | bounds | labels | sibling X44-0137-01 | Repair the table at line 19. |
| B5 | X44-0180-01 | bounds | gap | from X43-0055-01 | Missing r43 locators and absent header. |
| B5 | X44-0180-02 | bounds | gap | related B4, not a duplicate | Two r43 locators missing. |
| B5 | X44-0190-02 | bounds | gap | from X44-0259-01, X43-0084-01, X44-0325-01, X43-0104-01 | Three r43 locators missing; qualify build and log references. |
| B5 | V-020-01 | bounds | gap | from X44-0277-01 | One r43 locator missing; distinguish log references from files. |
| B5 | V-022-01 | bounds | labels | related 08-LOW §4 | No metadata correction found. |
| B5 | V-023-01 | bounds | labels | of 08-LOW §5; from X43-0065-01, X44-0217R-01 | Qualify the advisory link and expand the proof path. |
| B5 | V-024-01 | bounds | gap | of X44-0243-02 | Identify the XL-030 stand-in in the shared sheet. |
| B5 | X44-0243-02 | bounds | gap | from V-024-01 | Separate the lab setups and supply missing r43 references. |
| B5 | V-026-01 | bounds | gap | variant V-026S-01 | One r43 locator missing; distinguish the two lab records. |
| B6 | X44-0005-01 | bounds | labels | merged with V-001C-03 | Fix path and identify XL-050 separately. |
| B6 | X44-0005-04 | bounds | labels | from X44-0337-01 | Fix path. |
| B6 | X44-0005-05 | bounds | labels | B1 cross-reference X44-0159-01 | No metadata correction found. |
| B6 | V-001C-03 | bounds | labels | from V-001B-03 | Fix path and qualify the XL-044 inventory. |
| B6 | X44-0030-02 | bounds | labels | - | Fix paths and narrow the identity claim. |
| B6 | X44-0034-01 | bounds | labels | related X44-0050-02, X44-0053R-01 | Fix path, narrow identity claim and preserve the denominator. |
| B6 | X44-0137-02 | bounds | labels | of X44-0134-01 | Replace stale B4 references and correct the batch introduction. |
| B6 | X44-0144-04 | bounds | labels | - | No metadata correction found. |
| B6 | X44-0146-02 | bounds | labels | of X44-0011-02 | No metadata correction found. |

## How to read the references

Paths below start at `<lanes>/tracker-push/work/` unless stated otherwise. B5 is `XEN-WAVE-TRIAGE-B5-NEON`; B6 is `XEN-WAVE-TRIAGE-B6-20261222`. Sheet numbers refer to `FACTS-<lead>.md` or the named shared sheet. Lab numbers refer to the archived `XL-*/LAB.md`. `XV-*:N` means `XV-*/VERIFY.md` line N. Line numbers are one-based.

The absolute B6 `facts_path` prefix `<lab>/runs/completion-20261212/` does not resolve to the cited sheets on this host. In B6 `TRIAGE.tsv` lines 2, 3, 5, 6 and 7 use the existing sheet basename relative to the batch directory. Line 8 needs the revised B4 path below. This is a local portability issue, not evidence that a file never existed elsewhere.

## B5

**X44-0179-01.** Sheet line 19 contains two unescaped vertical bars inside a code span. Escape both for the Markdown table. Otherwise the row has eight cells under six headings. Lines 66–67 match the debug IDs in XL-024:34,38, not the separate release entry at :15. The TSV already names X44-0137-01 as a sibling.

**X44-0180-01.** Sheet lines 21–22 say “same logic” without r43 locations. The header named on line 22 is absent at that path in r43. Mark that citation unresolved rather than implying the path exists there. XL-024:134,138,142 match the three IDs; :227 and sheet :65 describe lab assistance. XV-032:15 and XV-032S:15 give the same reverse link, not two copies.

**X44-0180-02.** Sheet lines 23–24 give no r43 locations. Mark both uncited for that tree. The IDs at :67–68 match XL-024:240,244. The B4-FIX-ASTRA `TRIAGE.tsv` entry at :7 distinguishes this row from X44-0343-01. The tracker document cited in B5 `TRIAGE.md:64` exists at `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md:223` relative to the tracker root.

**X44-0190-02.** Sheet lines 23–25 omit r43 locators. Label :66 as an instrumented debug run and cite XL-025:24, which mentions a rebuild. Do not assume the identifier before the rebuild identifies the final image. Both logs at :83 are named in XL-025 but absent locally. Reverse links: XV-035:26, XV-040:24, XV-043:1 and XV-048:4.

**V-020-01.** Sheet line 23 omits an r43 locator. Line 82 names five logs after brace expansion. XL-025 names them, but the local copies do not contain them. Cite XL-025:147–148 for the release IDs. Keep the r43 control separate from the r44 run. XV-037:3 names this record as the target of X44-0277-01.

**V-022-01.** No metadata correction found. `facts_path` is intentionally `-`. XL-026 distinguishes the nested test and the separate package observation. The advisory’s item 4, the audit notes at :144–150 and `docs/submissions.md:354` are different record titles. Patch 1004 appears in both packaging manifests.

**V-023-01.** B5 `TRIAGE.md:29,112,120` should distinguish the prior record from its conclusion. The tracker’s `08-LOW-xen-hypervisor-and-toolstack-fixes.md:47–49` says “Does not happen as described”. Cite the separate `verification/adversarial-review/second-pass/k7-gemini.md:69–71,119` and expand the short proof path to `verification/adversarial-review/second-pass/patch-evidence/qubes-vmm-xen-r4.3/summary.md`. The same patch basename has numbers 0605 and 0606 respectively. XV-033:10 and XV-R03:4 refer back to this row. B12 `TRIAGE.tsv:4` treats X44-0218-02 separately.

**V-024-01.** The link to `FACTS-X44-0243-02.md` is intentional. Add the stand-in and harness qualification from XL-030:242 to the XL-030 evidence at :71. Do not attribute the separate XL-032 setup to this row. The shared r43 citation gaps below apply here too.

**X44-0243-02.** Sheet lines 21–22 lack r43 locators. At :67 identify the emulated hardware noted in XL-032:31. The two identifiers at :71 match XL-030:35,39. The first also matches XL-032:37, not the separate build at :50. Count the V-024-01 pair once. B8 `TRIAGE.tsv:5` describes a related record, not a second copy of the pair.

**V-026-01.** Sheet line 21 lacks an r43 locator. At :84, the four log names occur in XL-034 but the files are absent locally. The four identifiers at :65–66 match XL-034:24–29,141. XL-033B at :83 pertains to the sibling, not another run for this row. `XV-026S/VARIANTS.md:32` links the variant through `XV-R03/VARIANTS.md`; B8 `TRIAGE.tsv:7` separates the sibling.

## B6

**X44-0005-01.** Use `FACTS-V-001C-03.md` in TSV line 2. `SUMMARY.md:31` names XL-044 but omits XL-050. Attribute this row’s evidence to XL-050 as the sheet does at :60,77,123. The five boots at :69–72 belong to XL-044, not XL-050. The six XL-050 logs are named in the report, not present locally.

**X44-0005-04.** Use `FACTS-X44-0005-04.md` in TSV line 3. The ID at :60 matches XL-052:7,32. Keep the two boot configurations separate. The r43 column gives a version but no packaging prefix. XV-044:2 records X44-0337-01 as the copy.

**X44-0005-05.** No metadata correction found. The row has no lab or standalone sheet. `XEN-WAVE-TRIAGE-B1-FIX-ASTRA/TRIAGE.tsv:6` links X44-0159-01 to V-001B-01 and mentions this ID as a variant. That is not an instruction to count the B6 row as a duplicate of B1.

**V-001C-03.** Use `FACTS-V-001C-03.md` in TSV line 5. At sheet :123 prefix both abbreviated run names with `logs/`. The five XL-044 logs and the cited C file are listed in `XL-044/SHA256SUMS`, but absent from the local copies. The three prefixes at :70–72 match XL-044:22,28,30. B10 `TRIAGE.tsv:5` marks V-001B-03 as the duplicate, not this row.

**X44-0030-02.** Use `FACTS-X44-0030-02.md` in TSV line 6. At sheet :107 use tracker-relative `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md:224`. The absolute tracker root is unavailable here. Narrow “identical” in the TSV, `SUMMARY.md:30` and sheet :69: none of the four TSV-listed files is byte-identical across archives. XL-005:4,16,42 describes the r44 run. The log at :106 is named, not present locally.

**X44-0034-01.** Use `FACTS-X44-0034-01.md` in TSV line 7. Only one of the five TSV-listed files is byte-identical. Narrow the wording in the TSV, `SUMMARY.md:32`, `TRIAGE.md:123` and sheet :65,81. XL-005:97–100 records four attempts, three positive and one without an observation in the allotted time. Sheet :55 already distinguishes them. The four logs at :100 are absent locally. XV-R01:11 marks X44-0053R-01 as a copy of X44-0050-02, not directly of this ID.

**X44-0137-02.** In TSV line 8 update the duplicate, route and sheet references. Use `../XEN-WAVE-TRIAGE-B4-FIX-ASTRA/FACTS-X44-0134-01.md` and that directory’s `TRIAGE.tsv:2`. Update `TRIAGE.md:38,131,134` too. The first B4 review agreed on this item but requested batch changes; `XEN-WAVE-TRIAGE-B4-REV2-20261222/STATUS` identifies the revised batch. At `TRIAGE.md:3` say eight rows have lab records, not eight reproductions. `SUMMARY.md:36` and `TRIAGE.md:133` say the requested test did not run. XV-015:5 and the December notes :160–165 corroborate the record link.

**X44-0144-04.** No metadata correction found. The dash in `facts_path` agrees with the inventory. XL-021B is the named lab. The row distinguishes its test settings from the separate configuration checks. No duplicate target was identified in the records checked.

**X44-0146-02.** No metadata correction found. XV-016:2 and `XEN-WAVE-TRIAGE-B2-20261221/TRIAGE.tsv:2` identify X44-0011-02. Look up that older ID in `XEN-WAVE-TRIAGE-B2-CL-20261221/FINAL.tsv:2` and XL-003:1. The December notes :28–46 cover it. XL-053:11 gives the separate release and debug counts for this row.
