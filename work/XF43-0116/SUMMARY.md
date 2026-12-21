# Summary - XF43-0116 (`X43-0116`)

## Scope
- **Chunk:** `X43-0116` (`xen/common/efi/boot.c:1261-1936`, 676 lines, 6 functions, all `built=yes`)
- **Tree:** `r43` (Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9, Qubes patches `200`, `201`, `202`, `620` touching `xen/common/efi/boot.c`)
- **Setup class:** `BOOT`
- **Reviewed class:** `BOOT` (`0` class changes; all 6 functions are `__init` boot-only code freed in `init_done()` at `xen/arch/x86/setup.c:734-777`, with no guest, stub-domain, or driver-domain reachability)

## Counts
- **Functions reviewed:** `6`
- **clean:** `0`
- **lead:** `1` (`efi_start` — `0` security leads, `2` boot-only memory-safety `code-note` leads)
- **unreachable:** `5` (`parse_efi_param`, `copy_mapping`, `ram_range_valid`, `rt_range_valid`, `efi_init_memory` — all boot only)
- **not-built:** `0`
- **Class changes:** `0`
- **Ledger gate (`ledger_check.py X43-0116 LEDGER.tsv`):** `OK X43-0116 rows=6`

## Leads
1. `X43-0116-01` (`xen/common/efi/boot.c:1428`, `code-note`, `defect: medium`, `trigger under Qubes defaults: low`): `efi_start()` calls `efi_bs->FreePages(cfg.addr, PFN_UP(cfg.size))` in the `[global] chain=` loop before `s2w(&name)` (`1431`) and subsequent `section.s` lookups (`1420, 1442, 1455, 1465, 1473, 1476, 1482, 1490, 1505`), causing use-after-free of freed `cfg` pages. Still present in `r44` (`X44-0350-01`) and upstream `dev-qubes` (`119f9b8f47`).
2. `X43-0116-02` (`xen/common/efi/boot.c:1398`, `code-note`, `defect: low`, `trigger under Qubes defaults: low`): `efi_start()` calls `wstrcpy(tail, L".cfg")` without checking remaining space in `get_parent_handle()`'s `static CHAR16 buffer[512]`, causing a 2-to-6-byte `.init.data` out-of-bounds write for 509-511 `CHAR16` UEFI image paths ending in a short `.`/`-`/`_` suffix. Still present in `r44` (`X44-0350-02`) and upstream `dev-qubes` (`119f9b8f47`).

## Additional notes (non-memory-safety / cross-chunk)
- `copy_mapping()` (`boot.c:1627-1632`) assumes 1 GiB / 512 GiB alignment when stepping `next` and unmapping `l3dst`/`l3src`, whereas `efi_init_memory()` (`boot.c:1851`) passes page-aligned `PFN_DOWN(desc->PhysicalStart)`. This can skip a 1 GiB L3 slot or reuse stale L3 pointers across a 512 GiB boundary (mapping logic bug, no C buffer OOB/UAF).
- `efi_init_memory()` (`boot.c:1705-1723, 1841-1855`) updates `l1tf_safe_maddr` before `if ( len == 0 ) continue;` and after `init_speculation_mitigations()` (`setup.c:1923` vs `1937`), and its second loop omits `efi_memory_descriptor_len()` (masked under Qubes `CONFIG_EFI_SET_VIRTUAL_ADDRESS_MAP=y`) and `map_res` (`EfiReservedMemoryType` from Qubes patch `0201`).
- Cross-chunk `X43-0115` defects reached via `efi_start()` calls: `get_argv()` (`boot.c:330-336`, called at `1303, 1310`) omits `size -= *offset` on pass 2 for `EFI_LOAD_OPTION` (logged for `r44` as `X44-0349-01`); `r43` `read_file()`/`pre_parse()`/`get_value()` lack upstream `df75f77092` NUL-termination for config files without a trailing newline.

## Model record (from session transcript)
- **Transcript file:** `/root/.omo/agent/sessions/--srv-lanes-XF43-0116--/2026-12-21T08-15-59-589Z_01a297ab-f865-7d96-8e97-022e69204cdb.jsonl`
- **Model used for all steps (class check, line-by-line source audit, upstream/tracker duplicate & variant checks, ledger generation, gate verification, and deliverable writing):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Refusal fallbacks:** none
- **Subagents spawned:** none
