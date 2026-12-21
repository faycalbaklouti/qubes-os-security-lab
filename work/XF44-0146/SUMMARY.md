# Summary — Lane XF44-0146 (Chunk X44-0146)

- **Chunk:** `X44-0146` | tree `r44` | class `G` (`G08 passthrough and IOMMU`) | `xen/arch/x86/irq.c:2976-3083` (108 lines, 2 functions)
- **Scope note check (`scope.tsv`):** `scope.tsv` marks `xen/arch/x86/irq.c` as class `G` (`"pirq and MSI binding from the stub domain"`). Confirmed in code: both functions in `X44-0146` are called by `physdev_map_pirq()` (`xen/arch/x86/physdev.c:120,126`) behind `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:112`), which permits any PV64 Linux stub domain (`src->target == d`, even for an HVM qube without PCI passthrough) to invoke them on its target HVM domain `d`. Driver domains (`sys-net`/`sys-usb`, `target == NULL`) and ordinary PVH/HVM qubes do not pass `XSM_DM_PRIV`; the two other callers (`vioapic_hwdom_map_gsi` at `vioapic.c:191` and `vpci_msi_enable` at `vmsi.c:914`) are hardware-domain-only (`is_hardware_domain` / `X86_EMU_VPCI`).

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions in chunk | 2 |
| `clean` | 0 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

- `allocate_and_map_gsi_pirq` (`xen/arch/x86/irq.c:2977-3018`): `lead` (`X44-0146-01`)
- `allocate_and_map_msi_pirq` (`xen/arch/x86/irq.c:3020-3083`): `lead` (`X44-0146-01`, `X44-0146-02`, `X44-0146-03`, `X44-0146-04`)

## Leads by Confidence

| Lead ID | Location | Defect | Trigger under Qubes defaults | Summary | Prior / Sibling Overlap |
|---|---|---|---|---|---|
| `X44-0146-01` | `xen/arch/x86/irq.c:3003` (also `:3057`) | `high` | `high` | `allocate_and_map_gsi_pirq()` and `allocate_and_map_msi_pirq()` accept `*pirq_p == 0`, colliding with `domain_irq_to_pirq()`'s `0` unmapped sentinel and `unmap_domain_pirq()`'s `-pirq` (`-0 == 0`) forced-unbind sentinel, allowing dual GSI mapping or premature MSI IRQ reuse that deletes a live `d->arch.irq_pirq` slot and triggers a hypervisor NULL dereference in `clear_domain_irq_pirq()` on unmap/teardown. | Mentioned only in unverified calibration scoring note (`C-0001-03`); no advisory or upstream submission. |
| `X44-0146-02` | `xen/arch/x86/irq.c:3070` | `high` | `high` | `allocate_and_map_msi_pirq()` allocates a dynamic host IRQ and x86 CPU vector via `create_irq(NUMA_NO_NODE, true)` (`:3036`), then skips `destroy_irq(irq)` when `map_domain_pirq()` returns `0` for an already-mapped target `pirq` (`old_irq > 0 && old_irq != irq`, including ISA cascade `pirq = 2` pre-mapped on every x86 HVM domain by `init_domain_irq_mapping()`), permanently leaking global host IRQs and x86 vectors across domain destruction. | Sibling finder lane `XF44-0011` (`LEAD X44-0011-02` on caller `physdev_map_pirq`); not in `advisories/` or `docs/submissions.md`. |
| `X44-0146-03` | `xen/arch/x86/irq.c:3057` | `high` | `high` | `allocate_and_map_msi_pirq()` forwards `*pirq_p >= 0` and `&msi->entry_nr` for `MAP_PIRQ_TYPE_MULTI_MSI` without validating `msi->entry_nr` or contiguous `pirq` bounds, bypassing `allocate_pirq()`'s `if ( pirq < 0 )` checks (`entry_nr == 0` -> `alloc_msi_entry(0)` `ZERO_BLOCK_PTR` `#GP` crash; `entry_nr >= 2` -> `pirq + nr >= d->nr_pirqs` or overwrite of mapped `pirq` -> `BUG_ON` at `irq.c:2475-2476`). | Previously found and live-reproduced in `EXP-U39-03` (attributed to `allocate_pirq()` in chunk `X44-0145`); not yet in `docs/submissions.md`. |
| `X44-0146-04` | `xen/arch/x86/irq.c:3036` | `high` | `low` | `allocate_and_map_msi_pirq()` runs `create_irq(NUMA_NO_NODE, true)` (granting `current->domain->irq_caps`) and error-path `destroy_irq(irq)` outside `d->event_lock`; on a `>= 2`-vCPU caller, a concurrent `MAP_PIRQ_TYPE_MSI` call passing `index = irq` maps `irq` before `destroy_irq(irq)` resets `desc->msi_desc = NULL` and `desc->arch.used = IRQ_UNUSED` (`trigger: low` because `libxl__spawn_stub_dm()` sets stubdom `max_vcpus = 1` at `tools/libs/light/libxl_dm.c:2085`). | None found. |

## Models Used (from Session Transcript)

- **Chunk reading, `allocate_and_map_gsi_pirq` audit & ledger row, initial `allocate_and_map_msi_pirq` read & callee tracing:** `ai-gateway/gemini/gemini-4-neon` (xhigh)
- **`allocate_and_map_msi_pirq` completion & ledger row, XSA/r43/upstream/tracker duplicate checks, `xenidx.py` variant checks, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `ledger_check.py` verification (after provider fallback):** `ai-gateway/gemini/gemini-4-carbon`
