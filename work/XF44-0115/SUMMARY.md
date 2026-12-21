# Summary — XF44-0115 (`X44-0115`, `xen/arch/x86/mm.c:5851-6701`, tree `r44`)

## Counts
- Total functions: 20
- clean: 6 (`ioremap`, `perdomain_l1e_needs_freeing`, `destroy_perdomain_mapping`, `free_perdomain_mappings`, `paging_invlpg`, `get_upper_mfn_bound`)
- lead: 1 (`__set_fixmap`)
- unreachable: 12 (`modify_xen_mappings`, `destroy_xen_mappings`, `modify_xen_mappings_lite`, `__set_fixmap_x`, `arch_vmap_virt_end`, `ioremap_wc`, `create_perdomain_mapping`, `write_sss_token`, `memguard_guard_stack`, `memguard_unguard_stack`, `get_platform_badpages`, `write_32bit_pse_identmap`)
- not-built: 1 (`build_assertions`, static `__init __maybe_unused` `BUILD_BUG_ON` container with zero callers; `built=no` in `chunks/X44-0115.tsv`)

## Leads by confidence
- Medium defect / low trigger under Qubes defaults:
  - `X44-0115-01` (`xen/arch/x86/mm.c:6221`, `__set_fixmap`): discards the `int` return code of `map_pages_to_xen(__fix_to_virt(idx), _mfn(mfn), 1, flags)`. Under Qubes `.config` (`CONFIG_XHCI=y`), `FIX_MSIX_IO_RESERV_BASE..END` spans `455..966`, so 455 MSI-X fixmap slots (`idx = 512..966`) lie outside the statically populated `l1_fixmap` (`boot/x86_64.S:164`) and require runtime L1 allocation via `virt_to_xen_l1e()`. If that allocation fails with `-ENOMEM` on a PV64 stub domain's `PHYSDEVOP_map_pirq` call (`XSM_DM_PRIV` -> `msix_get_fixmap` -> `set_fixmap_nocache`), `msix_get_fixmap()` stores the unmapped slot index and returns it, and `msix_capability_init()` (`msi.c:888`) immediately dereferences the unmapped VA via `writel()`, causing a fatal ring-0 Xen page fault. Same code exists in `r43` and newest upstream Xen (`4.23-unstable`).

## Scope note cross-check
`scope.tsv` lists `xen/arch/x86/mm.c` as class `G` (`XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`). Class `G` is accurate for this chunk, though none of the 20 functions here are reached through `XENMEM_*`: guest reachability is via `PHYSDEVOP_map_pirq`/`unmap_pirq` from a PV64 stub domain (`__set_fixmap`), HVM/PVH `INVLPG`/`INVPCID`/`INVLPGA` emulation or intercepts and PV64 `MMUEXT_INVLPG_LOCAL` / `HYPERVISOR_update_va_mapping` (`paging_invlpg`), PV64 CPUID leaf `0x40000005` (`get_upper_mfn_bound`), lazy MMIO traps on XHCI DbC / vPCI MSI-X pages (`ioremap`), and PV64 GDT/LDT teardown (`perdomain_l1e_needs_freeing`, `destroy_perdomain_mapping`, `free_perdomain_mappings`).

## Verification
- `ledger_check.py X44-0115 LEDGER.tsv`: `OK X44-0115 rows=20`
- `LEDGER.times`: 20 sequential UTC timestamps recorded incrementally per function.
- Source review only (no lab tests, no PoC/exploit code, no patches written, no judge queue items created).

## Models used
- All steps (metadata inspection, sequential source review of all 20 functions, `LEDGER.tsv` / `CHECKLIST.md` / `FINDINGS.md` / `SUMMARY.md` authoring, duplicate/variant/r43 checks): `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning), confirmed from session transcript (`64` assistant messages on `gemini/gemini-4-neon`, zero refusal fallbacks).
