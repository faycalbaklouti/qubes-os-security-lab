# Summary — XF44-0210 (`X44-0210`, tree `r44`)

## Scope and Counts
- Chunk: `X44-0210` (`r44`, class `G`, priority `G10 other guest-reachable core code`, 20 files in `xen/lib/`, 1,000 lines)
- Functions reviewed: 25 (plus `xen/lib/ctype.c`, which has 0 functions and defines the 256-byte `_ctype[]` table)
- Verdict counts (`LEDGER.tsv`):
  - `functions`: 25
  - `clean`: 6 (`memcmp`, `strchr`, `strcmp`, `strlcpy`, `xen/lib/strlen.c:size_t` [DWARF `strlen`], `strnlen`)
  - `lead`: 0
  - `unreachable`: 19 (`memchr`, `strlcat`, `strncasecmp`, `strncmp`, `strpbrk`, `strrchr`, `strsep`, `strstr`, `simple_strtol`, `simple_strtoll`, `simple_strtoul`, `simple_strtoull`, `xxh64_copy_state`, `xxh64_round`, `xxh64_merge_round`, `xxh64`, `xxh64_reset`, `xxh64_update`, `xxh64_digest`)
  - `not-built`: 0
- `ledger_check.py`: `OK X44-0210 rows=25` (exit 0)
- `LEDGER.times`: 25 incremental UTC timestamps (`2026-12-21T04:01:10Z` through `2026-12-21T04:09:04Z`)

## Leads by Confidence
- High: 0
- Medium: 0
- Low: 0
- Total leads: 0 (`No leads` in `FINDINGS.md`)

## Scope Reachability Notes (`scope.tsv` vs Code)
- `scope.tsv` classifies all 20 `xen/lib/*.c` files in `X44-0210` as class `G` (guest-reachable).
- Direct caller tracing on `r44` with Qubes `xen/.config` shows only 6 functions (`memcmp`, `strchr`, `strcmp`, `strlcpy`, `strlen`, `strnlen`) and the `_ctype[]` table (`xen/lib/ctype.c`, reached via `hvm_print_line()` -> `is_console_printable()` on port `0xE9` and `vsprintf.c:isdigit()`) are reachable by untrusted domains at runtime.
- The other 19 functions are unreachable under Qubes defaults:
  - Uncalled in `r44/xen`: `xxh64_copy_state`, `xxh64` (2 functions).
  - Boot-only (`__init` / cmdline / `unzstd.init.o` dom0 decompression): `strlcat`, `strpbrk`, `strsep`, `strstr`, `simple_strtol`, `xxh64_round`, `xxh64_merge_round`, `xxh64_reset`, `xxh64_update`, `xxh64_digest` (10 functions).
  - Dom0-only under dummy XSM (`do_hypfs_op` `XSM_PRIV`, `do_sysctl` `XSM_PRIV`, `do_domctl` `XSM_PRIV`): `memchr`, `strncasecmp`, `strncmp`, `strrchr`, `simple_strtoll`, `simple_strtoul`, `simple_strtoull` (7 functions).
- Also noted: `chunks/X44-0210.tsv` lists `xen/lib/strlen.c` under ctags name `size_t` (`dwarf_names=strlen`) due to `size_t (strlen)(const char * s)` on line 11; `LEDGER.tsv` uses `xen/lib/strlen.c:size_t` to match `ledger_check.py`.

## Tree and Upstream Comparison
- `r43` vs `r44`: all 20 files are byte-for-byte identical.
- Upstream Xen (`aws:/srv/qubes-lab/repos/xen`): no post-4.22 bug fixes in these 20 files (only MISRA Rule 11.8 `const`-cast cleanup in `d4d8d3bfba`, no functional change).
- `xsa-history.tsv`: no prior XSAs for any file in this chunk.

## Model Record (from session transcript)
- Source audit, caller tracing, bug-class sweep, `r43`/upstream comparison, and deliverable drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript, no refusal fallback).
- No patches, upstream submissions, or user-facing public prose were written or queued (source review only; 0 leads).
