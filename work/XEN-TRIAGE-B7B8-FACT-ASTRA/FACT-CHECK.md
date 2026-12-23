# Xen B7 and B8: record and citation check

Three of 16 rows are exact within the checks below. Thirteen need at least one correction or missing cross-reference. One row already points to an earlier batch. Its duplicate designation is correct, so it also counts as exact.

| batch | lead | source_lines_ok | r44_r43_ok | duplicate_hits | facts_corrections |
|---|---|---|---|---|---|
| B7 | X44-0147R-02 | no | no | Related: V-R01-01 | r43 offsets, array notation, staging symbol, patch origin |
| B7 | X44-0147R-04 | yes | yes | Related: V-016-02 | EXACT |
| B7 | X44-0147R-06 | yes | yes | Related: RECHECK 12 | Incomplete historical subject |
| B7 | X44-0275-01 | yes | yes | Separate: V-037-01 | EXACT |
| B7 | V-033-01 | yes | yes | Separate: RECHECK 9 | Wrong 4.20 backport and release shorthand |
| B7 | X43-0013-01 | yes | yes | Earlier build-option proof | Stable source offsets, patch scope, timing |
| B7 | X43-0020-01 | no | no | X44-0038-01, X44-0108-01, X43-0043-01 | First tag, per-tree references, missing alias |
| B7 | X43-0112-01 | yes | yes | Duplicate of X44-0343-01 | EXACT |
| B8 | X44-0226-02 | no | no | X44-0229-02, X43-0072-02 | Timeout spans and missing alias |
| B8 | X44-0226-04 | no | no | X43-0064-05, X43-0072-05 | Helper name, ranges, runs vs cycles, aliases |
| B8 | X44-0229-01 | yes | no | X44-0213-01 | Branch offsets and file identity, units, elapsed time |
| B8 | X44-0231-01 | yes | no | Partial: X44-0243-02, X44-0236-01 | B5 references, file identity, units, elapsed time |
| B8 | X44-0247-01 | yes | yes | X43-0082-01; parallel Q44-G-0080-04 | Qualify support citation and cross-reference the other copy |
| B8 | X44-0249-02 | yes | no | X44-0249R-04; variant V-026-01 | B5 variant reference and file identity |
| B8 | X44-0253-04 | yes | no | X44-0249R-05 | File identity, line label and memory range |
| B8 | X44-0249R-06 | yes | no | Related: V-R03-01 | File identity and memory conversions |

`source_lines_ok` covers the local Xen source citations and symbol names. `r44_r43_ok` covers the release-specific mapping, patch origin and file-identity statements. It does not mean the two files must match. Historical references, arithmetic and duplicate metadata can need corrections even with two yeses. `EXACT` is a record check, not a finding about security impact, exploitability or submission readiness.

`F` means the row's `FACTS-<lead>.md`, `T` means `TRIAGE.md`, `D` means `TRIAGE.tsv` including the header, and `S` means `SUMMARY.md`. Paths to earlier records are relative to `tracker-push/work/`. A range covering an excerpt need not cover the whole function. A range attributed to one function that spills into a different one is flagged.

## B7

### X44-0147R-02

D2 and F23: r43 `msi.c:1312` is blank. The second reference is 1313, and the assignment spans 1331-1332, not 1330-1331. F25: the two subscripts differ. The first is `irq` and the second is `entry[++i].irq` on both trees. F18: staging uses `xsm_pirq_mapping`, not the release symbol `xsm_map_domain_pirq`. F24 and T61: the two case blocks end at 590 on r44 and 557 on r43, before the next case at 592/559. The staging pair ends at 602. D2 and F28: `libxl_pci.c:1427` is Qubes patch **0617**, not upstream Xen 4.22. The r43 equivalent is patch **0619** at 1522. Neither upstream release blob contains that setting. `XV-R01/VARIANTS.md:5-6` records a separate code note. Advisory 85 concerns a different reader.

### X44-0147R-04

EXACT. The cited r44 and r43 excerpts match the labels. Both cited commits first occur in `RELEASE-4.6.0`. `XV-R01/VERIFY.md:15-18` distinguishes this row from the two adjacent redo duplicates. B4's `V-016-02` is a separate record. `XL-055/LAB.md:107,119-122` supports the three-run count. No separate sheet is expected.

### X44-0147R-06

F7 quotes the 17 December subject without its final ` [sec:low]`. Restore the suffix if quoting it verbatim, or mark the citation as abbreviated. `XEN-RECHECK-20261221/RECHECK.md:288-292` and `EXP-U39-XEN-FABLE/PLAN.md` give the complete subject. Item 12 concerns the opposite direction, not a second record of this lead. The local line pairs, `372900faf8` and the separate three-run debug and release totals agree.

### X44-0275-01

EXACT. F18 correctly changes files between releases. The other local pairs agree, including the differently named handlers. The r43 patch map assigns the cited unrelated changes to 0513 and 0514. `XL-040/SUMMARY.md:7-8` gives 3 + 1 + 3 + 1 + 3 + 3 = 14. The extra run is for `V-037-01`, not a fifteenth run here.

