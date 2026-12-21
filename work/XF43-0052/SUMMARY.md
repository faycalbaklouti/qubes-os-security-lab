# Summary — XF43-0052 (Chunk X43-0052)

- **Chunk:** `X43-0052` | **Tree:** `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9) | **Class:** `G` (`G08 passthrough and IOMMU`)
- **Files reviewed:**
  - `xen/drivers/passthrough/vtd/x86/ats.c:1-170` (4 functions)
  - `xen/drivers/passthrough/vtd/x86/vtd.c:1-48` (2 functions)

## Function Verdict Counts

- `functions`: 6
- `clean`: 2 (`map_vtd_domain_page`, `unmap_vtd_domain_page`)
- `lead`: 4 (`find_ats_dev_drhd`, `ats_device`, `device_in_domain`, `dev_invalidate_iotlb`)
- `unreachable`: 0
- `not-built`: 0

## Leads by Confidence

All four leads require the non-default Xen boot option `ats=1` (`ats_enabled == true`), which defaults to `false` in Xen and Qubes OS (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779,783`) and carries an upstream warning in `docs/misc/xen-command-line.pandoc:230-231`.

1. **X43-0052-02** (`xen/drivers/passthrough/vtd/x86/ats.c:132`, `device_in_domain` / `dev_invalidate_iotlb`) — **NEW**, `defect: high`, `trigger under Qubes defaults: low`
   - `domain_context_mapping_one()` (`vtd/iommu.c:1590,1645`) overwrites `*context` with `new_did` and `CONTEXT_TT_DEV_IOTLB` before calling `iommu_flush_iotlb_dsi(iommu, prev_did, ...)`. `dev_invalidate_iotlb(DMA_TLB_DSI_FLUSH)` filters `iommu->ats_devices` through `device_in_domain(iommu, pdev, prev_did)`, which reads the already-updated context entry (`new_did != prev_did`), returns `false`, and skips `qinval_device_iotlb_sync()`. `enable_ats_device()` is a no-op when `ATS_ENABLE` remains set (e.g., Qubes `no-strict-reset=True` assignment from dom0, or driver-domain crash/shutdown into `dom_io` quarantine with RMRR / `scratch-page`), leaving stale Device-TLB (ATC) HPA translations usable across dom0/domain/quarantine boundaries. Present in `r43`, `r44` (`vtd/qinval.c:286-381`), and upstream `dev-qubes` `119f9b8f47`, with a confirmed AMD IOMMU variant in `xen/drivers/passthrough/amd/pci_amd_iommu.c:277-284`. Not previously reported in `/srv/qubes-lab/tracker`.

2. **X43-0052-01** (`xen/drivers/passthrough/vtd/x86/ats.c:124`, `dev_invalidate_iotlb`) — **duplicate of `X44-0167-03` / `V-016-03`**, `defect: high`, `trigger under Qubes defaults: low`
   - Traverses `&iommu->ats_devices` via `list_for_each_entry_safe()` without holding `pcidevs_lock` or using RCU (caller `iommu_flush_iotlb()` explicitly holds no `pcidevs_lock`), racing with `enable_ats_device()` (`list_add`), `disable_ats_device()` (`list_del` writing `LIST_POISON1`/`LIST_POISON2`), and `pci_remove_device()` (`free_pdev`), causing a Xen page fault or `struct pci_dev` UAF. Present in `r43`, `r44` (`vtd/qinval.c:333`), and upstream `119f9b8f47`.

3. **X43-0052-04** (`xen/drivers/passthrough/vtd/x86/ats.c:65`, `ats_device` + `vtd/iommu.c:1993`) — **extends `X44-0159-03` with live trigger**, `defect: high`, `trigger under Qubes defaults: low`
   - `ats_device()` reports static PCIe ATS capability presence (and mutates `ats_dev_drhd_units`/`flush_dev_iotlb` even on unmap) rather than enabled/linked state. Because `domain_context_unmap_one()` returns `0` when `!context_present(*context)` (`vtd/iommu.c:1904-1909`), removing a non-RMRR ATS device that was already unmapped into basic quarantine (`dom_io`, `QUARANTINE_SKIP`) after driver-domain teardown calls `disable_ats_device()` a second time -> deterministic `LIST_POISON` dereference in `list_del(&pdev->ats.list)` without relying on the dead `-ETIMEDOUT` path (`iommu_dev_iotlb_flush_timeout()`). Present in `r43`, `r44` (`vtd/iommu.c:1460-1485,1970-1971`), and upstream `119f9b8f47`.

4. **X43-0052-03** (`xen/drivers/passthrough/vtd/x86/ats.c:73`, `ats_device` / `find_ats_dev_drhd`) — **r43-only (fixed upstream by `050db33837`)**, `defect: medium`, `trigger under Qubes defaults: low`
   - Unsynchronized `xmalloc` + shallow copy + `list_add_tail(&ats_drhd->list, &ats_dev_drhd_units)` under `pcidevs_lock` only races with lockless `find_ats_dev_drhd()` in `iommu_flush_iotlb()`. In addition, `ats_device()` returning `-ENOMEM` is silently discarded by `domain_context_mapping()` (`vtd/iommu.c:1779`), leaving `pdev->ats.cap_pos == 0` until a later `domain_context_unmap()` calls `disable_ats_device()` and panics at `BUG_ON(!pdev->ats.cap_pos)`. Fixed in `r44` and upstream by commit `050db33837`.

## `scope.tsv` Reachability Check

- `xen/drivers/passthrough/vtd/x86/ats.c`: Class `G` holds technically because `iommu_flush_iotlb()` calls `find_ats_dev_drhd()` unconditionally even when `ats=0`, but the generic note wrongly attributes stub-domain pirq/MSI binding, EOI, MSI-X writes, and interrupts to `ats.c`, and omits that `ats_enabled == false` by default makes `device_in_domain()` and `dev_invalidate_iotlb()` unreachable under Qubes defaults.
- `xen/drivers/passthrough/vtd/x86/vtd.c`: Class `G` is accurate (`map_vtd_domain_page` / `unmap_vtd_domain_page` are reached via driver-domain IOMMU page-table/QI ops and stub-domain `intremap.c` MSI/pirq setup); line 38 (`iommu_inclusive_mapping`) is boot-time dom0-only.

## Model Record (from session transcript)

- Source review, caller/callee tracing, bug-class checklist, upstream/r44/tracker duplicate verification, variant search (`xenidx.py`), and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript, zero refusal fallbacks).
- No fix code or public prose was written (defensive source audit only).
