# Bug-Class Checklist — X43-0052

Chunk: `X43-0052` | Tree: `r43` (Xen 4.19.6 + Qubes release4.3 rel 9) | Files:
- `xen/drivers/passthrough/vtd/x86/ats.c:1-170` (`find_ats_dev_drhd`, `ats_device`, `device_in_domain`, `dev_invalidate_iotlb`, plus `static LIST_HEAD(ats_dev_drhd_units)` at line 31)
- `xen/drivers/passthrough/vtd/x86/vtd.c:1-48` (`map_vtd_domain_page`, `unmap_vtd_domain_page`, plus `boolean_param("iommu_inclusive_mapping", iommu_hwdom_inclusive)` at line 38)

## Scope Reachability Check (`scope.tsv`)

- `scope.tsv` assigns class `G` to both files with the note: "PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device".
- **`xen/drivers/passthrough/vtd/x86/ats.c`**: Class `G` is technically met because `iommu_flush_iotlb()` (`xen/drivers/passthrough/vtd/iommu.c:765`, invoked on driver-domain P2M/IOMMU map/unmap operations) calls `find_ats_dev_drhd(iommu)` unconditionally even with `ats=0`. However, the generic reachability note is inaccurate in two respects: (1) `ats.c` is unrelated to stub-domain pirq/MSI binding, EOI, MSI-X table writes, or device interrupts; (2) under Qubes OS defaults (`ats_enabled == false` in `xen/drivers/passthrough/ats.c:21`, no `ats=1` in `GRUB_CMDLINE_XEN_DEFAULT`), `ats_device()` exits immediately at `ats.c:49`, `ats_dev_drhd_units` remains empty, `find_ats_dev_drhd()` always returns `NULL`, and `device_in_domain()` and `dev_invalidate_iotlb()` are not executed at runtime unless `ats=1` is passed on the Xen command line.
- **`xen/drivers/passthrough/vtd/x86/vtd.c`**: Class `G` matches the code. `map_vtd_domain_page()` and `unmap_vtd_domain_page()` are invoked from VT-d DMA page-table map/unmap (`iommu.c`), Queued Invalidation (`qinval.c`), and interrupt remapping (`intremap.c`), which driver domains reach via P2M/grant/memory operations and stub domains reach via `PHYSDEVOP_map_pirq` / `XEN_DOMCTL_bind_pt_irq`. Line 38 (`iommu_inclusive_mapping`) is a boot-time-only dom0 parameter.

## Bug-Class Pass

### a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `ats_device()` (`ats.c:47,65,75`): `unsigned int pos` from `pci_find_ext_capability()` is `0` or a 12-bit PCIe extended capability offset (`0x100..0xffc`), which fits in positive `int` without sign-flip; error path returns `-ENOMEM` (`ats.c:71`), and callers test `> 0` or `<= 0` (`iommu.c:1779,1993,2388`).
- Checked `device_in_domain()` (`ats.c:93,96,97,100`): `root_entry[pdev->bus]` and `ctxt_entry[pdev->devfn]` index 256-entry 4 KiB pages (`sizeof(struct root_entry) == 16`, `sizeof(struct context_entry) == 16`) with `uint8_t` fields (`0..255`). Always in bounds.
- Checked `dev_invalidate_iotlb()` (`ats.c:138`): `(~0UL << PAGE_SHIFT_4K) & 0x7FFFFFFFFFFFFFFF` yields `0x7ffffffffffff000UL` on x86-64; shifted by `PAGE_SHIFT_4K` in `qinval.c:275`, this sets `hi.addr` bits `[62:12] = 1` and bit `63 = 0` per Intel VT-d Device-TLB global invalidation encoding.
- Checked `dev_invalidate_iotlb()` (`ats.c:146-156`): `sbit = size_order ? 1 : 0` prevents `size_order - 1` underflow when `size_order == 0`. Caller `iommu_flush_iotlb_psi()` (`iommu.c:675`) falls back to DSI whenever `order > cap_max_amask_val(iommu->cap)` (`iommu.h:67`, 6-bit MAMV, hardware values typically <= 39 and P2M orders 0/9/18), preventing shift counts `>= 52` on real hardware. Verified that mutating `addr` across iterations of the `ats_devices` loop (`ats.c:138,149,154-155`) is idempotent for subsequent devices in the same call.
- Checked `map_vtd_domain_page()` (`vtd.c:40-43`): `paddr_to_pfn(maddr)` shifts `u64` right by `PAGE_SHIFT` into 64-bit `unsigned long` (`mfn_t`) with no truncation; low flag bits (such as `root_entry.val` bit 0 from `ats.c:96`) are discarded by the shift.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array subscript in the chunk: `root_entry[pdev->bus]` (`ats.c:93,96`) and `ctxt_entry[pdev->devfn]` (`ats.c:97,100`). Both indices are Xen-owned `struct pci_dev` BDF fields (`uint8_t`), not guest-supplied array indices. No `array_index_nospec()` / `evaluate_nospec()` sites apply.
- Leads produced: none.

