# Findings: X44-0167 (`xen/drivers/passthrough/vtd/iommu.h`, `xen/drivers/passthrough/vtd/qinval.c`)

## LEAD X44-0167-01 | xen/drivers/passthrough/vtd/qinval.c:157 | Shared per-CPU `poll_slot` clobbered by hard-IRQ re-entrancy in `queue_invalidate_wait()`, allowing premature IOTLB/IEC flush completion

- **Path from attacker to line**:
  - **Outer path (IRQs enabled on CPU X)**: A driver domain (`sys-net`/`sys-usb`) or passthrough HVM/PVH guest invokes an IOMMU-flushing hypercall such as `GNTTABOP_unmap_grant_ref` or `XENMEM_remove_from_physmap` / `XENMEM_decrease_reservation` -> `iommu_unmap()` -> `iommu_iotlb_flush()` -> `iommu_flush_iotlb()` (`xen/drivers/passthrough/vtd/iommu.c:726`) -> `iommu_flush_iotlb_psi()` (`vtd/iommu.c:662`) or `iommu_flush_iotlb_dsi()` (`vtd/iommu.c:645`) -> `flush_iotlb_qi()` (`vtd/qinval.c:453`) -> `queue_invalidate_iotlb_sync()` (`vtd/qinval.c:119`) -> `invalidate_sync()` (`vtd/qinval.c:216`) -> `queue_invalidate_wait()` (`vtd/qinval.c:153`). None of the callers disable IRQs; `queue_invalidate_wait()` acquires `iommu->register_lock` with `spin_lock_irqsave()` (`qinval.c:163`) and restores IRQs enabled via `spin_unlock_irqrestore()` (`qinval.c:177`) before entering the poll loop (`qinval.c:190-202`).
  - **Inner path (hard IRQ on the same CPU X)**: While CPU X polls at `qinval.c:178-202` with IRQs enabled, an external interrupt arrives -> `do_IRQ()` (`xen/arch/x86/irq.c:1979`) -> `desc->handler->ack(desc)` (`irq.c:2041`):
    1. **PCI MSI/MSI-X affinity move** (triggered by a driver domain calling `EVTCHNOP_bind_vcpu` -> `pirq_set_affinity()` -> `irq_set_affinity()` at `xen/common/event_channel.c:1233`, by HVM/PVH vCPU migration via `hvm_migrate_pirq()` -> `irq_set_affinity()` at `xen/arch/x86/hvm/hvm.c:489`, or by host IRQ migration): `ack_maskable_msi_irq()` (`xen/arch/x86/msi.c:447`) / `ack_nonmaskable_msi_irq()` (`msi.c:441`) -> `move_native_irq()` (`irq.c:813`) -> `move_masked_irq()` (`irq.c:790`) -> `set_msi_affinity()` (`msi.c:253`) -> `write_msi_msg()` (`msi.c:272`) -> `iommu_update_ire_from_msi()` (`msi.c:206`) -> `msi_msg_write_remap_rte()` (`vtd/intremap.c:613`) -> `msi_msg_to_remap_entry()` (`vtd/intremap.c:621`) -> `iommu_flush_iec_index()` (`vtd/intremap.c:605`) -> `queue_invalidate_iec_sync()` (`vtd/qinval.c:426`) -> `invalidate_sync()` (`vtd/qinval.c:408`) -> `queue_invalidate_wait()` (`vtd/qinval.c:220`).
    2. **IO-APIC IRQ move or masking**: `ack_edge_ioapic_irq()` (`xen/arch/x86/io_apic.c:1522`, calling `move_native_irq()` or `mask_IO_APIC_irq()`), `do_IRQ()` IRQ ratelimit (`irq.c:2052`, calling `desc->handler->disable(desc)` = `mask_IO_APIC_irq()`), or `end_level_ioapic_irq()` (`io_apic.c:1702,1707`) -> `modify_IO_APIC_irq()` (`io_apic.c:478`) -> `__ioapic_write_entry(..., false, rte)` (`io_apic.c:492`) -> `iommu_update_ire_from_apic()` (`io_apic.c:309`) -> `io_apic_write_remap_rte()` (`vtd/intremap.c:417`) -> `ioapic_rte_to_remap_entry()` (`vtd/intremap.c:427`) -> `iommu_flush_iec_index()` (`vtd/intremap.c:389`) -> `queue_invalidate_iec_sync()` -> `invalidate_sync()` -> `queue_invalidate_wait()`.
