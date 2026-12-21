# XV-047 summary

I re-reviewed the ten leads that the Gemini finder lanes XF44-0365 to XF44-0374 noted in the boot-class chunks X44-0365 to X44-0374. The leads come from XF44-0366 (2), XF44-0369 (1), XF44-0370 (4), XF44-0371 (1), XF44-0372 (1) and XF44-0374 (1); the other four lanes noted none. Every lead has a verdict line at the top of VERIFY.md.

Every lead is a real defect in the code, but none of them takes a value that a guest, stub domain or driver domain chooses. They fire only on the dom0 kernel image at boot, on platform firmware tables, or during a dom0-initiated S3 under tboot. None is a new guest-reachable defect with an effect on Xen, the host or another qube under Qubes defaults.

## Verdicts

| Verdict | Leads |
|---|---:|
| code-note | 9 (X44-0366-01, X44-0366-02, X44-0370-01, X44-0370-02, X44-0370-03, X44-0370-04, X44-0371-01, X44-0372-01, X44-0374-01) |
| duplicate | 1 (X44-0369-01 of X44-0344-04; my reading: code-note) |
| refuted | 0 |
| needs-lab | 0 |
| confirmed-source | 0 |

X44-0369-01 and X44-0344-04 describe one defect from its two ends. tboot passes 64-bit frame-table lengths into the 32-bit `mbytes` of `vhash_update()`, and `vhash_update()` turns a zero block count into -1 on its first call. XF44-0344 reported it first, at the caller (tboot.c:282), at 07:58Z; XF44-0369 reported it at the callee (vmac.c:722) at 08:12Z. No verifier has a verdict on X44-0344-04 yet.

VARIANTS.md adds two locations:

- **V-047-01 (duplicate X44-0372-01):** `srat_parse_region()` (srat.c:264) reads a memory-affinity subtable without checking its length or the table end. X44-0372-01's text already names it.
- **V-047-02 (code-note, new):** `ioremap()` (mm.c:6249) stores the page count of a 64-bit length in an `unsigned int`. The only caller that passes a length nobody fixed in advance is ERST MOVE_DATA, with a firmware value, so it needs firmware to report 16 TiB or more. XF44-0328 and XV-043 had cleared `ioremap()` because its byte sum is 64-bit, which doesn't cover the page count.

## What the orchestrator may want to act on

1. **Nothing here is a submission.** All findings are non-security and come from code analysis, so under the standing decision of 14 Dec they belong in tracker notes at most. Four notes would cover everything (items 2 to 5).
2. **APEI ERST (X44-0370-01 to -04, V-047-02): the strongest finding is X44-0370-01.** `apei_read_mem()` and `apei_write_mem()` look up a register's mapping with its width in bits as the byte length. They then use the NULL result without a check. Any machine whose ERST table puts a memory-mapped register in the last `bit_width - 1` bytes of a page would panic at boot. Linux's original (atomicio.c) divided by 8 at exactly this point. Xen's port has lacked that since 2010, and dev-qubes still does. The fix is two small changes in apei-io.c. The other three ERST leads and V-047-02 need absurd or non-conforming firmware values.
3. **zstd (X44-0366-01, -02).** The 4-stream decoders lack upstream's one-line `dstSize < 6` guard, which Linux's copy has (linux-next huf_decompress.c:606, 1387). In Xen's only caller the stray bytes land inside `litBuffer`, so there is no effect today.
4. **tboot S3 MAC (X44-0369-01 = X44-0344-04).** One note should cover both ends, plus a detail neither finder mentions. Even without truncation, the last range's length is a multiple of 32, not 128, so up to three `page_info` entries are never MACed. It runs only under tboot with 512 GiB of RAM or more.
5. **ACPI table walker (X44-0372-01 with X44-0332-01 and V-047-01).** `acpi_parse_entries()` leaves the end-of-table check to its handlers. The MADT handlers have that check, but the SRAT handlers don't, and the SRAT side runs on every boot with an SRAT. X44-0371-01 (HEST) and X44-0374-01 (RSDP scan) are firmware-only reads past a table or window with no practical effect.
6. **All ten ledgers were written in one go,** as XV-040 to XV-043 found for their lanes. Their leads and every re-checked row held up, so under this lane's brief none goes into REDO.tsv. Unlike XV-040 to XV-043, I list no redo for it: my brief says to add a lane "only if one of its sampled rows is wrong".

## Spot check and ledgers

No reviewer row has the verdict `clean`. These are BOOT chunks, and the lanes marked every non-lead function `unreachable` (164 rows) or `not-built` (51 rows). So the required sample is empty for all ten lanes: `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 047)`.