### c. Guest memory read twice (double fetch) and guest handle copy helpers
- Checked both files for guest-memory accesses and `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`: none exist in `ats.c` or `vtd.c`.
- Checked internal double reads: `root_entry[pdev->bus]` (`ats.c:93,96`) is read twice without `iommu->lock` (root entries are written address-then-present in `bus_to_context_maddr()` and never freed at runtime); `ctxt_entry[pdev->devfn]` (`ats.c:97,100`) is read in two separate 64-bit loads (`.hi` then `.lo`) without `iommu->lock`; `pci_find_ext_capability()` in `ats_device()` (`ats.c:65`) is re-read in `enable_ats_device()` (`xen/drivers/passthrough/ats.c:29`, outside this chunk, already tracked as `X44-0159-05`).
- Leads produced: none directly from guest double-fetch.

### d. Locking (missing lock, lock order, dropped lock, RCU, teardown races, UAF)
- Checked `dev_invalidate_iotlb()` (`ats.c:124`): walks `&iommu->ats_devices` using `list_for_each_entry_safe()` without holding `pcidevs_lock` or using RCU. Callers `iommu_flush_iotlb()` (`iommu.c:752-779`) and `iommu_flush_all()` (`iommu.c:707`) hold neither `pcidevs_lock` nor `iommu->lock`, while `enable_ats_device()` (`list_add`), `disable_ats_device()` (`list_del`, poisoning `next`/`prev` with `LIST_POISON1`/`LIST_POISON2`), and `pci_remove_device()` (`free_pdev`) mutate/free entries under `pcidevs_lock`.
- Checked `find_ats_dev_drhd()` (`ats.c:36`) and `ats_device()` (`ats.c:69-74`): `ats_device()` calls `xmalloc(struct acpi_drhd_unit)`, `*ats_drhd = *drhd`, and `list_add_tail(&ats_drhd->list, &ats_dev_drhd_units)` holding only `pcidevs_lock` with no release barrier or RCU, while `iommu_flush_iotlb()` (`iommu.c:765`) and `iommu_flush_all()` (`iommu.c:706`) call `find_ats_dev_drhd()` with plain `list_for_each_entry()` and no lock.
- Checked `device_in_domain()` (`ats.c:92-104`): runs without `iommu->lock` from `iommu_flush_iotlb()` and `domain_context_mapping_one()` (which unlocks `iommu->lock` at `iommu.c:1640`), and under `iommu->lock` from `domain_context_unmap_one()` (`iommu.c:1892,1922`); does not check `context_present()` before reading `context_domain_id` and `context_translation_type`.
- Checked lock nesting in `dev_invalidate_iotlb()` -> `qinval_device_iotlb_sync()` (`qinval.c:262`): acquires `iommu->register_lock` (irqsave) inside `iommu->lock` when called from `domain_context_unmap_one()`, matching `iommu_flush_context_device()`. The `dev_invalidate_sync()` -> `iommu_dev_iotlb_flush_timeout()` (`pcidevs_lock`) path is unreachable in `r43` because `queue_invalidate_wait()` (`qinval.c:153-214`) never returns `-ETIMEDOUT` after XSA-373.
- Leads produced: `X43-0052-01`, `X43-0052-03`.

