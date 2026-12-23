# Xen B9–B12 record check

Ten rows checked: two exact, eight needing corrections. Both full duplicate links already appear in B10. B11 also overlaps an earlier record in part.

| batch | lead | source_lines_ok | r44_r43_ok | duplicate_hits | facts_corrections |
|---|---|---|---|---|---|
| B9 | V-001C-01 | no | yes | Canonical for B10 X44-0004-01 | Wrong sibling, unlabelled r44 citation, control and variation scope |
| B10 | X44-0003-02 | no | yes | X43-0002-02 is a wave copy | Distinguish test from assignment; use the r43 stubdom citation |
| B10 | X44-0153-01 | yes | yes | B4 V-016-01 is related only | EXACT |
| B10 | X44-0004-01 | yes | yes | B9 V-001C-01 (merged record) | Wrong sibling and PVH32 scope |
| B10 | V-001B-03 | yes | yes | B6 V-001C-03 (same record) | EXACT |
| B11 | X44-0254-01 | no | yes | V-026-02 (partial) | Quota ranges, journal versus wall time, prior record and count caveat |
| B12 | X44-0216-01 | no | yes | X43-0064-01 is a wave copy | Separate function starts, assignments and upstream offsets |
| B12 | X44-0218-01 | no | yes | X43-0066-01 is a wave copy | Correct the source quotation and counter line |
| B12 | X44-0218-02 | yes | yes | X43-0066-02 is a wave copy; B5 shares evidence | Date the helper name separately from the older code |
| B12 | X44-0219-03 | no | yes | X44-0220-01 already merged within wave | Correct timer spans and distinguish the r43 log from the status assignment |

`source_lines_ok` covers the TSV, sheet and narrative, including quotations and secondary citations. `r44_r43_ok` asks whether the stated presence or absence of the cited code matches the two snapshots. It does not mean both files are identical, that both were tested, or that an impact was verified. `EXACT` means no discrepancy found in the locally checkable record. Duplicate hits count rows assigned to an earlier canonical triage record, not aliases, reciprocal references, shared evidence or overlapping sections.

## Corrections by lead

References to `FACTS` mean the sheet named for that lead. Batch filenames are relative to the supplied directories under `tracker-push/work/`. Other lane references are relative to that same `work/` directory. Paired source numbers are r44 then r43.

### B9 · V-001C-01

Remove `X43-0019-03` from `TRIAGE.tsv:2`, `TRIAGE.md:48`, `SUMMARY.md:16` and `FACTS:159`. `XF43-0019/FINDINGS.md:160` and `XV-029/VERIFY.md:3,51` identify a different record, `X44-0037-03`. Keep `V-001B-04` and `X44-0101-01` (`XV-001B/VARIANTS.md:43`, `XV-011/VERIFY.md:12`). In `FACTS:51` and `TRIAGE.md:56`, `libxl_dm.c:2085` is r44; the 4.3 tree has the assignment at `2329`. Limit PVH32 to r44 in the combined descriptions, especially `FACTS:77,97`. The sheet’s rows 88–90 and `XL-059/LAB.md:28-41` list six r44 and five r43 stock runs, plus one diagnostic run each. `8/8` is the lab’s **combined** control count (`LAB.md:213-225`), not eight r44 runs (`TRIAGE.md:93`) or every one of the 13 runs (`FACTS:91`). The archive does not identify all eight individually.

### B10 · X44-0003-02

In `TRIAGE.tsv:2`, move the `!cr3_page` references from `1550/1454` to `1549/1453` in `xen/arch/x86/domain.c`. The next lines assign `rc`; the ranges in `FACTS:21` cover both. In `FACTS:42` and `TRIAGE.md:54`, cite `libxl_dm.c:2329` for r43 and reserve `2085` for r44. `XV-027/VERIFY.md:13` confirms the r43 alias. `XL-001N/LAB.md:137-138` lists three runs and one cross-check; `XL-058/LAB.md:13` lists three further r44 runs on one boot.

### B10 · X44-0153-01

