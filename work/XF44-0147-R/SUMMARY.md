# Summary — XF44-0147-R (Chunk X44-0147, `xen/arch/x86/msi.c:1-1443`, tree `r44`)

Fresh, exhaustive source-order defensive audit (redo) of all 46 functions in chunk `X44-0147` (`xen/arch/x86/msi.c:1-1443`, tree `r44`, class `G`), with special attention to `_pci_cleanup_msix` and all MSI/MSI-X lifecycle, masking, and locking interactions.

## Counts

| Category | Count |
|---|---:|
| Total functions in chunk (`chunks/X44-0147.tsv`) | 46 |
| `clean` | 29 |
| `lead` (functions tagged `lead` in `LEDGER.tsv`) | 9 |
| `unreachable` | 8 |
| `not-built` | 0 |
| Distinct leads in `FINDINGS.md` | 8 |

- Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0147 LEDGER.tsv` -> `OK X44-0147 rows=46`.
- Live timestamps: `LEDGER.times` records 46 monotonic UTC timestamps matching `LEDGER.tsv` in source order (`2026-12-21T08:24:17Z` to `2026-12-21T08:40:11Z`).
- `scope.tsv` check: class `G` is confirmed. Beyond the note in `scope.tsv`, two additional guest/stubdom paths reach `msi.c`: (1) stubdom `XEN_DOMCTL_bind_pt_irq` / `XEN_DOMCTL_unbind_pt_irq` (`XSM_DM_PRIV`) into `guest_mask_msi_irq()`, and (2) dom0 PV `xen-pciback` config-space writes proxied for the stubdom (`allow_interrupt_control`) into `pci_msi_conf_write_intercept()`. Eight functions (`msi_get_mask_bit`, `pci_prepare_msix`, `msi_free_irqs`, `pci_cleanup_msi`, `disable_msi`, `pci_disable_msi_all`, `pci_reset_msix_state`, `early_msi_init`) are strictly dom0-only (`XSM_PRIV`), debug-keyhandler, shutdown/crash, or boot-only (`__init`).

## Leads by Confidence

### High defect / High trigger under Qubes defaults
1. **`X44-0147R-01`** (`xen/arch/x86/msi.c:1093`, `_pci_cleanup_msix` / `__pci_enable_msi` / `__pci_disable_msix`) — Unchecked `!--msix->used_entries` decrement triggered repeatedly on an unlinked `old_desc` via stubdom `PHYSDEVOP_map_pirq(table_base=0)`: removes `msix->table` and `msix->pba` from `mmio_ro_ranges` while MSI-X entries remain active (allowing writable mapping of the physical MSI-X table by stubdom or HVM guest), calls `msix_put_fixmap()` (`clear_fixmap` + `msix_fixmap_free`) before zeroing `adj_access_idx` and without RCU synchronization against `vmsi.c` `adjacent_read`/`adjacent_write` (Ring 0 `#PF` crash or cross-device fixmap access on non-page-aligned tables), and underflows `unsigned int used_entries` from `0` to `UINT_MAX`. *Status:* unfixed in newest upstream (`4.23-unstable`) and present in `r43`; partial overlap with tracker `87-LOW` (which tested single-call `-ENODATA` DoS only; `UINT_MAX` underflow, MSI-X-only device reach, and `adj_access_idx` fixmap UAF/crash race are novel).
2. **`X44-0147R-02`** (`xen/arch/x86/msi.c:1278`, `pci_msi_conf_write_intercept` / `pci_restore_msi_state` / `physdev_map_pirq`) — Locking mismatch introduced by commit `4f78438b45`: `physdev_map_pirq()` (`physdev.c:125`) mutates and frees `pdev->msi_list` entries holding only `read_lock(&d->pci_lock)` + `write_lock(&d->event_lock)` without `pcidevs_lock()`, while `pci_msi_conf_write_intercept()` (`pci.c:94`) and `pci_restore_msi_state()` (`physdev.c:569,585`) traverse and dereference `pdev->msi_list` holding only `pcidevs_lock()`. Causes concurrent list corruption, Ring 0 UAF on `struct msi_desc`, out-of-bounds `irq_desc[-1]` indexing in `pci_restore_msi_state()`, and unlocked bitfield RMW on `entry->msi_attrib`. *Status:* novel (no tracker hits), unfixed in newest upstream (`4.23-unstable`), present in `r43`.
3. **`X44-0147R-03`** (`xen/arch/x86/msi.c:425`, `guest_mask_msi_irq`) — Unchecked `desc->msi_desc` dereference reachable from stubdom via a single `XEN_DOMCTL_unbind_pt_irq(PT_IRQ_TYPE_MSI, machine_irq=<GSI pirq>)` (`hvm.c:611`, before any `pirq_dpci` or `pirq_guest_unbind` check, bypassing the `-EBUSY` shared-GSI rejection that blocked `bind_pt_irq` on shipped Qubes OS) as well as `XEN_DOMCTL_bind_pt_irq` (`hvm.c:406`). Immediate Ring 0 NULL pointer dereference host crash. *Status:* unfixed in newest upstream (`4.23-unstable`), present in `r43`; partial overlap with `proofs/xenproject__xen__pt-irq-msi-type-checks/` bug `04` (which only tested `bind_pt_irq` and hit `-EBUSY` on shipped Qubes; the single-call `unbind_pt_irq` crash bypass is novel).
4. **`X44-0147R-04`** (`xen/arch/x86/msi.c:363`, `msi_set_mask_bit` / `__pci_disable_msix`) — Incomplete XSA-129/XSA-237 fallback: lines `363` and `1142` check `!(control & PCI_MSIX_FLAGS_MASKALL)` instead of `!maskall`. When `guest_maskall` has already set hardware `MASKALL` and `PCI_COMMAND_MEMORY` is cleared, Xen fails to latch `host_maskall = true` when masking, shutting down, or disabling/unmapping an MSI-X vector; clearing `guest_maskall` later unmasks the vector in hardware. *Status:* novel (no tracker hits), unfixed in newest upstream (`4.23-unstable`), present in `r43`.