- **What the attacker controls and what goes wrong**:
  The attacker controls the timing and volume of outer IOTLB flushes (via grant/physmap unmaps) and can set `IRQ_MOVE_PENDING` on its passthrough device's PIRQ (via `EVTCHNOP_bind_vcpu` or vCPU migration) and trigger device interrupts on the same physical CPU. `queue_invalidate_wait()` uses a single per-CPU `uint32_t` with a binary `0`/`1` sentinel shared across all IOMMUs and all nesting levels:
  ```c
  // xen/drivers/passthrough/vtd/qinval.c:157-191
  static DEFINE_PER_CPU(uint32_t, poll_slot);
  ...
  uint32_t *this_poll_slot = &this_cpu(poll_slot);

  spin_lock_irqsave(&iommu->register_lock, flags);
  ACCESS_ONCE(*this_poll_slot) = QINVAL_STAT_INIT;
  ...
  qinval_entry->q.inv_wait_dsc.lo.sdata = QINVAL_STAT_DONE;
  qinval_entry->q.inv_wait_dsc.hi.saddr = virt_to_maddr(this_poll_slot);

  qinval_update_qtail(iommu, index);
  spin_unlock_irqrestore(&iommu->register_lock, flags);

  unmap_vtd_domain_page(qinval_entry);

  if ( sw )
  {
      ...
      while ( ACCESS_ONCE(*this_poll_slot) != QINVAL_STAT_DONE )
  ```
  Consequences:
  1. `[shown]` **Cross-IOMMU premature IOTLB/context/dev-IOTLB wait return**: On hosts with two or more VT-d DRHD units (common on Intel laptops/desktops with separate IGD and PCIe/IO-APIC DRHDs), outer Wait #1 runs on IOMMU A and inner hard-IRQ Wait #2 runs on IOMMU B, both targeting `&per_cpu(poll_slot, cpu)` with `sdata = QINVAL_STAT_DONE (1)`. When IOMMU B finishes Wait #2 first and writes `1`, the inner wait returns, and the outer wait resumes at line 190, observes `*this_poll_slot == 1`, and returns `0` immediately before IOMMU A's IOTLB invalidation and DMA read/write drain (`dr`/`dw`) have completed.
  2. `[shown]` **Single-IOMMU premature IEC return and subsequent IOTLB flush premature return**: Even with a single VT-d DRHD, outer Wait #1 is queued ahead of inner Wait #2. Inner clears `*this_poll_slot = 0` (`qinval.c:164`) and submits Wait #2 (`sdata = 1`). When Wait #1 completes and writes `1`, inner exits its poll loop and returns `0` before Wait #2 (the IRTE/IEC invalidation) has completed; outer then resumes, sees `1`, and returns. Wait #2 remains in flight and later writes `1` to `poll_slot`; if CPU X has entered a subsequent `queue_invalidate_wait()` (e.g., an IOTLB unmap flush, Wait #3), that stale write from Wait #2 prematurely satisfies Wait #3's poll loop before Wait #3's IOTLB invalidation and DMA drain complete (the exact XSA-373 hazard noted in commit `7c893abc4ee7`).
  3. `[inferred]` **DMA use-after-free / cross-domain memory access**: When an unmap IOTLB flush returns early before hardware invalidates cached translations and drains in-flight DMA, Xen can release and reallocate the host physical page to another domain or Xen heap while the passthrough device still accesses it via stale IOTLB entries or in-flight DMA. Similarly, early return from an IEC flush leaves a stale IRTE cached while IRQ vector cleanup/reassignment proceeds.
  4. `[shown]` **QI ring-sizing invariant violation (`qinval.c:507-516`)**: `enable_qinval()` sizes the ring for `num_present_cpus() * 2 + 1` slots assuming one pending operation+wait pair per CPU; hard-IRQ nesting permits two pairs (4 slots) per CPU, which can fill the ring on systems whose CPU count is near a power-of-2 ring boundary and spin in `qinval_next_index()` under `register_lock`.
- **Preconditions under Qubes defaults**:
  Intel VT-d enabled, Queued Invalidation enabled, Interrupt Remapping enabled, and a driver domain (`sys-net`/`sys-usb`) with PCI passthrough (all active under Qubes OS defaults on Intel hardware). Exact race success probability depends on hardware QI latency relative to IRQ delivery timing (unmeasured without a lab test; wider on multi-IOMMU hosts or under heavy DMA/QI contention).