### e. Reference counts and mapping balance
- Checked for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant counts: none acquired or released in `ats.c` or `vtd.c`.
- Checked `map_vtd_domain_page()` / `unmap_vtd_domain_page()` pairing in `device_in_domain()` (`ats.c:92,96,106-110`): `root_entry` and `ctxt_entry` are always unmapped on `out:`.
- Checked `ats_device()` (`ats.c:69`): allocates `struct acpi_drhd_unit` with `xmalloc` at most once per DRHD and never frees it (bounded by host DRHD count; removed in `r44` by `050db33837`); shallow-copies `drhd->ioapic_list`, `drhd->hpet_list`, and `drhd->scope`, none of which are accessed through `find_ats_dev_drhd()` return values.
- Leads produced: none.

### f. Error paths and state ordering leaving state half-updated
- Checked `dev_invalidate_iotlb()` (`ats.c:131-133`) and `device_in_domain()` (`ats.c:96-102`) in their callers `domain_context_mapping_one()` (`iommu.c:1588-1645`) and `domain_context_unmap_one()` (`iommu.c:1911-1922`):
  - `domain_context_mapping_one()` overwrites `*context` with the target domain's `new_did` and `CONTEXT_TT_DEV_IOTLB` before calling `iommu_flush_iotlb_dsi(iommu, prev_did, !prev_dom, flush_dev_iotlb)`. `dev_invalidate_iotlb()` then calls `device_in_domain(iommu, pdev, prev_did)`, which reads the overwritten context entry (`new_did != prev_did`), returns `false`, and skips `qinval_device_iotlb_sync()`. When `ATS_ENABLE` remains set (device reassignment with `no-strict-reset`, or quarantine into `dom_io` with RMRR or `scratch-page`), `enable_ats_device()` is a no-op and the PCIe device retains stale Device-TLB (ATC) HPA translations from `prev_dom` while `CONTEXT_TT_DEV_IOTLB` stays active.
  - `domain_context_unmap_one()` zeroes `*context` before calling `iommu_flush_iotlb_dsi(iommu, iommu_domid, 0, flush_dev_iotlb)`, so `device_in_domain()` also returns `false` and skips `qinval_device_iotlb_sync()` there (mitigated on single-function endpoints only by the subsequent `disable_ats_device()` call at `iommu.c:1994`).
- Checked `ats_device()` (`ats.c:67-75`):
  - On `xmalloc` failure (`ats.c:71`), `ats_device()` returns `-ENOMEM`. `domain_context_mapping()` (`iommu.c:1779`) only checks `ats_device(pdev, drhd) > 0`, silently ignoring `-ENOMEM` (`ret` stays `0`) while leaving `CONTEXT_TT_DEV_IOTLB` set and `pdev->ats.cap_pos == 0`; a later `domain_context_unmap()` where `ats_device() > 0` succeeds calls `disable_ats_device(pdev)` and hits `BUG_ON(!pdev->ats.cap_pos)` (`xen/drivers/passthrough/ats.c:74`).
  - `ats_device()` reports static PCIe ATS capability presence (and mutates `ats_dev_drhd_units` even during unmap) rather than enabled/linked state. Because `domain_context_unmap_one()` returns `0` when `!context_present(*context)` (`iommu.c:1904-1909`), `domain_context_unmap()` (`iommu.c:1993-1994`) invokes `disable_ats_device(pdev)` a second time whenever a previously unmapped/basic-quarantined (`QUARANTINE_SKIP`) ATS device is removed via `pci_remove_device()` -> `intel_iommu_remove_device()`, executing `list_del(&pdev->ats.list)` on `LIST_POISON1`/`LIST_POISON2`.
- Checked `dev_invalidate_iotlb()` (`ats.c:165-166`): preserves first non-zero `rc` across loop iterations while still continuing to invalidate remaining ATS devices.
- Leads produced: `X43-0052-02`, `X43-0052-03`, `X43-0052-04`.