EXACT. `amd/iommu_cmd.c:57-101` and `amd/iommu_intr.c:474` have the stated anchors in both trees. The differing lines in the first range are `88,98`, both diagnostic arguments. `earlier-reviews.tsv` points to `EXP-U56/covered-clean.md:219`, not a prior finding. B4 `XEN-WAVE-TRIAGE-B4-FIX-ASTRA/TRIAGE.tsv:4` distinguishes the Intel record. `XL-015N/LAB.md:119,176` is the cited lab record. The hold has no fact sheet by design.

### B10 · X44-0004-01

Remove `X43-0019-03` from `FACTS:87` for the B9 reason above. The r43 counterpart here is `X43-0003-01` (`XV-027/VERIFY.md:14`). In `FACTS:50`, assign the `XL-059` PVH32 variation only to r44. Keep `XL-058`’s three fresh boots r44-only (`LAB.md:13,164-171`). This sheet adds evidence to B9 `V-001C-01`; it is not an independent record.

### B10 · V-001B-03

EXACT. `XV-001B/VARIANTS.md:31` and `XV-001C/VARIANTS.md:17` refer to the same site, `xen/common/domctl.c:421/413`. The canonical row is `XEN-WAVE-TRIAGE-B6-20261222/TRIAGE.tsv:5`; its `FACTS-V-001C-03.md` exists. `XL-044/LAB.md:81-85` lists three r44 release boots, one r44 debug boot and one r43 release boot. `XL-058/LAB.md:13,176` is separate. No B10 sheet is missing.

### B11 · X44-0254-01

Add `V-026-02` as a partial overlap for `check_store()` in the duplicate notes (`XV-026/VARIANTS.md:17,70`, `XEN-WAVE-TRIAGE-B5-NEON/FACTS-V-026-01.md:71`). `XL-034/LAB.md:250-252` is not the three-run `XL-034N` measurement. In `FACTS:25`, replace `domain.c:51-110` with `50-96` for r43 and stable-4.19, and `46-92` for stable-4.18. The old 4.18 range misses the node default at `50`. Keep r44 `95-110`. In `TRIAGE.tsv:2`, `TRIAGE.md:85-90,102`, `SUMMARY.md:19` and `FACTS:8,14,46,122`, label `66.36–89.33 ms` and `6.91–11.54x` as journal measurements. The maximum journal, CPU and wall times were **89.334, 89.497 and 93.203 ms**, respectively (`FACTS:66-68`); the elapsed total was not always below 90 ms. `FACTS:46` calls 1,000 an absolute maximum, while `TRIAGE.md:90` notes an exception. Use “configured quota” rather than an unconditional bound. `r43-delta.tsv:35` and the file bytes confirm identical `hashtable.c`, not identical `core.c`.

### B12 · X44-0216-01

In `FACTS:25`, `libxl_create.c:1012/1034` starts the initializer; `1014/1036` assigns `dm_monitor_fd = -1`. Give both or use `1012-1015/1034-1037`. In `FACTS:33` and `TRIAGE.md:61`, label `xen/arch/x86/domain.c:1082` as an upstream reference, not a local release line. The allocation and `-ENOMEM` assignment are `1060,1066` on r44 and `1029,1035` on r43. The cached earlier staging revision has `1082,1088`. `XV-033/VERIFY.md:5` links `X43-0064-01`. The configuration-copy record in `docs/audits/xen-per-file-2026-12-notes.md:96-110` is B1 `X44-0216-03`, not this row.

### B12 · X44-0218-01

In `FACTS:31`, the literal allocation at `libxl_event.c:2438` in both trees is `libxl__zalloc(&ctx->nogc_gc, sizeof(*child))`, not the `NOGC` shorthand. `2441` is the assertion; add `2442` for the increment in `TRIAGE.md:69`. `XV-033/VERIFY.md:13` confirms the r43 alias. All six `XL-027N/logs/x44-0218-{r44,r43}/rss-0218-01-run*.txt` files match `FACTS:65-66`. The separate reported increase of 1,388 kB over 5.55 s and 2,166 events gives about 250 kB/s and 656 bytes/event.

### B12 · X44-0218-02

