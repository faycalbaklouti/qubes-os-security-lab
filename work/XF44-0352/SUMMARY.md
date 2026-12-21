# Summary for XF44-0352 (Chunk X44-0352)

- **Chunk:** `X44-0352` | tree `r44` | class `BOOT` | `xen/common/gzip/gunzip.c:1-150;xen/common/gzip/inflate.c:1-1225`
- **Class changes:** 0 (all 15 functions remain `BOOT`; `.init`-only `gunzip.init.o` executed only during early dom0 kernel loading from `__start_xen()` and zeroed/unmapped in `init_done()`).
- **Function counts:**
  - Total functions: 15
  - `unreachable`: 12 (`error`, `get_byte`, `flush_window`, `gzip_check`, `huft_build`, `huft_free`, `inflate_fixed`, `inflate_dynamic`, `inflate_block`, `inflate`, `makecrc`, `gunzip`)
  - `lead`: 3 (`perform_gunzip`, `inflate_codes`, `inflate_stored`, covering 2 distinct `code-note` memory-safety leads)
  - `clean`: 0
  - `not-built`: 0
- **Leads (2 total, both `code-note`, 0 security):**
  1. `X44-0352-01` (`xen/common/gzip/inflate.c:606`, `code-note`): ~2 GiB out-of-bounds `memcpy` read in `inflate_codes()` when a back-reference distance exceeds `w` because `WSIZE = 0x80000000U` masks negative `w - distance` into `0x7fff8000..0x7fffffff`. (`defect: medium`, `trigger under Qubes defaults: low`)
  2. `X44-0352-02` (`xen/common/gzip/gunzip.c:109`, `code-note`): unbounded out-of-bounds write past `output` across `perform_gunzip()`, `inflate_codes()`, and `inflate_stored()` because no output buffer size is passed or checked against `s->window` (up to 2 GiB `WSIZE`), with `orig_len` validated only after decompression finishes. (`defect: high`, `trigger under Qubes defaults: low`)
- **Non-lead note:** `inflate_dynamic()` (`xen/common/gzip/inflate.c:861,874,887`) jumps to `out:` without calling `huft_free(tl)` on invalid repeat-code lengths (missed by upstream commit `473156eec6`), leaking `tl` immediately before `gunzip()` calls `error()`/`panic()`; not a memory-safety bug, noted in `LEDGER.tsv` only.
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0352 LEDGER.tsv` -> `OK X44-0352 rows=15` (exit 0).
- **Model used (from session transcript):**
  - Every step (input inspection, class verification, line-by-line audit of all 15 functions, `huft_build` invariant simulation, duplicate/variant search, ledger and report generation): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in `$PI_SESSION_FILE`, no fallback models).
