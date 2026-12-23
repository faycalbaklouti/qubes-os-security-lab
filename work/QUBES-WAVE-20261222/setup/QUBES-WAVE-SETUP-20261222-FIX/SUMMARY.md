# QUBES-WAVE-SETUP-20261222-FIX Summary

All four required corrections and both minor schema cleanups from `/srv/lanes/QUBES-WAVE-SETUP-20261222-REV/REVIEW.md` were applied to `/srv/lanes/qubeswave/` on `<runner-host>` (`boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), all wave and index artifacts were rebuilt cleanly, and all automated tests and audits passed.

Constraints honored: did not touch or read `/root/qubeswave-calib-answers.md`, did not modify `/srv/lanes/qubeswave/calib/`, did not SSH to `aws` or `perf3bm`, did not post publicly or push git, and spawned zero subagents.

## Fixes Applied

1. **Ledger validation (`ledger_check.py`, `test_ledger_check.py`)**
   - `ledger_check.py:46,86-120,244-256`: `load_chunk()` now validates `REQUIRED_CHUNK_COLUMNS = {"path", "function", "start", "end"}`, rejects zero-byte, header-only, missing-schema, malformed, and invalid-coordinate chunk TSVs, and requires at least one expected function row. `main()` catches `ValueError` and exits `1` with `FAIL <chunk> invalid chunk: ...`.
   - `ledger_check.py:123-149`: Added `is_header_row()` requiring the full 8-column header (`len(cells) == 8`, `function`, `start`/`start_line`, `end`/`end_line`, ..., `verdict`, `reason`) and restricting skipping to a single header row before data. A lone 1-cell `function` line (at top or bottom), a 2-cell `function\tstart` line, or a repeated header after data is now reported as `BAD`.
   - `ledger_check.py:158-164`: `field_problems()` now enforces positive 1-based ordered coordinates (`start >= 1` and `start <= end`), rejecting `start=-2` or `start=0` even when within 3 lines of `1`.
   - `test_ledger_check.py:179-185,244-286`: Added 12 regression tests covering zero-byte, header-only, missing-schema, and bad-coordinate reference chunks; negative and zero `start` within slack of `1`; and lone 1-cell `function`, 2-cell `function\tstart`, and repeated headers.

2. **Nested Python definitions without line double-counting (`scripts/build_wave.py`, `scripts/build_index.py`, `tests/test_build_wave.py`)**
   - `scripts/build_wave.py:217-230`: Replaced the shallow `visit_body` with recursive `visit_node` over `ast.iter_child_nodes`, inventorying all nested `def` and `async def` definitions (including defs inside local classes and compound statements) with unique dot-qualified names (e.g., `main.handle_exception`, `QubesHost.get_vm_stats.query_xs_memory`, `wait_for_gui_session.EventHandler.__init__`, `method.decorator.wrapper`). Independent `ast.walk` parity across all 190 Python files is now `4,010 / 4,010` with `0` mismatches (`+41` on `r44`, `+21` on `r43`).
   - `scripts/build_wave.py:812-842`: Updated `split_file_into_chunks()` with `cand_end > cur_end` so nested functions contained within an already-committed chunk span (even when an enclosing function exceeds `max_lines`) never split into overlapping chunks or double-count file lines.
   - `scripts/build_index.py:60-72`: Updated `extract_calls_py()` `owner_for()` to select the narrowest enclosing function span so calls inside nested Python functions map to the nested function.
   - `tests/test_build_wave.py:16-132`: Added unit tests verifying recursive nested `def`/`async def` extraction, `ast.walk` parity, and exact non-double-counted chunk line totals for both normal and >900-line files.

3. **Runtime Arch Linux boot hook classification (`scripts/build_wave.py`, `tests/test_build_wave.py`)**
   - `scripts/build_wave.py:78-79`: Classified `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh` (installed as `/usr/lib/initcpio/hooks/qubes`, defining `run_earlyhook` at lines 3–10) as `S` (matching `qubes-linux-utils`'s `dracut/*` and `initramfs-tools/qubes_vm` boot scripts), while keeping `PKGBUILD-initcpio-install.sh`, `PKGBUILD.in`, and other packaging scripts in `NB`.
   - `tests/test_build_wave.py:135-153`: Added unit test verifying `PKGBUILD-initcpio-hook.sh` is `S` with `run_earlyhook` (3–10) and build-time packaging files remain `NB`.

4. **Shell range parser (`scripts/build_wave.py`, `tests/test_build_wave.py`)**
   - `scripts/build_wave.py:534-764`: Replaced `SH_FUNC_RE` and naive quote/comment stripping with `SH_FUNC_HDR_RE`, `strip_sh_quotes_and_comments()`, `find_sh_heredoc()`, and balanced scanners `_skip_sh_dquote()`, `_skip_sh_param_exp()`, and `_skip_sh_arith()`.
     - One-line function definitions (`f() { echo ok; }`, `function g { ...; }`, and `h()\n{ ...; }`) now open and close cleanly on the same line, preserving subsequent `<script-main>` lines.
     - `#` inside `${...}` parameter expansions, double/single quotes, `$((...))` arithmetic expansions, or mid-word tokens (`foo#bar`, `$#`) is no longer treated as a comment; `#` starts a comment only at a word boundary (`SH_COMMENT_PREV`).
     - `$(( busnum << 16 | devnum ))` is no longer misidentified as a heredoc, and quoted heredocs (`<<'EOF'`) are detected accurately.
   - In addition to passing both synthetic `bash -n`-valid fixtures, this fix recovered **8 previously missed real shell functions** across 4 in-scope Qubes scripts:
     - `r44 qubes-app-linux-usb-proxy/src/usb-export`: recovered `cleanup` (150–156)
     - `r44 qubes-app-linux-usb-proxy/src/usb-import`: fixed `wait_for_attached` (81–99 vs 81–183), recovered `wait_for_detached` (101–116), fixed `<script-main>` (3–183 vs 3–44)
     - `r44 qubes-core-agent-linux/init/functions`: fixed `get_prefix_from_subnet` (189–201 vs 189–298), recovered `initialize_home` (203–288), `disable_persistent_home` (290–293), `disable_persistent_usrlocal` (295–298)
     - `r43 qubes-core-agent-linux/init/functions`: fixed `get_prefix_from_subnet` (155–167 vs 155–264), recovered `initialize_home` (169–254), `disable_persistent_home` (256–259), `disable_persistent_usrlocal` (261–264)
   - `tests/test_build_wave.py:156-232`: Added unit tests verifying both required `bash -n`-valid fixtures, additional quote/expansion/heredoc/shift cases, and clean parsing across all 186+ real in-scope shell scripts.

5. **Two minor cleanups (`scripts/build_wave.py`, `qubeswave_run.py`, `README.md`, `tests/test_build_wave.py`)**
   - `scripts/build_wave.py:813-814,877-878`: Omitted 0-line empty files (`__init__.py`) from chunk span generation so `chunks.tsv` contains zero reversed `1-0` spans (down from 7) and zero empty files leak across directory chunk boundaries.
   - `qubeswave_run.py:49-65`: Updated `calib_meta()` to read declared calibration metadata (`chunk_id`, `tree`, `class`, `files_and_line_ranges`, `functions`, `lines`, `priority`) directly from `/srv/lanes/qubeswave/calib/chunks-calib.tsv` (with fallback check for `calib/chunks.tsv`), replacing the previous envelope derivation (`CALIB` / `C00 calib`).
   - `README.md:42-45`: Updated the scope summary table to match the rebuilt counts.
   - `tests/test_build_wave.py:235-293`: Added unit tests for 0-line `__init__.py` omission and `calib_meta()` + `render_prompt()` on `QC-01..03`.

## Before / After Counts

| Metric | Before | After | Delta |
|---|---:|---:|---:|
| `r44 G` files / functions / lines / chunks | 348 / 3,066 / 86,468 / 171 | 348 / 3,109 / 86,468 / 171 | 0 / +43 / 0 / 0 |
| `r43 R43D` files / functions / lines / chunks | 109 / 2,136 / 52,967 / 99 | 109 / 2,160 / 52,967 / 99 | 0 / +24 / 0 / 0 |
| `r44 S` files / functions / lines / chunks | 88 / 310 / 8,404 / 37 | 89 / 314 / 8,414 / 38 | +1 / +4 / +10 / +1 |
| `r44 NB` files / lines | 195 / 77,849 | 194 / 77,839 | -1 / -10 |
| Total in-scope functions | 5,512 | 5,583 | +71 (+62 py nested, +1 hook, +8 sh) |
| Total chunk files (`chunks/*.tsv`) | 307 | 308 | +1 |
| Inventory TSV files (`functions/**/*.tsv`) | 545 | 546 | +1 |
| Reversed `:1-0` spans in `chunks.tsv` | 7 | 0 | -7 |
| `index/records.tsv` rows | 5,669 | 5,742 | +73 |
| `index/vectors.npy` shape (float16) | (4,065, 1024) | (4,121, 1024) | +56 (4,062 reused, 59 newly encoded) |
| `index/calls.tsv` rows | 23,656 | 23,672 | +16 |

Note on line counts: `r44 G` (`86,468`) and `r43 R43D` (`52,967`) physical source lines and chunk line totals did not change at all despite adding 62 nested Python definitions and 5 recovered shell functions in those classes, confirming zero double-counting. `r44 S` increased by exactly `+10` lines for `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh`.

## Verification Results

1. **`coverage-check.txt` (`python3 /srv/lanes/qubeswave/scripts/build_wave.py`):**
   ```text
   r44 G: 348 files, 3109 functions, 3109 in exactly one chunk, 171 chunks (Q44-G-*), 0 missing, 0 duplicate, 0 extra
   r43 R43D: 109 files, 2160 functions, 2160 in exactly one chunk, 99 chunks (Q43-D-*), 0 missing, 0 duplicate, 0 extra
   r44 S: 89 files, 314 functions, 314 in exactly one chunk, 38 chunks (Q44-S-*), 0 missing, 0 duplicate, 0 extra
   summary: 0 missing, 0 duplicate
   ```

2. **Pytest suite:**
   - `/srv/lanes/qubeswave/venv/bin/pytest -q /srv/lanes/qubeswave/test_ledger_check.py`: `44 passed in 0.29s`
   - `/srv/lanes/qubeswave/venv/bin/pytest -q /srv/lanes/qubeswave/test_ledger_check.py /srv/lanes/qubeswave/test_qubesidx.py /srv/lanes/qubeswave/tests/test_build_wave.py`: `58 passed in 0.78s`

3. **Index refresh & consistency (`scripts/build_index.py`, `qubesidx.py sanity`):**
   - `build_index.py`: `Prepared 5742 records, 4121 unique windows, 23741 calls in 0.7s`; `Vector cache: reusing 4062/4121, encoding 59 new windows` -> `vectors (4121, 1024) saved in 22.5s total`.
   - Consistency audit: `records=5742`, `vectors=(4121, 1024)` float16, `calls=23672`, all match `meta.json`; inventory keys `5583 == 5583` (`0 missing, 0 extra`); vector IDs cover `0..4120` with zero unused IDs; `0` NaNs, `0` Infs, L2 norms in `[0.9997709, 1.0002093]`.
   - `qubesidx.py sanity` (`index/sanity.txt`): `50/50` self-retrieval; all 5 cross-repo sanity queries returned expected top targets in `0.16s–0.22s` after `3.1s` model load.
   - Smoke queries from `REVIEW.md` matched top-1 scores (`AppmenusExtension.update_appmenus` 0.7815, `log_time` 0.7568, `QMemmanClient.request_mem` 0.7671), and `"Arch Linux early initramfs boot hook scrub pages copy on write"` returned `PKGBUILD-initcpio-hook.sh:run_earlyhook` at rank 2 (0.7441).

4. **Additional checks:**
   - Exhaustive `ledger_check.py` sweep across all `311` chunks (`308` wave + `3` calibration = `5,661` function rows): `100% OK`.
   - Chunk span arithmetic check across all `308` chunks: `0` reversed spans, exact per-class line totals (`G=86,468`, `R43D=52,967`, `S=8,414`).
   - `python3 /srv/lanes/qubeswave/qubeswave_run.py --help`: exit `0`.
   - `python3 -m py_compile` on all modified/new `.py` files: exit `0`.
   - Git cleanliness check across all `27/27` checkouts under `trees/` and `ref/`: completely clean; `calib/` untouched (`9` files).