- **Decisive observation for a lab test**:
  Instrument `queue_invalidate_wait()` with a per-CPU active nesting counter (or per-call unique `sdata` token vs shared `poll_slot`) on a live Intel Qubes host while a driver domain performs grant/physmap unmaps concurrently with PIRQ affinity changes and device interrupts; observe nesting depth `>= 2` on the same pCPU and an outer or inner `queue_invalidate_wait()` exiting `while (ACCESS_ONCE(*this_poll_slot) != QINVAL_STAT_DONE)` while its own queued Wait descriptor has not yet been retired past `DMAR_IQH_REG` (or while a unique per-call status address still holds `QINVAL_STAT_INIT`).
- **Duplicate search**:
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, `dev-qubes` / 4.23-unstable): `qinval.c:153-214` is unchanged; last touching commits are `870d5cd9a9` (2023, `bool_t` -> `bool`), `a0eb19723d` (2021, `qi_map_entry`), and `7c893abc4e` (2021, XSA-373). Not fixed upstream.
  - `xsa-history.tsv`: `XSA-373` (`7c893abc4ee7`, `cbfa62bb140c`) addressed late writes after software timeout but did not address hard-IRQ re-entrancy into the shared per-CPU `poll_slot`.
  - Tracker (`/srv/qubes-lab/tracker`), `docs/submissions.md`, `JUDGE-QUEUE`: no prior entry covers `poll_slot` hard-IRQ re-entrancy on VT-d or AMD IOMMU (`XF44-0154`/`XF44-0155` only reported AMD S3-resume software tail mismatch).
- **Other tree (`r43`)**:
  Identical code in `/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/vtd/qinval.c:153-214`.