### V-033-01

D6, T23/40/45/106 and S38: `d5c70a51bf` is the 4.20 backport of `4f14d97a62`. `207e11f04f` is a later constraints correction whose `Fixes` line names `d5c70a51bf`. Do not attribute the original subject to the follow-up. The first containing release tags are 4.20.4, 4.21.2 (`76b359a878`) and 4.22.0, not every release starting at 4.20. The r44/r43 line references stand. `XEN-RECHECK-20261221/RECHECK.md:240-245` is a different timer record. No sheet is expected.

### X43-0013-01

F18: `xen/common/Kconfig:292-294` is the local r43 range. The corresponding stable 4.19, 4.20 and 4.21 stanzas start at 291, 297 and 373, with the quoted `bool` at 292, 298 and 374. F21/26: `memory.c:436` is correct locally, but “same” is not a shared line number. The stable references are 415, 417 and 419 respectively. Patch 0507 overlaps the broader r43 excerpt at 437 and 442-449, not the statement at 436. T118 and F63 combine two timing bounds. Use the split in D7, F42/56 and `XL-035/SUMMARY.md:6-7`: three runs at ≤1.0 s and the separate fourth run at ≤1.5 s. The older build-option proof exists and is not a duplicate of this record.

### X43-0020-01

D8, T42 and F25/48: both `0f2dae9006` and `be1ff5e8f0` are already in `RELEASE-4.2.0`, not first in 4.2.2. Tag ancestry dates the code, not the first affected release. F19: `dm.c` ends this function at 300 on r44 but 299 on r43 and stable-4.19. F32: `p2m-pt.c:874,901` is r43 only; r44 is 873,900. F23/37: label 1269-1274 as r44; the corresponding r43 excerpt is 1267-1272. Add `X43-0043-01` to the aliases in D8, T25, S and F's internal notes (`XV-031/VERIFY.md:17`). `XV-029/VERIFY.md:6` already groups the two r44 records. Their reciprocal duplicate labels are not two extra findings.

### X43-0112-01

EXACT. `XEN-WAVE-TRIAGE-B4-FIX-ASTRA/TRIAGE.tsv:7` and its `FACTS-X44-0343-01.md:112` explicitly identify this r43 copy. The abbreviated T26 path expands to the folder named in T131-133. The B4 sheet at 58/73 predates `XL-043/LAB.md:27`. B7 distinguishes the three release and one debug QMP boots from the three probe boots. No new B7 sheet or second count.

## B8

For the file comparisons below, the snapshots are staging `779c0514aa`, stable-4.22 `59e7e39179` and stable-4.19 `f671f965a5`. “Paired” means r44 matches staging and stable-4.22, while r43 matches stable-4.19. It does **not** mean a single blob across all five snapshots. The memory calculations use 1,024 of the recorded Linux kB per MiB. Decimal node byte totals are a separate measure.

### X44-0226-02

F22: `suspend_common_wait_guest_timeout()` spans 453-468 on r44 and 460-475 on r43. The printed final lines 470/477 start the next function. The upstream spans are 354-364 for staging and stable-4.22 and 361-371 for stable-4.19, not 365-382 and 372-389. F24: 0611/0613 and 0612/0614 touch the timeout excerpt, though not the 297-308/304-315 excerpt. Add `X43-0072-02` (`XV-034/VERIFY.md:15`) alongside `X44-0229-02` (`XV-024/VERIFY.md:12`) in D2, T25, S16 and F109.

### X44-0226-04

F18: the full `xg_suspend.c` function ends at 202, not the return at 201. Its lock path uses `XEN_RUN_DIR` at 24; the lab shows `/run/xen`, not a literal `/var/run/xen` in that source. F19: the local helper is `libxl__domain_suspend_init_inner`, not `init_inner`. F22: upstream `libxl_domain_suspend_only` is 551-576 with init at 568 on staging/4.22 and 549-574 with init at 566 on 4.19. Keep the local numbers. F33: 389 is staging/4.22; stable-4.19 is 396. D3 and T46: three **runs** per part on r44, five and ten cycles per run respectively, one run per part on r43 (F75/78). Add `X43-0064-05` and `X43-0072-05` (`XV-033/VERIFY.md:9`, `XV-034/VERIFY.md:18`). `V-024-02` and the configuration copy in B1 are separate.

### X44-0229-01

F21: the local excerpts are correct. The upstream function is 767-797 on staging/4.22 and 765-795 on 4.19, with the cited call at 792/790. The local ranges include Qubes patches 0613/0614 and 0615/0616 respectively. F25 and T52: `libxl_event.c` matches across all five. `libxl_internal.c` is paired, although lines 45-74 match across releases. D4, T59 and F60/96: 83,684 kB is 81.72 MiB, 41,496 kB is 40.52 MiB, and 9,200-9,548 kB is 8.98-9.32 MiB. F70-75 has the raw values. The 19.240-19.417 s values are elapsed times, 9.240-9.417 s past the deadline. `XV-022/SUMMARY.md:42` confirms `X44-0213-01` is the same record.