### High defect / Medium trigger under Qubes defaults
5. **`X44-0147R-06`** (`xen/arch/x86/msi.c:1085`, `__pci_enable_msix` / `pci_restore_msi_state`) — `__pci_enable_msix()` calls `__pci_disable_msi(old_desc)` without unlinking `old_desc`, allowing mixed MSI and MSI-X descriptors on `pdev->msi_list` (and does not reject duplicate `entry_nr` mappings). When dom0 runs `pci_restore_msi_state()` (e.g., S3 resume), `ASSERT(!type || type == entry->msi_attrib.type)` (`:1373`) fails in debug builds; in release builds `:1380` skips MSI-X setup and `memory_decoded()` check, allowing `BUG()` at `:1404` or writing the MSI control register value into `msix_control_reg(pos)` at `:1431`. *Status:* novel (no tracker hits), unfixed in newest upstream (`4.23-unstable`), present in `r43`.

### Medium defect / High or Medium trigger under Qubes defaults
6. **`X44-0147R-07`** (`xen/arch/x86/msi.c:780`, `msix_capability_init`) — All five early error paths (`:784`, `:794`, `:828`, `:858`, `:883`) fail to restore `msix->host_maskall` after setting it to `1` at `:775`, permanently latching `MASKALL` on the device until reset/reboot. *Status:* duplicate of `proofs/xenproject__xen__msix-host-maskall-leak/`, unfixed in newest upstream (`4.23-unstable`), present in `r43`.
7. **`X44-0147R-05`** (`xen/arch/x86/msi.c:339`, `msi_set_mask_bit`) — Unlocked per-device RMW race on `pdev->msix->host_maskall`, `warned_*`, and `msix_control_reg(pos)` across concurrent vectors (holding only per-IRQ `desc->lock`) and against `setup_msi_irq()` (`:509-521`). *Status:* novel (no tracker hits), unfixed in newest upstream (`4.23-unstable`), present in `r43`.

### High defect / Low trigger under Qubes defaults
8. **`X44-0147R-08`** (`xen/arch/x86/msi.c:848`, `msix_capability_init`) — `msix->pba.last` adds `BITS_TO_LONGS(msix->nr_entries) - 1` (longs, missing `* sizeof(long)`) to byte address `pba_paddr`, omitting tail pages of a multi-page PBA from `mmio_ro_ranges` and `vmsi.c` PBA overlap checks. *Status:* duplicate of `docs/audits/exp-u39-2026-12-14.md:68` (item 11), unfixed in newest upstream (`4.23-unstable`), present in `r43`.

### Non-security / dom0-only clear bug noted
- `pci_prepare_msix()` (`xen/arch/x86/msi.c:1168`, `XSM_PRIV` dom0-only): dereferences `pdev->msix->used_entries` without checking `pdev->msix != NULL`; if dom0 invokes `PHYSDEVOP_prepare_msix` or `PHYSDEVOP_release_msix` on a PCI device without an MSI-X capability, Xen hits a Ring 0 NULL pointer dereference.

## Model Record (from session transcript)

- Source audit, live ledger, bug-class checklist, upstream/`r43`/tracker duplicate checks, `xenidx.py` variant search, and internal lane documentation (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No submitted code or public prose was written in this lane.
