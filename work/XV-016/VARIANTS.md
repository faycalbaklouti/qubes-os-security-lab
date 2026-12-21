# XV-016: variant search results (`VARIANTS.md`)

For every non-refuted lead in `VERIFY.md`, we ran `xenidx.py similar` (24 targets) and two pattern-focused `xenidx.py query` runs per distinct defect (44 queries total, 68 runs recorded in `xenidx-runs.txt`), plus targeted source scans across `xen/drivers/passthrough/` and `xen/arch/x86/`. Four distinct new defect locations outside the ten reviewed chunks were verified directly against `r44`, `r43`, and `dev-qubes` `119f9b8f47`:

- `V-016-01` (`needs-lab`): Intel VT-d twin of `X44-0153-01` (`queue_invalidate_wait()` per-CPU `poll_slot` reentrancy).
- `V-016-02` (`needs-lab`): MSI-X teardown twin of `X44-0147-04` (`__pci_disable_msix()` unsynchronized `host_maskall` / `msix_control_reg` updates).
- `V-016-03` (`code-note`): Intel VT-d twin of `X44-0153-03` (`dev_invalidate_iotlb()` unlocked traversal of `iommu->ats_devices` under `ats=1`).
- `V-016-04` (`code-note`): Intel VT-d sibling of `X44-0155-01` (`vtd_suspend()` disables VT-d on non-x2APIC hosts without `iommu=force`).

Other top `xenidx` hits checked and confirmed clean:
- `xen/arch/x86/irq.c:map_domain_emuirq_pirq` / `unmap_domain_pirq_emuirq`: uses `IRQ_UNBOUND` (`-1`), not `0`, as its unmapped sentinel (`irq.h:220`), so `pirq == 0` does not collide.
- `xen/drivers/vpci/msi.c:mask_write`: explicitly masks bit 0 with `(val >> i) & 1` (`vpci/msi.c:189`), avoiding `X44-0147-06`.
- `xen/drivers/passthrough/amd/*.[ch]` calls to `set_field_in_reg_u32()` / `get_field_from_reg_u32()`: full scan confirmed `iommu_cmd.c:213` (`X44-0153-02`) is the only site passing a `_MASK` constant as `shift`.
- `xen/drivers/passthrough/vtd/qinval.c:qinval_next_index()` / `enable_qinval()`: reads hardware `DMAR_IQT_REG` directly rather than caching a software tail, avoiding `X44-0154-03`.
- `xen/drivers/passthrough/vtd/iommu.c:__do_iommu_page_fault()`: logs with guest-ratelimited `XENLOG_G_WARNING` (`vtd/iommu.c:971`) and calls `pci_check_disable_device()` in O(1) (`vtd/iommu.c:1075`), so it lacks the un-ratelimited console + O(65536) scan amplification of `X44-0154-01` (and the `fault_index > cap_num_fault_regs` off-by-one was already covered by `S1B-05`).
- `xen/drivers/passthrough/amd/pci_amd_iommu.c:420`: guards `pci_ats_enabled(pdev)` with `pci_ats_device(pdev)` first, avoiding `X44-0153-04`.

---

## LEAD V-016-01 | xen/drivers/passthrough/vtd/qinval.c:157 | queue_invalidate_wait() shares a single per-CPU poll_slot across nested hard-IRQ IEC flushes
VERDICT V-016-01: needs-lab