To keep the check meaningful, I did what XV-040 to XV-042 did and ran the same command over each lane's `unreachable` rows. Every ledger was written in one go, so I drew the 3 extra rows the same way: `shuf -n 6` with the same seed, keeping the first rows not already drawn. That gives 48 rows: 6 each for seven lanes, and the whole `unreachable` set for XF44-0367 (3), XF44-0368 (2), XF44-0369 (5) and XF44-0374 (2). `spotcheck-sample.txt` has the commands and their output.

I re-read each function with its callers (SPOTCHECK.tsv). I agree with all 48, and none misses a guest-supplied value. Four reasons carry firmware-only observations that the lanes already noted elsewhere, and two of mine point to my variants:

- a 64-bit SYSTEM_IO register in ERST reaches `BUG()` in `acpi_os_write_port()`;
- a zero ERST stall time never times out;
- `acpi_get_table_phys()` leaks a boot-time mapping;
- `erst_exec_move_data()`'s `in_irq()` check misses the machine-check case, and its mapping length is V-047-02.

`ledger_check.py` passes for all ten ledgers (`OK <chunk> rows=<n>`, exit 0), so REDO.tsv has only its header.

LEDGER.times has one line per function in every lane, but in none of them are the times spread over the session:

| Lane | Rows | Distinct times | Times | Session (started.at to STATUS) |
|---|---:|---:|---|---|
| XF44-0365 | 25 | 1 | 08:10:25Z | 07:52:47Z to 08:12:04Z, 19 min |
| XF44-0366 | 61 | 1 | 08:10:20Z | 07:58:13Z to 08:11:50Z, 14 min |
| XF44-0367 | 3 | 1 | 08:03:48Z | 07:58:16Z to 08:04:28Z, 6 min |
| XF44-0368 | 8 | 1 | 08:04:41Z | 07:58:20Z to 08:06:21Z, 8 min |
| XF44-0369 | 11 | 1 | 08:10:25Z | 07:58:24Z to 08:12:47Z, 14 min |
| XF44-0370 | 30 | 1 | 08:09:14Z | 07:58:27Z to 08:11:21Z, 13 min |
| XF44-0371 | 40 | 4 | 08:10:30Z to 08:11:29Z (59 s) | 07:58:31Z to 08:14:11Z, 16 min |
| XF44-0372 | 28 | 3 | 08:12:34Z to 08:13:28Z (54 s) | 07:58:35Z to 08:16:26Z, 18 min |
| XF44-0373 | 18 | 1 | 08:06:46Z | 07:58:39Z to 08:07:42Z, 9 min |
| XF44-0374 | 3 | 3 | 08:10:36Z to 08:10:39Z (3 s) | 07:58:43Z to 08:13:12Z, 14 min |

## Models

The reviewers ran on Gemini. Each finder lane's transcript has only Gemini model fields for its turns: Gemini 4 Neon everywhere, and Gemini 4 Carbon as well in XF44-0365 (71 Neon, 26 Carbon) and XF44-0374 (71 Neon, 56 Carbon). The one `anthropic/claude-opus-5-5` string in each transcript belongs to a memory-reflection launch record, not to a review turn. So this lane is a second family for all ten.

This lane ran entirely on Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max; PI_MODEL and all 223 assistant model fields in out.jsonl when checked at 08:53Z). The writer gate had picked it because Fable was unavailable at start. No refusal-fallback model answered any part.

| Step | Done by |
|---|---|
| Reading the leads, the code, the callers, r43, dev-qubes and linux-next | Claude Opus 5.5 |
| Verdicts and reasoning (VERIFY.md) | Claude Opus 5.5 |
| Variant searches | `xenidx.py` (Qwen3-Embedding-0.6B index), run and judged by Claude Opus 5.5 |
| Spot checks (SPOTCHECK.tsv) | Claude Opus 5.5 |
| Ledger gate | `ledger_check.py`, run by Claude Opus 5.5 |
| Writing every file in this lane dir | Claude Opus 5.5 |

## Hosts and files

- aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636): the trees, the xenidx runs, the ledger gate and all writing.
- Lab host (`ssh aws`, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88): read-only. It holds the reviewer lane dirs, dev-qubes at 119f9b8f47, linux-next at 3d13cb0c61 and the tracker at 6d30ee71f.
- No test was run, no lab was started, and nothing was posted or queued.

Files: VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, NOTES.md, XENIDX-RUNS.txt, spotcheck-sample.txt, STATUS.
