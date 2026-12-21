# Summary — XF44-0350

## Scope

- **Chunk:** `X44-0350`
- **Tree:** `r44` (Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, Qubes patches `200`, `201`, `202`, `618` touching `xen/common/efi/boot.c`)
- **Upstream reference checked:** `/srv/qubes-lab/repos/xen` `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd` (`4.23-dev-636-g119f9b8f47`)
- **Span:** `xen/common/efi/boot.c:1429-2097` (669 lines, 6 functions, all `built=yes`)
- **Initial class:** `BOOT`
- **Final class:** `BOOT` (`0` class changes)

## Counts

- **Total functions:** 6
- **clean:** 0
- **lead:** 1 (`efi_start`, 0 security leads, 2 boot-only memory-safety `code-note` leads)
- **unreachable:** 5 (`parse_efi_param`, `copy_mapping`, `ram_range_valid`, `rt_range_valid`, `efi_init_memory` — all boot only)
- **not-built:** 0
- **Leads filed:** 2 (`X44-0350-01` [`defect: medium`, `trigger under Qubes defaults: low`], `X44-0350-02` [`defect: low`, `trigger under Qubes defaults: low`]; both `code-note`, not security)
- **Class changes:** 0

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0350 LEDGER.tsv`: `OK X44-0350 rows=6` (exit code 0)

## Findings and review notes

- **Class verification:** All 6 functions are `__init` boot-only routines freed by `init_done()` (`xen/arch/x86/setup.c:853-872`) before any untrusted domain exists. Runtime consumers of `efi_l4_mfn` and `efi_memmap` (`efi_rs_enter()`, `efi_get_info()`, `efi_runtime_call()`) are gated behind `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:254`, dom0-only under Qubes' `!CONFIG_XSM` dummy policy). No untrusted HVM/PVH qube, PV stub domain, or driver domain can reach or supply input to any function in this chunk.
- **Memory-safety `code-note` leads (boot only, not security):**
  - `X44-0350-01` (`xen/common/efi/boot.c:1588`): `efi_start()` calls `free_cfg()` in the `chain=` loop before `s2w(&name)` (`1590`) and subsequent `section.s` lookups (`1582,1601,1620,1631,1640,1643,1649,1657,1672`) read from the freed `cfg` pages.
  - `X44-0350-02` (`xen/common/efi/boot.c:1559`): `efi_start()` calls `wstrcpy(tail, L".cfg")` without checking remaining space in `get_parent_handle()`'s `static CHAR16 buffer[512]`, allowing a 2-to-6-byte `.init.data` out-of-bounds write for 509-511 `CHAR16` UEFI image paths ending in a short `.`/`-`/`_` tail.
- **Non-memory-safety boot/mapping notes (not filed as leads):**
  - `copy_mapping()` (`boot.c:1788-1792`) assumes 1 GiB / 512 GiB alignment when stepping `next = mfn + (1UL << (L3_PAGETABLE_SHIFT - PAGE_SHIFT))` and checking `!(mfn & ((1UL << (L4_PAGETABLE_SHIFT - PAGE_SHIFT)) - 1))`, whereas `efi_init_memory()` (`boot.c:2012`) passes page-aligned `PFN_DOWN(desc->PhysicalStart)`. A runtime descriptor crossing a 1 GiB boundary with size <= 1 GiB skips the upper 1 GiB L3 slot, and one spanning > 1 GiB across a 512 GiB boundary reuses the previous L4 slot's `l3dst`/`l3src` pointers.
  - `efi_init_memory()` (`boot.c:1872-1877`) updates `l1tf_safe_maddr` before the `if ( len == 0 )` validation check (fail-safe or no-op on overflow) and after `init_speculation_mitigations()` has already logged `l1tf_safe_maddr` (`setup.c:2088` vs `2102`), though `__ro_after_init` remains writable until `init_done()` so runtime `is_l1tf_safe_maddr()` sees the updated value.
  - Qubes patch `201` maps `EfiReservedMemoryType` into the directmap in loop 1 (`boot.c:1915-1918`) without adding a matching `map_res` branch to loop 2 (`boot.c:2006-2009`).

## Model record (from session transcript)

- **Source review, class verification, bug-class audit, duplicate/variant checks, and deliverable authoring:** `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 100% of assistant turns in session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0350--/2026-12-21T07-40-08-623Z_01a2978b-262f-7d2d-bfd9-e2d32325abba.jsonl`, no refusal fallbacks).