In `FACTS:38`, describe 4.4.0 as inline guest cleanup, not as the named `check_and_maybe_remove_guest()` helper. `a0eaa86e7537:tools/libxl/libxl.c` has the inline code at `3811`; `536ec5f13c06:tools/libxl/libxl_device.c:1496` names the helper in 4.9.0, as `FACTS:35-36` notes. `FACTS:86` uses the upstream `1079` offset; keep that qualifier. Both patched trees use `1109` as in row 25. `XV-033/VERIFY.md:14` confirms the r43 copy. B5 `XEN-WAVE-TRIAGE-B5-NEON/TRIAGE.tsv:8` explicitly cites this row’s earlier `XL-028` evidence, but `V-023-01` is a different record. Both archived `stock-cycles-summary.txt` files report ten cycles.

### B12 · X44-0219-03

In `FACTS:27`, use `libxl_disk.c:952-954` for r43, not `953-955`. The latter omits the registration call and includes the next error check. The equivalent complete spans are `951-953` on stable-4.19 and `899-901` on stable-4.18 and 4.17; `952/900` names only the callback arguments. In `TRIAGE.tsv:5` and `FACTS:26`, use `896-899` for the r43 rejection: `897` logs the message, `898` assigns `ERROR_INVAL`. Keep the log citation at `FACTS:55` unchanged. `cdrom_insert_timout` is the source spelling. `XV-023/VERIFY.md:18` already merges `X44-0220-01`. The two stubdom callbacks are present in r44, absent from r43.

## Evidence and limits

The local `xenwave/meta/{r44,r43}/manifest.json`, `patches.tsv`, `patch-lines.json` and tree `.gitarchive-info` agree with the release tags. The r44 base is `d45d5687f144` (`4.22.0-1`, Qubes `9b0525df4bcc`, 64 patches); r43 is `54ee7c511ae7` (`4.19.6-9`, Qubes `60777e871b5a`, 84 patches). For B12 the patch pairs are `0610/0612` in `libxl_dom_suspend.c`, `0616/0618` and `1003` in `libxl_dm.c`, and `0605/0606` in `libxl_device.c`. These are file and line attributions, not a finding about runtime effects.

The cached Xen history gives these first containing `RELEASE-*` tags, not independent proof of first affected versions:

| Records | Commits and tags |
|---|---|
| B9 and B10 shared record | `bde7d0c41a` 4.0.0; `03e484a4f6` 4.19.0 |
| B10 X44-0003-02 | `99d2b14991` (XSA-45), `9b167bd2f3` (XSA-58) 4.3.0 |
| B10 X44-0153-01 | `b175fc0c12`, `f95b7b37cf` 4.16.0 |
| B11 | `186f0e02a1c6`, `c84e1f2ac5` 4.0.0; `8bf435cdf2` 4.18.0 |
| B12 X44-0216-01 | `c57e6ebd8c3e` 4.7.0; `e3f606ca1a05`, `77b595836bfd` 4.12.0 |
| B12 X44-0218-01 and -02 | `a0eaa86e7537` 4.4.0; `0529961c579d`, `536ec5f13c06`, `508e8d82a528` 4.9.0 |
| B12 X44-0219-03 | `a9ba60d062df` 4.13.0; `a18b50614d97` 4.20.0 |

The history has only `RELEASE-3.0.0` in the 3.x series. The 2006 commits’ first containing tag does not establish their first shipped version. The B9/B10 staging pin `779c0514aa` and stable-4.17 through 4.22 were available locally. The later B11/B12 pin `5f0b358185` was not. No other revision was treated as that pin.

The duplicate search covered `xenwave/earlier-reviews.tsv`, `tracker-push/docs/submissions.md`, both `docs/audits/xen-per-file-2026-12*.md` files and `tracker-push/work/`. The submissions entry at line 364 is an older multi-topic record, not a match by title alone. The audit at `xen-per-file-2026-12.md:91-97` lists first-pass aliases, not additional submissions. No independent external submission search was performed.

All eight nonempty `facts_path` entries match local batch and sheet names after replacing the run root with `tracker-push/work/`. The absolute run paths are not present locally. The seven `XL-*/LAB.md` records are present, but many raw `.log` files and harness sources are not archived here. Lab counts refer to those reports unless an archived file is identified above. No remote path, external project source, live result, security classification or submission decision was verified.