- Origin: `X44-0153-01` (`xenidx` query `X44-0153-01 Q1`/`Q2`).
- Reach: directly reachable under Qubes OS defaults on Intel VT-d hosts with passthrough driver domains (`sys-net`, `sys-usb`). Outer path: guest/driver-domain memory, grant, or P2M unmaps invoke `iommu_flush_iotlb()` -> `flush_iotlb_qi()` -> `queue_invalidate_iotlb_sync()` -> `invalidate_sync()` -> `queue_invalidate_wait()` (`vtd/qinval.c:153-214`). Although VT-d holds `spin_lock_irqsave(&iommu->register_lock, flags)` while writing `*this_poll_slot = QINVAL_STAT_INIT` and submitting the wait descriptor (`qinval.c:163-177`), it releases `register_lock` with `spin_unlock_irqrestore()` at line 177 and polls `while ( ACCESS_ONCE(*this_poll_slot) != QINVAL_STAT_DONE )` at lines 190-202 with interrupts enabled. Inner path on the **same pCPU**: a hardware MSI or IO-APIC interrupt with `IRQ_MOVE_PENDING` enters `do_IRQ()` -> `move_native_irq()` -> `move_masked_irq()` -> `set_msi_affinity()` / `set_ioapic_affinity_irq()` -> `msi_msg_write_remap_rte()` / `io_apic_write_remap_rte()` -> `iommu_flush_iec_index()` (`vtd/intremap.c:389, 605`) -> `queue_invalidate_iec_sync()` -> `invalidate_sync()` -> nested `queue_invalidate_wait()` on the exact same pCPU.
- Defect: `queue_invalidate_wait()` uses a single `static DEFINE_PER_CPU(uint32_t, poll_slot)` (`qinval.c:157, 161`) with binary values `QINVAL_STAT_INIT` (`0`) and `QINVAL_STAT_DONE` (`1`). When the nested IRQ call runs on the same pCPU:
  1. On a single VT-d unit, outer's queued wait descriptor #1 precedes inner's IEC + wait descriptor #2 in the QI ring; inner resets `*this_poll_slot = 0`, wait #1 writes `1` first, and inner returns prematurely before its IEC invalidation executes.
  2. On multi-DRHD Intel systems (standard on laptops with separate iGPU and PCIe DMAR units), if inner's IEC wait on DRHD B completes first, it writes `1` to `this_poll_slot` and returns from `do_IRQ()`; outer immediately observes `1` at line 190 and returns before DRHD A's DMA IOTLB invalidation finishes.
  3. In both cases, an unawaited wait descriptor remains in flight in hardware and can later write `1` into a subsequent `queue_invalidate_wait()` on that pCPU.
- Effect: premature return of `iommu_flush_iotlb()` allows a freed host page to be reassigned while a passed-through device still holds a stale VT-d IOTLB entry (cross-domain DMA UAF), or premature return of `iommu_flush_iec_index()` leaves stale interrupt-remapping cache entries active.
- Newer code, `r43`, and duplicates: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No XSA and no prior tracker/XV report (`EXP-U39/covered-clean.md:107` marked `qinval.c` clean without noticing IRQ reentrancy).
- What a lab test should observe: on a nested or bare-metal Intel VT-d host (`perf3bm` / nested KVM VT-d), instrument `queue_invalidate_wait()` with a per-CPU nesting counter during concurrent passthrough-domain P2M unmaps and MSI/PIRQ affinity migrations, and observe nesting depth > 1 from `do_IRQ -> move_native_irq -> iommu_flush_iec_index -> queue_invalidate_wait` and premature loop exit while `DMAR_IQH_REG` has not yet passed the outer or inner wait descriptor.

## LEAD V-016-02 | xen/arch/x86/msi.c:1120 | __pci_disable_msix() updates host_maskall and msix_control_reg without desc->lock, racing msi_set_mask_bit()
VERDICT V-016-02: needs-lab