- **Variants**:
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/qinval.c:queue_invalidate_wait -k 10` returned the sibling VT-d QI functions (`invalidate_sync`, `queue_invalidate_iec_sync`, `queue_invalidate_iotlb_sync`, `dev_invalidate_sync`, `queue_invalidate_context_sync`, etc.), all of which route through `queue_invalidate_wait()`.
  - `xenidx.py query --tree r44 "per-CPU poll slot shared across IRQ re-entrancy while waiting for hardware completion" -k 10` returned generic scheduler/vm_event/ioreq wait helpers (`do_poll`, `vm_event_wait_slot`, `wait_for_io`, none using hardware DMA completion into a shared per-CPU slot).
  - Manual cross-driver check of AMD IOMMU found an **identical variant** in `xen/drivers/passthrough/amd/iommu_cmd.c:57-101` (`flush_command_buffer()`): uses `static DEFINE_PER_CPU(uint64_t, poll_slot)` with binary `CMD_COMPLETION_INIT (0)` / `CMD_COMPLETION_DONE (1)` and polls with IRQs enabled (and even clears `*this_poll_slot` outside `iommu->lock` at line 75), while hard-IRQ paths (`do_IRQ` -> `move_native_irq`/`mask_IO_APIC_irq` -> `amd_iommu_msi_msg_update_ire`/`amd_iommu_ioapic_update_ire` -> `amd_iommu_flush_intremap()` at `amd/iommu_cmd.c:381`) re-enter `flush_command_buffer()` on the same pCPU.
- **Optional features / parameters and Qubes defaults**:
  - `iommu_enable`: default `true` (`xen/drivers/passthrough/iommu.c:32`); required by Qubes for PCI passthrough; not guest-changeable.
  - `iommu_qinval`: default `true` (`xen/drivers/passthrough/vtd/iommu.c:61`); enabled whenever hardware supports `ECAP.QI`; not guest-changeable.
  - `iommu_intremap`: default `iommu_intremap_full` (`xen/drivers/passthrough/x86/iommu.c:38`); enabled whenever VT-d hardware supports IR; not guest-changeable.
- **Ratings**:
  - `defect: high` — Clear re-entrancy bug in synchronization primitive violating the exact invariant XSA-373 relied on, allowing IOMMU IOTLB and IEC flushes to return before hardware completion.
  - `trigger under Qubes defaults: high` — All required features (VT-d QI, Interrupt Remapping, PCI passthrough in `sys-net`/`sys-usb`) are enabled by default in Qubes OS, and a driver domain controls both outer IOTLB flush hypercalls and PIRQ affinity/interrupt activity.

---

## LEAD X44-0167-02 | xen/drivers/passthrough/vtd/qinval.c:190 | Dead `-ETIMEDOUT` recovery in `dev_invalidate_sync()` and indefinite CPU hang on ATS Device-TLB invalidation timeout

- **Path from attacker to line**:
  Driver domain (`sys-net`/`sys-usb`) or passthrough guest (when Xen boots with `ats=1` and an ATS-capable PCIe device is assigned) triggers an IOTLB flush via grant/physmap/p2m unmap (or context/domain teardown) -> `iommu_flush_iotlb()` (`vtd/iommu.c:726`) -> `flush_iotlb_qi()` (`vtd/qinval.c:483`, when `iommu->flush_dev_iotlb` is true) -> `dev_invalidate_iotlb()` (`vtd/qinval.c:348,368`) -> `qinval_device_iotlb_sync()` (`vtd/qinval.c:283`) -> `dev_invalidate_sync()` (`vtd/qinval.c:229`) -> `queue_invalidate_wait(iommu, 0, 1, 1, 1)` (`vtd/qinval.c:153`).
- **What the attacker controls and what goes wrong**:
  A compromised passthrough PCIe device (or a driver domain driving an ATS-capable PCIe device into a wedged/non-responsive ATS state, e.g., failing to return ATS Invalidation Completions) controls whether the Device-TLB invalidation completes.
  ```c
  // xen/drivers/passthrough/vtd/qinval.c:182-211
  if ( sw )
  {
      static unsigned int __read_mostly threshold = 1;
      s_time_t start = NOW();
      s_time_t timeout = start + (flush_dev_iotlb
                                  ? iommu_dev_iotlb_timeout
                                  : 100) * MILLISECS(threshold);

      while ( ACCESS_ONCE(*this_poll_slot) != QINVAL_STAT_DONE )
      {
          if ( timeout && NOW() > timeout )
          {
              threshold |= threshold << 1;
              printk(XENLOG_WARNING VTDPREFIX
                     " IOMMU#%u: QI%s wait descriptor taking too long\n",
                     iommu->index, flush_dev_iotlb ? " dev" : "");
              print_qi_regs(iommu);
              timeout = 0;
          }
          cpu_relax();
      }
      ...
      return 0;
  }

  // xen/drivers/passthrough/vtd/qinval.c:229-251
  rc = queue_invalidate_wait(iommu, 0, 1, 1, 1);
  if ( rc == -ETIMEDOUT && !pdev->broken )
  {
      struct domain *d = rcu_lock_domain_by_id(did_to_domain_id(iommu, did));
      if ( d == NULL )
          return rc;
      iommu_dev_iotlb_flush_timeout(d, pdev);
      rcu_unlock_domain(d);
  }
  else if ( rc == -ETIMEDOUT )
      rc = 0;
  return rc;
  ```
  Consequences:
  1. `[shown]` **Dead ATS timeout mitigation**: Commit `7c893abc4e` (XSA-373, June 2021) removed `return -ETIMEDOUT` from `queue_invalidate_wait()`, so when `sw == 1` it can only return `0` and never returns `-ETIMEDOUT`. The entire `-ETIMEDOUT` recovery block in `dev_invalidate_sync()` (`qinval.c:230-249`, including the `pdev->broken` logic added later in commit `7b4b36fcba`, March 2022, and the sole call site of `iommu_dev_iotlb_flush_timeout()` in the Xen tree) is unreachable dead code.
  2. `[shown]` **Indefinite physical CPU hang on ATS stall / `FSTS.ITE`**: When a Device-TLB invalidation stalls past PCIe completion timeout, VT-d hardware sets `DMA_FSTS_ITE` (Invalidation Time-out Error), suppresses the Wait descriptor's status write, and halts QI processing until `ITE` is cleared; `__do_iommu_page_fault()` (`vtd/iommu.c:1084-1089`) only clears `DMA_FSTS_PFO` and never clears `DMA_FSTS_ITE`. Because `*this_poll_slot` never becomes `QINVAL_STAT_DONE` and `queue_invalidate_wait()` never exits on timeout, the pCPU spins forever (holding caller locks such as `p2m_lock` or `pcidevs_lock`), cascading to a host hang as other CPUs block on those locks or fill the halted QI ring and spin forever in `qinval_next_index()` (`qinval.c:58-64`) under `register_lock`.
  3. `[shown]` **Minor log unit error (`qinval.c:208`)**: `(NOW() - start) / 10000000` divides nanoseconds by `10^7` instead of `10^6`, printing 10 ms units labeled `ms`.
- **Preconditions under Qubes defaults**:
  Requires booting Xen with non-default `ats=1` (`ats_enabled` defaults to `false`), VT-d hardware with `ecap_dev_iotlb`, and an ATS-capable passthrough PCIe device assigned to an untrusted driver domain that can be made to drop ATS invalidation completions. (Without `ats=1`, `dev_invalidate_sync()` is never reached.)
- **Decisive observation for a lab test**:
  With `ats=1` and a pass-through ATS device (or emulated VT-d/ATS endpoint) that withholds ATS Invalidation Completion, trigger an IOTLB unmap flush; observe the `"QI dev wait descriptor taking too long"` log once without `iommu_dev_iotlb_flush_timeout()` ever running (`"ATS device ... flush failed"` never printed, domain never crashed), while the pCPU stays pinned inside `queue_invalidate_wait()` indefinitely and `FSTS.ITE` remains set.
- **Duplicate search**:
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`): identical in `qinval.c:182-252` (commits `7c893abc4e` and `7b4b36fcba`; not fixed).
  - `xsa-history.tsv`: `XSA-373` (`7c893abc4e`) introduced the infinite spin in `queue_invalidate_wait()`, leaving `dev_invalidate_sync()`'s `-ETIMEDOUT` branches dead even after commit `7b4b36fcba` extended them in 2022.
  - Tracker (`/srv/qubes-lab/tracker`), `docs/submissions.md`, `JUDGE-QUEUE`: not previously reported.
