# XF44-0364 Summary

- **Chunk:** `X44-0364` (`r44`, `xen/common/zstd/decompress.c:1501-2519`, 1,019 lines, 37 functions)
- **Original class:** `BOOT`
- **Final class:** `BOOT` (0 class changes)
- **Ledger check:** `OK X44-0364 rows=37` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0364 LEDGER.tsv`)

## Counts

| Category | Count |
|---|---:|
| Total functions | 37 |
| `unreachable` (boot-only, `built=yes`) | 26 |
| `not-built` (`#ifdef BUILD_DEAD_CODE`, `built=no`) | 11 |
| `clean` | 0 |
| `lead` | 0 |
| Class changes | 0 |

## Key Findings

- **Class check:** Confirmed `BOOT` for all 37 functions. `xen/common/zstd/decompress.c` is included exclusively via `xen/common/unzstd.c:62` into `xen/common/unzstd.init.o` (`xen/common/Makefile:67`). All 26 compiled functions are marked `__init` and are zeroed, unmapped, and freed in `init_done()` (`xen/arch/x86/setup.c:853-870`) before dom0 or any guest starts. The sole hypervisor call chain is `__start_xen -> create_dom0 -> construct_dom0 -> pvh_load_kernel/dom0_construct -> bzimage_parse -> decompress -> unzstd`. `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c` is gated on `CONFIG_LIBXC_MINIOS=y` (Mini-OS stubdomains only) and is not compiled in dom0 `libxenguest` (`meta/r44/tools/cus.tsv`).
- **Memory-safety review:** All 26 compiled functions were audited line by line; no clear memory-safety bugs were found (`FINDINGS.md`: `No leads`).
- **Tree comparison:** `r44`, `r43`, and upstream `QubesOS/xen` (`dev-qubes` `HEAD`) are identical for `xen/common/zstd/decompress.c`. No XSA entries exist in `xsa-history.tsv`.

## Models Used

- Class check, source audit, ledger generation, and verification: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript (all assistant turns; no refusal fallbacks).
