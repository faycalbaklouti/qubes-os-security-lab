# Summary for XF44-0276 (X44-0276)

- Chunk: `X44-0276` (`r44`, class `D0`, `xen/arch/x86/efi/runtime.h:1-24`)
- Counts:
  - Total functions: 1
  - `clean`: 0
  - `lead`: 0
  - `unreachable`: 1 (`efi_update_l4_pgtable`, lines 12-21, `built=yes`)
  - `not-built`: 0
  - Class changes: 0 (stays `D0`)
  - Leads by confidence: none (0 high, 0 medium, 0 low)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0276 LEDGER.tsv` -> `OK X44-0276 rows=1` (exit 0)

## Review findings

- `efi_update_l4_pgtable(unsigned int l4idx, l4_pgentry_t l4e)` has a single caller in Xen: `virt_to_xen_l3e(v)` (`xen/arch/x86/mm.c:5273`), executed only when `idle_pg_table[l4_table_offset(v)]` is not yet `_PAGE_PRESENT`.
- Guest-reachable `vmap()`/`vmalloc()`/`ioremap()`/`vunmap()`/`vmap_to_mfn()` calls only address PML4 slot 261 (`VMAP_VIRT_START..VMAP_VIRT_END`), which is statically `_PAGE_PRESENT` from `xen/arch/x86/boot/x86_64.S:205-206` and never cleared, so they never reach `efi_update_l4_pgtable()`.
- Post-boot paths that can install a new L4 entry in `idle_pg_table[]` after `efi_init_memory()` sets `efi_l4_mfn` are dom0-only under Qubes OS defaults (`CONFIG_XSM` disabled, dummy policy): `do_platform_op(XENPF_mem_hotadd)` (`xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:254`) and `do_physdev_op(PHYSDEVOP_pci_mmcfg_reserved)` (`xsm_resource_setup_misc(XSM_PRIV)` at `physdev.c:530` and `is_hardware_domain(currd)` for HVM at `hvm/hypercall.c:86-93`).
- No memory-safety bug was found in `efi_update_l4_pgtable()`: `l4idx` is masked to 0..511 by `l4_table_offset(v)`, `efi_l4_mfn` is set once at boot and never freed, post-boot updates hold `map_pgdir_lock`, `map_domain_page()` is unconditionally paired with `unmap_domain_page()`, and `l4e_write()` performs an atomic 64-bit write.
- Upstream check: `r43` has the identical function body (`xen/arch/x86/efi/runtime.h:9-18`), upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen/xen/arch/x86/efi/runtime.h`) is byte-identical to `r44`, and `xsa-history.tsv` records no XSAs for this file.

## Model record (from session transcript)

- Transcript: `2026-12-21T06-30-30-444Z_01a2974b-652c-7f0d-863d-cf29d5456378.jsonl`
- Finding / source review / reachability check / verification / ledger and notes: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), no refusal fallback.