- **Other tree (`r43`)**:
  Identical code in `/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/vtd/qinval.c:182-252`.
- **Variants**:
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/qinval.c:dev_invalidate_sync -k 10` and `xenidx.py query --tree r44 "IOMMU invalidation wait timeout returns ETIMEDOUT to disable broken ATS device" -k 10` surfaced `pci.c:iommu_dev_iotlb_flush_timeout` (no other callers in tree) and `amd/iommu_init.c:_invalidate_all_devices`.
  - Checked AMD IOMMU `xen/drivers/passthrough/amd/iommu_cmd.c:57-101,309` (`flush_command_buffer()`): similarly spins forever on ATS `amd_iommu_flush_iotlb()` completion wait without calling `iommu_dev_iotlb_flush_timeout()`, and has the same `(NOW() - start) / 10000000` divisor at line 100.
- **Optional features / parameters and Qubes defaults**:
  - `ats` (`ats_enabled`): default `false` (`xen/drivers/passthrough/ats.c:21`); not enabled in `qubes-vmm-xen/xen.spec.in` or `qubes-grub2`; not guest-changeable.
  - `iommu_dev_iotlb_timeout`: default `1000` ms (`xen/drivers/passthrough/iommu.c:29`); not guest-changeable.
- **Ratings**:
  - `defect: high` — Dead security mitigation (`iommu_dev_iotlb_flush_timeout` unreachable) plus indefinite pCPU/host hang on ATS `ITE` timeout.
  - `trigger under Qubes defaults: low` — Requires non-default `ats=1` on the Xen boot command line plus an ATS-capable passthrough device.

---

## LEAD X44-0167-03 | xen/drivers/passthrough/vtd/qinval.c:333 | Lockless traversal of `iommu->ats_devices` in `dev_invalidate_iotlb()` races with `list_add()`/`list_del()` (`LIST_POISON1`)

- **Path from attacker to line**:
  - **Reader (no `pcidevs_lock`, no RCU)**: Driver domain (`sys-net`/`sys-usb`) or passthrough guest (with `ats=1`) performs a grant/physmap/p2m update -> `iommu_iotlb_flush()` -> `iommu_flush_iotlb()` (`vtd/iommu.c:726`, explicitly comments at line 748 `No need pcideves_lock here`) -> `iommu_flush_iotlb_psi()`/`dsi()` -> `flush_iotlb_qi()` (`vtd/qinval.c:483`) -> `dev_invalidate_iotlb()` (`vtd/qinval.c:323`).
  - **Concurrent writer (holds `pcidevs_lock`)**: Another CPU runs domain teardown / device deassignment (`domain_context_unmap()` at `vtd/iommu.c:1971` -> `disable_ats_device(pdev)` at `xen/drivers/passthrough/ats.c:78`), device assignment (`domain_context_mapping()` at `vtd/iommu.c:1759` -> `enable_ats_device()` at `ats.c:58`), or (if `X44-0167-02` is fixed) `iommu_dev_iotlb_flush_timeout()` (`pci.c:1738` -> `disable_ats_device()`).
- **What the attacker controls and what goes wrong**:
  An untrusted driver domain can drive continuous `iommu_flush_iotlb()` calls on CPU 1 while a second domain sharing the same VT-d DRHD crashes/shuts down (releasing its ATS device via `pci_release_devices()` -> `domain_context_unmap()` -> `disable_ats_device()`) or dom0 attaches/detaches an ATS device on CPU 2:
  ```c
  // xen/drivers/passthrough/vtd/qinval.c:333
  list_for_each_entry_safe ( pdev, temp, &iommu->ats_devices, ats.list )

  // xen/drivers/passthrough/ats.c:58,78
  list_add(&pdev->ats.list, ats_list);
  ...
  list_del(&pdev->ats.list);
  ```
  Consequences:
  1. `[shown]` **Hypervisor crash via `LIST_POISON1` dereference**: `list_for_each_entry_safe()` only protects against deletion of the current entry `pdev` by the same CPU; it is not safe against concurrent modification from another CPU. When CPU 2 calls `list_del(&temp->ats.list)` while CPU 1 holds `temp` across `device_in_domain()` / `qinval_device_iotlb_sync()`, `list_del()` writes `LIST_POISON1` into `temp->ats.list.next`. On the next loop iteration CPU 1 advances `pdev = temp` and reads `pdev->ats.list.next`, dereferencing `LIST_POISON1` (unmapped address -> Xen page fault / host crash). Concurrent `list_add()` without synchronization can also expose partially linked pointers.
  2. `[inferred]` **Use-after-free on `struct pci_dev`**: If CPU 2 removes and frees `pdev` (`PHYSDEVOP_pci_device_remove` -> `pci_remove_device()`) concurrently while CPU 1 holds `pdev` or `temp`, CPU 1 dereferences freed `struct pci_dev` memory inside `device_in_domain()` / `qinval_device_iotlb_sync()`.
- **Preconditions under Qubes defaults**:
  Requires non-default `ats=1` (`ats_enabled = false` by default), an Intel VT-d IOMMU with `ecap_dev_iotlb`, at least one ATS-capable PCIe device undergoing enable/disable on that IOMMU concurrently with IOTLB flushes from a domain on the same IOMMU.
- **Decisive observation for a lab test**:
  With `ats=1` and two ATS-capable devices on one VT-d IOMMU (or concurrent hot-unplug/reassignment of an ATS device), run continuous IOTLB flushes on CPU 1 while repeatedly executing `disable_ats_device()`/`enable_ats_device()` on CPU 2; observe a Xen page fault dereferencing `LIST_POISON1` (`0x00100100`) inside `dev_invalidate_iotlb()`.
- **Duplicate search**:
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`): unchanged at `qinval.c:333` (moved from `vtd/x86/ats.c` in commit `15b90f90b4`, no locking added).
  - `xsa-history.tsv`: no XSA covers lockless `iommu->ats_devices` traversal.
  - Tracker (`/srv/qubes-lab/tracker`), `docs/submissions.md`, `JUDGE-QUEUE`: not previously reported.
