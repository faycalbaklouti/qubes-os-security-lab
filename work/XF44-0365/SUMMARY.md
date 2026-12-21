# Summary — XF44-0365 (Chunk X44-0365)

## Scope

- Chunk: `X44-0365` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `BOOT`, 1,240 lines, 25 functions)
- Files:
  - `xen/common/zstd/entropy_common.c:1-243` (5 functions)
  - `xen/common/zstd/error_private.h:1-105` (4 functions)
  - `xen/common/zstd/fse.h:1-570` (10 functions)
  - `xen/common/zstd/fse_decompress.c:1-322` (6 functions)
- Comparison trees: byte-identical in `r43` (Xen 4.19.6-9) and newest upstream `xen.git` (`119f9b8f47a2`).

## Counts

| Metric | Count |
|---|---:|
| Total functions in `X44-0365` | 25 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` (boot only, compiled into `xen/common/unzstd.init.o`) | 19 |
| `not-built` (unused `static` / `static inline` helpers in `error_private.h` and `fse.h`) | 6 |
| Class changes (`CLASS.md`) | 0 |
| Leads (`FINDINGS.md`) | 0 |

## Reachability and Verification Summary

- All compiled functions in `X44-0365` are `#include`d exclusively by `xen/common/unzstd.c:58-59`, built into `xen/common/unzstd.init.o` (`-DINIT_SECTIONS_ONLY`, `.init.*` sections freed after boot), and invoked only from `__start_xen -> create_dom0 -> construct_dom0 -> dom0_construct_{pv,pvh} -> bzimage_parse -> decompress -> unzstd` to decompress the trusted dom0 kernel image at boot.
- `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:38` also `#include`s `../../xen/common/unzstd.c`, but `tools/libs/guest/Makefile.common:58-66` compiles it only when `CONFIG_LIBXC_MINIOS=y` (Mini-OS/pvgrub, not built or used in Qubes OS).
- Every function was also audited across bug classes `a`–`l` for memory-safety defects (`code-note`); all bitstream, symbol-table, workspace, and output-buffer bounds hold.
- Gate check: `ledger_check.py X44-0365 LEDGER.tsv` passed (`OK X44-0365 rows=25`).

## Models Used (from session transcript)

- Input discovery, reachability/build class verification, source reading (`entropy_common.c`, `error_private.h`, `fse.h`, `fse_decompress.c`, `bitstream.h`, `huf.h`, `mem.h`, `zstd_internal.h`, `unzstd.c`, `decompress.c`), caller invariant checks, and upstream comparison (assistant turns 1–14): `ai-gateway/gemini/gemini-4-neon` (xhigh)
- Final invariant verification, ledger recording (`LEDGER.tsv`, `LEDGER.times`), `ledger_check.py` validation, and internal lane reports (`CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`) after retry-engine model fallback (assistant turns 15+): `ai-gateway/gemini/gemini-4-carbon`
