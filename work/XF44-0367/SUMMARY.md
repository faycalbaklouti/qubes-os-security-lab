# Summary for XF44-0367 (chunk X44-0367)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T07:59:18Z

## Chunk

- Chunk: `X44-0367`
- Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue); `r43` and newest upstream `QubesOS/xen` (`dev-qubes`) have byte-identical `xen/common/zstd/zstd_internal.h`
- File and span: `xen/common/zstd/zstd_internal.h:1-376` (376 lines)
- Assigned class: `BOOT`
- Final class: `BOOT` (0 class changes)

## Counts

- Functions reviewed: 3 (`ZSTD_copy8`, `ZSTD_wildcopy`, `ZSTD_highbit32`)
- `clean`: 0
- `lead`: 0
- `unreachable`: 3 (`boot only`)
- `not-built`: 0
- Class changes: 0
- Ledger check: `OK X44-0367 rows=3`

## Key findings

- All 3 functions are compiled solely into `common/unzstd.init.o` (`xen/common/Makefile:67`) and reached only from `__start_xen -> construct_dom0 -> dom0_construct_pv/pvh_load_kernel -> bzimage_parse -> decompress -> unzstd` to decompress the trusted dom0 kernel module at boot before `init_done()` frees `.init.*` sections.
- `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c` is compiled only under `CONFIG_LIBXC_MINIOS=y` (`tools/libs/guest/Makefile.common:58-66`), not in Qubes dom0 tools.
- No security lead and no `code-note` memory-safety defect were found in the 3 functions or the rest of `zstd_internal.h:1-376`.

## Models used (from session transcript)

- Investigation, reachability class check, source and memory-safety audit (items `a`-`l`), ledger writing, and internal lane notes: `ai-gateway/gemini/gemini-4-neon` (`xhigh`), no refusal fallbacks.
- Scope note: defensive source review only; no fix code, patch, or public user-facing prose was generated or queued.
