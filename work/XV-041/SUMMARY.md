# XV-041 summary: second review of XF43-0085 to XF43-0094

I re-checked all 12 leads that the Gemini 4 Neon lanes XF43-0085 to XF43-0094 noted in r43 (Xen 4.19.6, release4.3 rel 9). The leads sit in the cpufreq driver, `pmstat.c`, the ns16550 UART driver and the xHCI debug console. All 12 are real defects, but under Qubes defaults only dom0, the trusted boot command line or the host's own hardware reaches them, so none is a security issue and none needs a lab test. Nine repeat a defect that an r44 lead already records for the same code. The three new ones are code-notes: two ns16550 command-line parser bugs that upstream hardened in April 2026 after 4.19, and one early-publication race that exists only in r43, because upstream removed `cpufreq_drv_data[]`.

The variant search found three new locations (`VARIANTS.md`). V-041-01 is the same early-publication race in the AMD powernow driver, which Xen uses by default on AMD hosts. V-041-02 is the r43 copy of V-036-01. V-041-03 is the EHCI debug port, which maps one page and adds unchecked offsets. All ten ledgers pass the gate, and every one of the 29 sampled rows holds up. But every lane's `LEDGER.times` was written in one go, so all ten lanes are in `REDO.tsv`, plus one row for a missed value defect in XF43-0091. Nothing was queued and no proof folder was prepared.

Every verdict comes from reading the code. I ran no test and wrote no test or demonstration code.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T07:35Z. No compaction happened. This lane writes no patch, commit message, submitted text, tracker note or proof README, so style-check was not run.

## Verdict counts

| Verdict | Leads | Variants (V-041-xx) |
|---|---:|---:|
| refuted | 0 | 0 |
| code-note | 3 | 2 (V-041-01, V-041-03) |
| needs-lab | 0 | 0 |
| confirmed-source | 0 | 0 |
| duplicate | 9 | 1 (V-041-02) |
| total | 12 | 3 |

By lane: XF43-0086 has 3 leads (two duplicates and one code-note), XF43-0091 has 2 (duplicates), XF43-0092 has 2 (duplicates), XF43-0093 has 3 (two code-notes and one duplicate) and XF43-0094 has 2 (duplicates). XF43-0085, 0087, 0088, 0089 and 0090 noted no leads.

What the nine duplicates point at:

| Earlier record | Its state | r43 leads |
|---|---|---|
| X44-0261-01 (also X43-0095-01, X44-0307-04 for the store) | XV-036: code-note | X43-0086-01 |
| X44-0261-02 | XV-036: code-note | X43-0086-02 |
| X44-0300-01 (also X43-0095-05) | second review in XV-039 (and XV-042) | X43-0091-01, X43-0091-02 |
| X44-0303-01, X44-0303-02 | second review in XV-039 | X43-0092-01, X43-0092-02 |
| X44-0304-01 | second review in XV-039 | X43-0093-03 |
| X44-0306-02 | second review in XV-039 | X43-0094-01, X43-0094-02 |

The r43 code at each of these is the same as in r44 and dev-qubes, apart from the file move of `pmstat.c` to `pm-op.c`. So whatever XV-039 and XV-042 decide for the r44 records applies to R4.3 too. On its own I would rate each of them a code-note.

## Items for the orchestrator

Under the 14 Dec rule for non-security findings these are tracker notes at most. Grouped by the change that would fix them:

| Fix | Items | What breaks |
|---|---|---|
| range-check `platform_limit` in `set_px_pminfo()` | X43-0086-01, V-041-02 (with X44-0261-01, X44-0262-02, V-036-01) | dom0's `_PPC` index reads past the P-state array, and the reported usable count wraps |
| map through `freq_table[].index` in `extract_io()` | X43-0086-02 | wrong or never-written current frequency when `_PSS` has skipped states (SYSTEM_IO only) |
| one lock ordering pminfo upload, CPU hotplug and `do_pm_op()` | X43-0086-03, V-041-01, X43-0091-01, X43-0091-02 (with X44-0300-01, X43-0095-05) | NULL read, use after free or a 4-byte heap overflow when dom0 races its own calls |
| backport b27d3b45c7 and 2c43b5611f to the r43 queue | X43-0093-01, X43-0093-02 | a NULL read or a read past the option string while Xen parses a malformed `com1=` |
| bound `uart->irq` and `reg-shift`, and initialise the timers for `irq < 0` | X43-0092-01, X43-0092-02, X43-0093-03 | crash on S3 resume or at boot, or MMIO past the UART's page, with a bad `com1=` |
| keep the mapped BAR size and check against it | X43-0094-01, X43-0094-02, V-041-03 (EHCI) | a Xen page fault at boot or resume with a malformed or sub-page debug controller |

## Sample of clean rows

No reviewer row has the verdict `clean`. These are D0 chunks, and the D0 template makes `unreachable` the normal verdict, so the required sample (`shuf -n 3 --random-source=<(yes 041)` over the clean rows) is empty for all ten lanes. So that the check still means something, I ran the same command over each lane's `unreachable` rows. That gives 29 rows, 3 per lane, and both rows of XF43-0089. I re-reviewed each function in `SPOTCHECK.tsv`.

All 29 verdicts hold. Each function is boot-only, dom0-only or a pure helper, and no guest-supplied value reaches any of them. One row is incomplete: XF43-0091 `do_get_pm_info` says the function has no defect, but pmstat.c:102 computes the usable count from the unchecked `platform_limit` (V-041-02). That row is in `REDO.tsv`. XF43-0091 `read_scaling_available_governors` rests its verdict on the four governors always being registered. That isn't quite true, since they skip registration when HWP is the driver, but the function only runs when HWP isn't. So the verdict holds, and it is noted in `SPOTCHECK.tsv`.

## Ledger checks

`ledger_check.py` passes for every lane (`OK X43-00nn rows=n`, exit 0). Every `LEDGER.times` puts all rows into one write (eight lanes), or three or four writes within 109 s (XF43-0092 and XF43-0094). Those writes start 7.5 to 14.3 minutes into sessions of 8.7 to 17.7 minutes. So all ten lanes have a `ledger written in one go` row in `REDO.tsv` with their exact times. Their leads and sampled rows checked out, so the redo is about the ledger rule, not about wrong verdicts.

## Models

| Step | Model |
|---|---|
| Lead review, variant search, spot-check, ledger checks, all files of this lane | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), every assistant message of this lane's transcript, no refusal fallback |
| The reviewed leads and ledgers (XF43-0085 to XF43-0094) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`), every assistant message of all ten reviewer transcripts |

This review is therefore from another model family than the reviewers' work. The variant search used `xenidx.py` (Qwen3-Embedding-0.6B index). Its 36 runs are in `xenidx-runs.txt`.

## Files

`VERIFY.md` (12 verdict lines first), `VARIANTS.md` (3 locations), `SPOTCHECK.tsv` (29 rows), `REDO.tsv` (11 rows for 10 lanes; `STATUS` counts the lanes), `xenidx-runs.txt`, this file and `STATUS`.
