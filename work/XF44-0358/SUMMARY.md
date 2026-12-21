# Summary for Lane XF44-0358 (Chunk X44-0358)

- **Chunk:** `X44-0358` | tree `r44` | class `BOOT` | 928 lines | 10 functions
- **Files:** `xen/common/unlzo.c:1-261`, `xen/common/unxz.c:1-304`, `xen/common/unzstd.c:1-307`, `xen/common/warning.c:1-56`
- **Upstream comparison:** all four files in `r44` are byte-identical to newest upstream Xen `/srv/qubes-lab/repos/xen` `HEAD` (`119f9b8f47`). Compared to `r43`, only `get_unaligned_be16` and `get_unaligned_be32` (`#ifndef __XEN__`, not built in Xen) differ in `unlzo.c`.

## Counts

- **Functions reviewed:** 10 / 10 (`ledger_check.py`: `OK X44-0358 rows=10`)
- **Verdicts:**
  - `clean`: 0
  - `lead`: 1 (`unlzo` — `code-note`, not security)
  - `unreachable`: 7 (`parse_header`, `unxz`, `handle_zstd_error`, `decompress_single`, `unzstd`, `warning_add`, `warning_print` — all boot-only in `.init.o`, freed in `init_done()`)
  - `not-built`: 2 (`get_unaligned_be16`, `get_unaligned_be32` in `xen/common/unlzo.c` — `#ifndef __XEN__` branch)
- **Class changes:** 0 (all 10 functions confirmed `BOOT`)
- **Leads:** 1 total (0 security, 1 `code-note`)
  - `LEAD X44-0358-01` (`xen/common/unlzo.c:173`): `code-note` (`defect: medium`, `trigger under Qubes defaults: low`) — `unlzo()` passes `NULL` `input` instead of `in_buf` to `parse_header()` and discards `fill()`'s return value in unused streaming mode (`fill != NULL`).

## Model and Environment Record

- **Model (from session transcript):** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`) for all steps (class check, source review, caller/variant/duplicate checks, ledger and report writing; 100% of assistant turns in transcript, no refusal fallbacks). No submitted code or user-facing prose was written.
- **Hosts (boot_id):**
  - `aws2`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636` (source review, `xenidx.py`, `ledger_check.py`)
  - `aws`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` (upstream `git` / tracker duplicate checks and lane deliverable directory)