- **Other tree (`r43`)**:
  Same code exists in `/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/vtd/x86/ats.c:124` (`dev_invalidate_iotlb()`).
- **Variants**:
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/qinval.c:dev_invalidate_iotlb -k 10` and `xenidx.py query --tree r44 "iterate ats_devices list without pcidevs_lock during IOMMU flush" -k 10` returned `amd/iommu_cmd.c:amd_iommu_flush_all_iotlbs` (`312-327`), `amd/iommu_cmd.c:amd_iommu_flush_iotlb` (`279-310`), `vtd/iommu.c:iommu_flush_iotlb` (`726-780`), and `ats.c:enable_ats_device`/`disable_ats_device`.
  - Checked `amd/iommu_cmd.c:317` (`amd_iommu_flush_all_iotlbs()`): iterates `for_each_pdev(d, pdev)` (plain `list_for_each_entry` on `d->pdev_list`) without `pcidevs_lock` when `ats_enabled` is true during `_amd_iommu_flush_pages()` — analogous lockless list-traversal variant on AMD IOMMU.
- **Optional features / parameters and Qubes defaults**:
  - `ats` (`ats_enabled`): default `false` (`xen/drivers/passthrough/ats.c:21`); not enabled in `qubes-vmm-xen/xen.spec.in` or `qubes-grub2`; not guest-changeable.
- **Ratings**:
  - `defect: high` — Unsynchronized `list_for_each_entry_safe()` racing with `list_del()` (`LIST_POISON1`) causes deterministic Xen crash / UAF when hit.
  - `trigger under Qubes defaults: low` — Requires non-default `ats=1` on the Xen boot command line plus concurrent ATS device attach/detach/teardown on the same IOMMU.
