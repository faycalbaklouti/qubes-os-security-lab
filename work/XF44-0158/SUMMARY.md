# Summary — XF44-0158 (Chunk `X44-0158`)

- **Chunk:** `X44-0158` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main`) | class `G` | `xen/drivers/passthrough/amd/pci_amd_iommu.c:1-799`
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0158 LEDGER.tsv` -> `OK X44-0158 rows=22`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 22 |
| `clean` | 8 |
| `lead` | 4 |
| `unreachable` | 10 |
| `not-built` | 0 |

The 4 `lead` functions (`find_iommu_for_device`, `amd_iommu_disable_domain_device`, `reassign_device`, `amd_iommu_remove_device`) yielded **5 distinct leads** (`reassign_device` carries two independent defects).

## Leads by Confidence

### Highest priority / Qubes-default relevant
1. **`X44-0158-01`** (`pci_amd_iommu.c:48`, `find_iommu_for_device`) — `defect: high`, `trigger under Qubes defaults: medium`
   - Lockless fallback copies `ivrs_mappings[bd0]` into `ivrs_mappings[sbdf.bdf]` without a lock or `smp_wmb()`/`write_atomic()`, bitwise-copying live `spinlock_t intremap_lock` (permanent deadlock if `bd0` holds it) and shallow-copying `bd0`'s `intremap_table`/`intremap_inuse` while splitting `dte_requestor_id = sbdf.bdf`. This breaks XSA-36 per-device IRTE isolation (split locks on the same table/bitmap), causes `amd_iommu_add_device:606` to skip allocating a dedicated table and programming `dt[sbdf.bdf].it_root`, and causes UAF/double-free on removal. Any unprivileged guest reaches `find_iommu_for_device()` locklessly via `XENMEM_reserved_device_memory_map` (`memory.c:1995` -> `iommu_map.c:720`). Present identically in `r43` and upstream `dev-qubes` HEAD (`119f9b8f47`).

### High code defect, low trigger under Qubes defaults
2. **`X44-0158-02`** (`pci_amd_iommu.c:691`, `amd_iommu_remove_device`) — `defect: high`, `trigger under Qubes defaults: low`
   - `iommu_remove_device()` (`pci.c:1548-1567`) removes phantom functions before the base function, whereas `amd_iommu_free_intremap_table()` (`iommu_intr.c:580-586`) only zaps matching pointers forward (`bdf + i`), causing an immediate double-free of shared `intremap_inuse` and `intremap_table` when removing any boot-initialized phantom-function MSI/MSI-X device. Also leaves `dt[bdf].it_root` dangling without clearing or flushing. Trigger requires dom0 `PHYSDEVOP_manage_pci_remove` (e.g., hot-unplug of a removable PCIe device). Present identically in `r43` and upstream HEAD.

### Medium code defect, low trigger under Qubes defaults (non-default Xen boot options)
3. **`X44-0158-03`** (`pci_amd_iommu.c:420`, `amd_iommu_disable_domain_device`) — `defect: medium`, `trigger under Qubes defaults: low`
   - Under `ats=1`, calls `disable_ats_device(pdev)` whenever `pci_ats_device(pdev) && pci_ats_enabled(pdev)` without checking `use_ats()`/`pdev->ats.cap_pos` or `devfn == pdev->devfn`, hitting `BUG_ON(!pdev->ats.cap_pos)` (`ats.c:72`) if `ATS_ENABLE` is set on a `block_ats`/non-IOTLB device, or double `list_del(&pdev->ats.list)` across phantom functions / after `iommu_dev_iotlb_flush_timeout()`. Present in `r43` and upstream HEAD.
4. **`X44-0158-04`** (`pci_amd_iommu.c:479`, `reassign_device` + `amd_iommu_setup_domain_device:277`) — `defect: medium`, `trigger under Qubes defaults: low`
   - Under `ats=1`, in-place reassignment (`!QUARANTINE_SKIP(target, pdev)`) skips `amd_iommu_disable_domain_device()`, issues only DTE + IOMMU TLB flush (`amd_iommu_flush_device()`), and skips `amd_iommu_flush_iotlb()` at `:277` because `pci_ats_enabled(pdev)` is already true, leaving stale `source`-domain translations in the device's ATC. Present in `r43` and upstream HEAD (explicitly left out of XSA-442 because ATS is not security-supported).
5. **`X44-0158-05`** (`pci_amd_iommu.c:462`, `reassign_device`) — `defect: medium`, `trigger under Qubes defaults: low`
   - Unlike Intel VT-d (`vtd/iommu.c:2768-2777`), AMD `reassign_device()` never sets `untrusted_msi = true` under `CONFIG_PV=y` when `!iommu_intremap`, leaving `entry.S:464` (`entry_int80`) skipping `check_for_unexpected_msi(0x80)` if interrupt remapping is disabled (`iommu=no-intremap` or init fallback without `iommu=force`). Present in `r43` and upstream HEAD (noted as unhandled in commit `9cf1318a32`).

## Scope Note and Dom0-Only Notes
- `scope.tsv` omitted that any unprivileged PV/PVH/HVM guest (without passthrough devices) reaches `find_iommu_for_device()` via `HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map)` (`xen/common/memory.c:1995` -> `iommu_map.c:720`), while EOI does not enter `pci_amd_iommu.c`.
- Clear dom0-only bugs noted in `LEDGER.tsv` and `CHECKLIST.md` (not security leads under the threat model): missing `get_ivrs_mappings(seg)` NULL checks before `get_dma_requestor_id()` in `amd_iommu_assign_device:525-527` and `amd_iommu_group_id:703`; `source == d` phantom-function `unity_unmap` at `amd_iommu_assign_device:532` -> `reassign_device:509`; unlocked page-table walk across `process_pending_softirqs()` in debug keyhandler `'o'` (`amd_dump_page_tables:754` / `amd_dump_page_table_level:708`).

## Model Record (from session transcript)
- **All steps** (source audit of all 22 functions, bug-class checklist a–l, XSA history review, upstream duplicate check, `r43` diff, `xenidx.py` variant analysis, and writing `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 100% of assistant turns in session transcript, zero refusal fallbacks). No code patches or public-facing prose were written in this source-review-only finder lane.