### g. Hypercall continuations and preemption
- Checked both files: neither implements hypercall continuations.
- Checked all loops: `find_ats_dev_drhd()` (`ats.c:36`) iterates `ats_dev_drhd_units` (at most one entry per host DRHD unit); `dev_invalidate_iotlb()` (`ats.c:124`) iterates `iommu->ats_devices` (bounded by host ATS-capable PCIe devices on that IOMMU; synchronous wait per device occurs inside `qinval.c:queue_invalidate_wait()`, outside this chunk and already noted in `docs/misc/xen-command-line.pandoc:230-231` and `X44-0167-01`).
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked `ats.c:86-90` (`device_in_domain`): `if ( unlikely(!iommu->root_maddr) ) { ASSERT_UNREACHABLE(); return false; }` — in release builds (`CONFIG_DEBUG` unset in Qubes `xen/.config`), `ASSERT_UNREACHABLE()` compiles out and the function safely returns `false`; `iommu->root_maddr` is initialized before VT-d is enabled.
- Checked all remaining lines of `ats.c` and `vtd.c`: no direct `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`. Indirect `BUG_ON(!pdev->ats.cap_pos)` in `disable_ats_device()` reachable via `ats_device()` error/unmap mismatch is captured in `X43-0052-03` and `X43-0052-04`.
- Leads produced: `X43-0052-03`, `X43-0052-04` (indirect via callers).

### i. Data copied to a guest that was not fully initialized
- Checked both files: neither copies data or structures to guests.
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM vs PVH; other vCPUs
- Checked both files: no 32-bit compat translation layer.
- Checked `map_vtd_domain_page()` / `unmap_vtd_domain_page()` (`vtd.c:40-48`): delegate to `map_domain_page()` / `unmap_domain_page()` (`xen/arch/x86/domain_page.c:62-224`), which use the directmap on release builds (`#ifdef NDEBUG`) for all MFNs below 5 TiB across PV, HVM, and PVH vCPUs, and per-domain PV mapcache above that boundary (with `PFN_DOWN` safely handling sub-page pointers such as `qi_map_entry()`).
- Checked multi-vCPU interactions: concurrent vCPUs driving `iommu_flush_iotlb()` against `ats_device()` / `enable_ats_device()` / `disable_ats_device()` are captured in `X43-0052-01` and `X43-0052-03`.
- Leads produced: `X43-0052-01`, `X43-0052-03`.

### k. XSM checks
- Checked both files: neither contains hypercall entry points or `xsm_*` hooks. Privileged PCI operations calling into `ats.c` / `vtd.c` are gated upstream by `xsm_resource_plug_pci` / `xsm_resource_unplug_pci` (`physdev.c` / `pci.c:850`) and `xsm_assign_device` / `xsm_deassign_device` (`domctl.c`), while driver-domain IOTLB flushes enter through authorized memory/grant/P2M operations on the domain's own mappings.
- Leads produced: none.

### l. Chunk's own XSA history (`xsa-history.tsv`)
- `xen/drivers/passthrough/vtd/x86/ats.c`: no XSAs listed in `xsa-history.tsv`.
- `xen/drivers/passthrough/vtd/x86/vtd.c`: `xsa-history.tsv` lists `XSA-321` (`a64ea16522a7`, "vtd: optimize CPU cache sync", which moved `clflush` handling from `vtd.c` into `iommu.c`, later moved to `xen/arch/x86/flushtlb.c` in `3330013e67`) and `XSA-402` (`8eafa2d871ae` in 4.19 / `c1c9cae3a9` upstream, non-coherent RAM mapping cache flushing). Checked all 48 lines of `r43`'s `vtd.c`: no cache-sync or `clflush` logic remains in this file (only `iommu_inclusive_mapping`, `map_vtd_domain_page`, and `unmap_vtd_domain_page`). None of those XSA bug classes recur in `vtd.c`.
- Leads produced: none.
