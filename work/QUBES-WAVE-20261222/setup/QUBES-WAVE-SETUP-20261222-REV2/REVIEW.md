# Independent setup review, 22 December 2026

All four corrections and both metadata cleanups passed. The checker rejected each previous false pass. All 62 nested Python definitions now have their own rows, without counting their source lines twice.

I checked `/srv/lanes/qubeswave` locally on `<runner-host>`, boot ID `e8ad5338-df7d-4ce8-b79d-67546ebeb636`. The fix lane was configured for Gemini 4 Neon. This review ran on GPT 6.3 Astra. I read the previous review and fix summary first, then checked the files and ran the tests independently.

## Ledger and tests

From the review directory:

```sh
Q=/srv/lanes/qubeswave
PYTHONDONTWRITEBYTECODE=1 TMPDIR="$PWD/tmp" GIT_OPTIONAL_LOCKS=0 \
  "$Q/venv/bin/pytest" -p no:cacheprovider -q "$Q/test_ledger_check.py" "$Q/tests/"
# 53 passed in 0.46s
```

I also ran `ledger_check.main` with fresh TSV streams, substituting only file reads. The valid reference had one `demo.sh:<script-main>` row at 1–5. The negative case changed only the start, keeping it within three lines of the reference.

| Input | Exit | Observed result |
|---|---:|---|
| Valid reference and ledger | 0 | `OK sample rows=1` |
| Zero-byte or blank reference, empty ledger | 1 each | `missing required columns` |
| Header-only reference, empty ledger | 1 | `has no expected functions` |
| Valid reference, empty ledger | 1 | `missing=1 extra=0 bad=0` |
| `start=-2` | 1 | `lines -2-5 must be >= 1, chunk has 1-5` |
| One-cell `function` before or after valid data | 1 each | `1 columns, expected 8` |

## Inventory and physical lines

I parsed all 190 included Python files with `ast.walk`. I reconstructed qualified names from parent nodes and compared names, earliest decorator or definition lines, and end lines against the per-file TSVs. All 4,010 definitions matched, with no missing or extra rows. Module placeholders were not counted as definitions.

| Tree | Files | `def` | `async def` | Nested `def` | Nested `async def` |
|---|---:|---:|---:|---:|---:|
| r44 | 128 | 1,816 | 440 | 35 | 6 |
| r43 | 62 | 1,406 | 348 | 15 | 6 |

The nested columns are subsets of the definition counts. The 62 nested definitions occur in 35 tree/file pairs. Each appeared exactly once in the inventory and chunk details.

I counted source lines from checkout bytes, not by summing function lengths. For each nonempty file, the sorted spans started at 1, met without gaps or overlaps and ended at the last physical line. The 600 spans cover 539 nonempty files. All seven empty `__init__.py` files were omitted from spans. There were no reversed ranges.

| Class | Files | Rows | Chunks | Physical lines | Chunk lines |
|---|---:|---:|---:|---:|---:|
| r44 G | 348 | 3,109 | 171 | 86,468 | 86,468 |
| r43 R43D | 109 | 2,160 | 99 | 52,967 | 52,967 |
| r44 S | 89 | 314 | 38 | 8,414 | 8,414 |

I compared all 546 inventory TSVs with all 308 chunk TSVs by tree, class, path, function, start, end and language. All 5,583 keys appeared exactly once on each side, inside the declared spans. No TSV was missing or orphaned. Each class in `coverage-check.txt` reports `0 missing, 0 duplicate, 0 extra`, matching the independent count. Its final summary prints only missing and duplicate counts.

## Boot hook and shell fixtures

`qubes-linux-utils/archlinux/PKGBUILD.in` installs `PKGBUILD-initcpio-hook.sh` under `/usr/lib/initcpio/hooks/qubes`. Both `classify_file` and `scope.tsv` put the hook in `S`. `run_earlyhook` appears at 3–10 in `Q44-S-0009`. The release copy is byte-identical. The install helper and packaging recipe still classify as `NB`.

Both fixtures passed `bash -n` and returned these exact ranges from `extract_shell_functions`, with and without a final newline:

| Fixture, with `\n` denoting a line break | Function | `<script-main>` |
|---|---|---|
| `f() { echo ok; }\nf` | `f` 1–1 | 2–2 |
| `a() {\n echo ${x#y}\n}\necho ok` | `a` 1–3 | 4–4 |

## Calibration table

The installed file is `calib/chunks-calib.tsv`. There is no `calib/chunks.tsv` in the reviewed directory. I tested the fallback by pointing `qubeswave_run.BASE` at a temporary review directory with only `calib/chunks.tsv` linked to the real table.

`calib_meta()` returned all seven fields unchanged for all three IDs under both names. The detail counts and declared spans matched: QC-01 had 18 rows and 669 lines, QC-02 had 51 and 877, and QC-03 had 9 and 472. All three retained class `G` and priority `CAL calibration`.

## Local index

`index/records.tsv` has 5,742 windows for exactly the 5,583 inventory keys, including all 62 nested definitions and the boot hook. I checked part numbering, bounds and window coverage. There are 94 multi-window keys. The records use every vector ID from 0 through 4,120. Each reused ID corresponds to the same path, function name and source window text.

I decoded all 4,219,904 values in `index/vectors.npy` as little-endian float16. The 4,121 by 1,024 matrix matches `meta.json`. There were zero NaNs, infinities or zero-length vectors. Row norms ranged from 0.99977088 to 1.00020941.

I ran `"$Q/venv/bin/python3" -B "$Q/qubesidx.py" query --tree r44 -k 5 "$text"` offline for each query. All four exited 0.

| Query | Expected result observed | Rank | Score |
|---|---|---:|---:|
| update application menus when a virtual machine starts | `AppmenusExtension.update_appmenus` | 1 | 0.7815 |
| format and print a timestamp in log messages | `log_time` | 1 | 0.7568 |
| request memory from the memory manager over a socket | `QMemmanClient.request_mem` | 1 | 0.7671 |
| Arch Linux early initramfs boot hook scrub pages copy on write | `run_earlyhook` | 2 | 0.7441 |

These are search smoke tests, not a measurement of retrieval accuracy. The verdict covers the requested data and parser checks only. I did not launch workers, rebuild artifacts, read an answer key, use SSH, spawn subagents, post publicly or push changes. No file under the reviewed directory had a modification time later than the review start.

VERDICT: accept