- Origin: `X44-0147-04` (`xenidx` similar `X44-0147-04` / query `X44-0147-04 Q1`).
- Reach: directly reachable by a >=2-vCPU HVM passthrough guest (`sys-net`, `sys-usb` default) toggling `PCI_MSIX_FLAGS_ENABLE` (causing QEMU to issue `PHYSDEVOP_unmap_pirq` -> `unmap_domain_pirq()` -> `pci_disable_msi()` -> `__pci_disable_msix()`) while another vCPU writes to any MSI-X table entry (`msixtbl_write()` -> `guest_mask_msi_irq()` -> `msi_set_mask_bit()`).
- Defect: `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2458`) calls `pci_disable_msi(msi_desc)` -> `__pci_disable_msix()` *before* taking `desc->lock` (`irq.c:2473`), holding only `d->event_lock` and `d->pci_lock`. Meanwhile `msixtbl_write()` (`xen/arch/x86/hvm/vmsi.c:474`) takes only `desc->lock` (neither `d->event_lock` nor `d->pci_lock`). Inside `__pci_disable_msix()` (`msi.c:1124-1151`), lines 1126-1136 save `maskall = dev->msix->host_maskall`, set `dev->msix->host_maskall = 1` and write `ENABLE | MASKALL` when `!(control & PCI_MSIX_FLAGS_ENABLE)`, and lines 1148-1151 restore `dev->msix->host_maskall = maskall` and write `control`. Concurrently with `msi_set_mask_bit()` (`msi.c:339-377`), this produces the same `host_maskall` leak (permanently setting `host_maskall = 1` and hardware `MASKALL`, breaking reassignment with `-EBUSY`) and the same lost protective `host_maskall` update as `X44-0147-04`.
- Newer code, `r43`, and duplicates: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No prior report.
- What a lab test should observe: on a disposable nested/bare-metal Qubes host with a 2-vCPU HVM passthrough guest, race `PHYSDEVOP_unmap_pirq` (or guest MSI-X disable) against concurrent `msixtbl_write()` on a sibling vector and observe persistent `host_maskall == 1` (`-EBUSY` on reassignment) or cleared hardware `MASKALL` after a `!memory_decoded` condition.

## LEAD V-016-03 | xen/drivers/passthrough/vtd/qinval.c:333 | dev_invalidate_iotlb() traverses iommu->ats_devices without pcidevs_lock() when ats=1
VERDICT V-016-03: code-note

- Origin: `X44-0153-03` (`xenidx` similar `X44-0153-02`/`04` and query `X44-0153-03 Q2`).
- Reach: `dev_invalidate_iotlb()` is called from `flush_iotlb_qi()` (`vtd/qinval.c:483`) only when `iommu->flush_dev_iotlb` is true, which is set only by `ats_device()` (`vtd/iommu.c:1465, 1482`) when non-default `ats=1` (`ats_enabled == true`). Unreachable under Qubes defaults (`ats_enabled == false`).
- Defect: `dev_invalidate_iotlb()` (`vtd/qinval.c:333`) walks `list_for_each_entry_safe(pdev, temp, &iommu->ats_devices, ats.list)` from `iommu_flush_iotlb()`, which explicitly does not hold `pcidevs_lock()` (`vtd/iommu.c:748`). Meanwhile `enable_ats_device()` (`xen/drivers/passthrough/ats.c:58`, `list_add`) and `disable_ats_device()` (`ats.c:78`, `list_del`) mutate `&iommu->ats_devices` under `pcidevs_lock()`, allowing list-poison dereference or UAF on concurrent PCI attach/detach/hot-remove when `ats=1` is enabled.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: gated behind non-default `ats=1` under Qubes defaults.

## LEAD V-016-04 | xen/drivers/passthrough/vtd/iommu.c:2979 | vtd_suspend() disables VT-d translation on S3/S5 when force_iommu is unset
VERDICT V-016-04: code-note

- Origin: `X44-0155-01` (`xenidx` similar `X44-0155-01` / query `X44-0155-01 Q1`).
- Reach: unlike `amd_iommu_suspend()`, `vtd_suspend()` (`vtd/iommu.c:2979`) checks `if ( force_iommu ) continue;`, and on x2APIC Intel systems `xen/arch/x86/apic.c:844-845` sets `force_iommu = 1` automatically. Thus default modern x2APIC Qubes Intel hosts keep VT-d enabled across S3/S5 suspend. However, on Intel hosts without x2APIC (e.g. `ACPI_DMAR_X2APIC_OPT_OUT` or `x2apic=0`), Qubes' `GRUB_CMDLINE_XEN_DEFAULT` omits `iommu=force`, so `force_iommu` remains `0` and `vtd_suspend()` calls `iommu_disable_translation(iommu)` (`vtd/iommu.c:2982`) while passed-through PCIe devices remain powered.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: default modern x2APIC Intel systems already have `force_iommu = 1` via `apic.c:845`, and non-x2APIC hosts can enable `iommu=force` (unlike AMD-Vi `X44-0155-01`, which ignores `force_iommu = 1`).