### X44-0231-01

D5 and T64/73: `V-024-01` is already merged into `X44-0243-02` in `XEN-WAVE-TRIAGE-B5-NEON/TRIAGE.tsv:9-10`. Cross-reference the partial overlap with `X44-0236-01` and its duplicate `X44-0243-03` (`XV-025/VERIFY.md:1,26,50,305`). Do not collapse the entire row into B5. T65: both files are paired, not identical across branches. D5 and T70: 23,264-23,532 kB is 22.72-22.98 MiB (`XL-029B/LAB.md:437-439`). The combined 22.246-23.960 s at line 372 is elapsed time, 12.246-13.960 s past the deadline. No sheet is expected.

### X44-0247-01

D6 and T84: qualify `SUPPORT.md:265-266` as r44 only. The r43 lines start the C xenstored section. The r43 Linux stubdomain section is 257-261 and does not contain the quoted sentence. The two local C files do match byte for byte. Retain `X43-0082-01` (`XV-035/VERIFY.md:15`) and cross-reference the parallel helper record `QUBES-WAVE-20261222/finders/QF-Q44-G-0080/FINDINGS.md:220` (`Q44-G-0080-04`). It is another repository, not another Xen triage row. No sheet is expected.

### X44-0249-02

F23 and T91: `core.c` and `transaction.c` are paired. The cited excerpts match, not the entire files across releases. D7, T90, S16/34 and F113: the related `V-026S-01` already has a B5 record as `V-026-01` (`XEN-WAVE-TRIAGE-B5-NEON/TRIAGE.tsv:11`, `XV-026S/VARIANTS.md:32`). It is not another copy of this row. `XV-R03/VERIFY.md:11` identifies `X44-0249R-04` as the actual redo duplicate. The two sets of three runs in `XL-033B` agree.

### X44-0253-04

F25 and T104: the three xenstored files are paired. Even the two `delnode_sub` excerpts differ at r44 1695/1715/1716 versus r43 1688/1708/1709. T101's 1884 labels the branch, not the call. Label that distinction or use 1888 as in D8, T104 and F21. F80: replace the combined memory range with the two measures below. `XV-R03/VERIFY.md:12` confirms the redo `X44-0249R-05`. `X44-0249R-06` shares evidence but is not the same record.

### X44-0249R-06

F23 and T117: `core.c` and `transaction.c` are paired. D9, T122 and F43/58/69/72: `XL-045/LAB.md:218-220,225-227` gives six paired measurements. `VmRSS` increases by 1,960-2,732 kB (1.91-2.67 MiB), `RssAnon` by 1,956-2,520 kB (1.91-2.46 MiB), not 2.0-2.5 MiB for both. Use the raw pre/post ranges below. The three variations share a fourth r44 boot; they are not three more boots. `XV-R03/VARIANTS.md:5-6` lists `V-R03-01` separately.

| F row | VmRSS pre / post (kB) | RssAnon pre / post (kB) |
|---|---|---|
| 69, r44 | 1,908-2,372 / 4,432-4,476 | 260-752 / 2,704-2,708 |
| 72, r43 | 1,900-2,648 / 4,608-4,632 | 204-768 / 2,724-2,728 |

## Path and duplicate checks

All 12 non-dash `facts_path` values resolve after replacing `<lab>/runs/completion-20261212/` with `<lanes>/tracker-push/work/`. Eleven are batch sheets and one is the B4 record. The original absolute paths are not present on this host. No remote path or raw log was certified from a filename alone.

The local `LAB.md` lead anchors, in TSV order, are B7 `XL-055:30,107,205`, `XL-040:22`, `XL-039:5`, `XL-035:3`, `XL-036:9`, `XL-043:27`; B8 `XL-029B:30,145,246,362`, `XL-033B:20,144,201`, `XL-045:5`. `XL-042`, `XL-026` and `XL-030` are contextual references, not additional batch leads. The earlier `proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/README.md` exists.

The mirror lacks the cited raw logs for `XL-055`, `XL-040`, `XL-035`, `XL-029B` and `XL-033B`. It has the named `XL-036` run directories but not the r43 assembly file, and the `XL-045` boot directories but not the host reference log. Some C and test directories are also absent from the mirror. The lab notes or scripts name these artifacts. This is a verification limit, not evidence that the remote originals are missing.

The duplicate search covered `xenwave/earlier-reviews.tsv`, `docs/submissions.md`, both `docs/audits/xen-per-file-2026-12*.md` files and the rest of `work/`. No verbatim fact-sheet title recurred in the other work files. Shared filenames, repeats of the same ID in evidence, inverse aliases, variants and earlier reports about different operations were not counted as new duplicate rows. The TSV's `duplicate_of` points only from a repeated batch row to its earlier canonical row.
