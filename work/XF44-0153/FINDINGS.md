# Findings for Chunk X44-0153

Reviewed files:
- `xen/drivers/passthrough/amd/iommu_cmd.c:1-391`
- `xen/drivers/passthrough/amd/iommu_detect.c:1-246`

## LEAD X44-0153-01 | xen/drivers/passthrough/amd/iommu_cmd.c:60 | Per-CPU poll_slot reentrancy in flush_command_buffer() allows premature IOMMU flush completion

- **Path from attacker to the line**:
  - **Outer path (IRQs enabled, guest-triggered IOMMU page/IOTLB flush)**:
    - Guest hypercall `do_memory_op` (`XENMEM_add_to_physmap` / `XENMEM_add_to_physmap_batch` / `XENMEM_remove_from_physmap` / `XENMEM_decrease_reservation`) -> `xenmem_add_to_physmap` (`xen/common/memory.c:959, 1063`) -> `iommu_iotlb_flush` (`xen/drivers/passthrough/iommu.c:478, 491`) -> `amd_iommu_flush_iotlb_pages` (`xen/drivers/passthrough/amd/iommu_map.c:606, 625/638/640/642/644`) -> `amd_iommu_flush_pages` / `amd_iommu_flush_all_pages` (`xen/drivers/passthrough/amd/iommu_cmd.c:356, 361`) -> `_amd_iommu_flush_pages` (`xen/drivers/passthrough/amd/iommu_cmd.c:330, 340`) -> `flush_command_buffer` (`xen/drivers/passthrough/amd/iommu_cmd.c:57`).
    - Interrupts are enabled on entry to `flush_command_buffer()`, during line 75 (`*this_poll_slot = CMD_COMPLETION_INIT`), and throughout lines 78-93 (after `send_iommu_command()` releases `iommu->lock` via `spin_unlock_irqrestore()` at line 54).
  - **Inner path (hardware interrupt context on the same pCPU)**:
    - A passthrough driver domain triggers IRQ affinity migration (`IRQ_MOVE_PENDING` set via `irq_set_affinity` at `xen/arch/x86/irq.c:959, 969`), either by vCPU pCPU migration (`xen/arch/x86/hvm/svm/svm.c:954` -> `hvm_migrate_pirqs` at `xen/arch/x86/hvm/hvm.c:502` -> `hvm_migrate_pirq` at `hvm.c:489`, where `pirq_dpci->gmsi.posted == false` on AMD per `xen/drivers/passthrough/x86/hvm.c:370`) or via `EVTCHNOP_bind_vcpu` (`xen/common/event_channel.c:1233` -> `pirq_set_affinity` at `irq.c:972, 979`); host `irqbalance` or IO-APIC IRQ migration also sets `IRQ_MOVE_PENDING`.
    - When the next MSI/MSI-X (or IO-APIC) interrupt arrives on the pCPU currently inside the outer `flush_command_buffer()`: `do_IRQ` (`xen/arch/x86/irq.c:1979, 2041`) -> `desc->handler->ack(desc)` (`ack_maskable_msi_irq` / `ack_nonmaskable_msi_irq` at `xen/arch/x86/msi.c:441-451`, or `ack_apic_edge`/`ack_apic_level` at `xen/arch/x86/io_apic.c:1525, 1702`) -> `move_native_irq` (`irq.c:813, 822`) -> `move_masked_irq` (`irq.c:786, 808`) -> `set_msi_affinity` (`msi.c:253, 272`) -> `write_msi_msg` (`msi.c:206`) -> `iommu_update_ire_from_msi` (`xen/include/xen/iommu.h:514, 518`) -> `amd_iommu_msi_msg_update_ire` (`xen/drivers/passthrough/amd/iommu_intr.c:514, 546`) -> `update_intremap_entry_from_msi_msg` (`iommu_intr.c:410, 474`, where `fresh` is `false` for any existing IRQ) -> `amd_iommu_flush_intremap` (`xen/drivers/passthrough/amd/iommu_cmd.c:381, 384`) -> `flush_command_buffer` (`xen/drivers/passthrough/amd/iommu_cmd.c:57`).

- **What the attacker controls and what goes wrong**:
  - A driver domain with PCI passthrough (e.g., `sys-net`, `sys-usb`) controls the rate and timing of its own IOMMU page-unmap hypercalls (outer path) and its passthrough PCI device's MSI/MSI-X interrupts and vCPU/event-channel activity (inner path).
  - `flush_command_buffer()` uses a single per-CPU `uint64_t` slot (`poll_slot`) with binary sentinel values (`CMD_COMPLETION_INIT = 0`, `CMD_COMPLETION_DONE = 1`) while interrupts remain enabled:
    ```c
    /* xen/drivers/passthrough/amd/iommu_cmd.c:57-93 */
    static void flush_command_buffer(struct amd_iommu *iommu,
                                     unsigned int timeout_base)
    {
        static DEFINE_PER_CPU(uint64_t, poll_slot);
        uint64_t *this_poll_slot = &this_cpu(poll_slot);
        paddr_t addr = virt_to_maddr(this_poll_slot);
        uint32_t cmd[4] = {
            addr | MASK_INSR(IOMMU_CONTROL_ENABLED,
                             IOMMU_COMP_WAIT_S_FLAG_MASK),
            (addr >> 32) | MASK_INSR(IOMMU_CMD_COMPLETION_WAIT,
                                     IOMMU_CMD_OPCODE_MASK),
            CMD_COMPLETION_DONE,
            0
        };
        ...
        ACCESS_ONCE(*this_poll_slot) = CMD_COMPLETION_INIT;

        send_iommu_command(iommu, cmd);

        start = NOW();
        timeout = start + (timeout_base ?: 100) * MILLISECS(threshold);
        while ( ACCESS_ONCE(*this_poll_slot) != CMD_COMPLETION_DONE )
        {
            ...
            cpu_relax();
        }
    ```
  - Consequences:
    1. **Premature outer flush return when IRQ hits between line 75 and line 77 (`shown`)**: Outer writes `*this_poll_slot = 0` at line 75. `do_IRQ` preempts before `send_iommu_command()` at line 77; inner `flush_command_buffer()` writes `0`, submits its `COMPLETION_WAIT`, waits until hardware writes `1` to `*this_poll_slot`, and returns. Outer resumes at line 77 with `*this_poll_slot` already equal to `1`, submits its `COMPLETION_WAIT`, checks `while (ACCESS_ONCE(*this_poll_slot) != 1)` at line 81, and exits immediately without waiting for its `INVALIDATE_IOMMU_PAGES` (or `INVALIDATE_IOTLB_PAGES`) to complete. This occurs even on single-IOMMU hosts.
    2. **Premature inner flush return when IRQ hits during outer's spin loop at lines 78-93 on the same IOMMU (`shown`)**: Outer's `COMPLETION_WAIT_1` is already queued ahead of inner's `INVALIDATE_INT_TABLE` + `COMPLETION_WAIT_2` in the FIFO command ring. Inner resets `*this_poll_slot = 0` and polls for `1`. Hardware executes `COMPLETION_WAIT_1` first and writes `1`, causing inner `amd_iommu_flush_intremap()` to return before its `INVALIDATE_INT_TABLE` has executed.
    3. **Premature outer flush return when IRQ hits during outer's spin loop on a different IOMMU (`shown`)**: On multi-IOMMU AMD systems, inner's `COMPLETION_WAIT_2` on `iommu_B` writes `1` to `*this_poll_slot` and returns from `do_IRQ`; outer immediately observes `1` at line 81 and returns before `iommu_A`'s `INVALIDATE_IOMMU_PAGES` / `INVALIDATE_IOTLB_PAGES` completes.
    4. **Poisoning of subsequent `flush_command_buffer()` calls on the same pCPU (`shown`)**: In all three windows above, one `COMPLETION_WAIT` remains in flight in hardware after the function has already returned; its delayed store of `1` to `*this_poll_slot` can falsely satisfy the next `flush_command_buffer()` on that pCPU (for example, the next IOMMU iteration in `_amd_iommu_flush_pages` at line 337 or the next page unmap).
    5. **Stale DMA/IRTE access to freed or reallocated host pages (`inferred`)**: Callers such as `xenmem_add_to_physmap()` (`xen/common/memory.c:1063-1075`) drop page references (`put_page()`) immediately after `iommu_iotlb_flush()` returns. If the IOMMU TLB invalidation has not finished in hardware, a passthrough PCI device controlled by the driver domain can retain a cached DMA translation to a page freed back to Xen or reallocated to another domain; similarly, premature return of `amd_iommu_flush_intremap()` leaves a stale cached IRTE for the migrating interrupt.

- **Preconditions under Qubes defaults**:
  - AMD x86 host with AMD IOMMU enabled and interrupt remapping enabled (`iommu_intremap = iommu_intremap_full`, Xen default at `xen/drivers/passthrough/x86/iommu.c:38`).
  - An HVM driver domain with PCI passthrough (default `sys-net` / `sys-usb` in Qubes OS) and an MSI/MSI-X or IO-APIC IRQ that migrates across pCPUs (`IRQ_MOVE_PENDING`).
  - Default dummy XSM policy (XSM off) permits `XENMEM_*` memory operations and `EVTCHNOP_bind_vcpu` / normal guest operation.
  - What could not be established from source alone: the exact hardware latency window of `INVALIDATE_IOMMU_PAGES` / `COMPLETION_WAIT` on target AMD hardware (e.g., Zen 5 `amd1bm`) and how large the achievable stale-DMA race window is after `put_page()`.

- **Decisive observation for a lab test**:
  - Instrument `flush_command_buffer()` on an AMD Qubes host (e.g., adding a per-CPU nesting depth counter incremented on entry and decremented on exit, plus logging when depth > 1 or when `*this_poll_slot == CMD_COMPLETION_DONE` is observed immediately after `send_iommu_command()`). Run concurrent guest memory unmaps/remaps in a passthrough HVM domain (`sys-net`/`sys-usb`) alongside MSI/MSI-X IRQ traffic and vCPU/IRQ affinity migration; observe nesting depth > 1 from `do_IRQ -> move_native_irq -> amd_iommu_flush_intremap -> flush_command_buffer` and immediate exit of the wait loop with the outer or inner `COMPLETION_WAIT` still ahead of the hardware `IOMMU_CMD_BUFFER_HEAD_OFFSET`.

- **Duplicate search**:
  - `git blame` / `git log -L 57,101:xen/drivers/passthrough/amd/iommu_cmd.c` in newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`): lines 60-93 remain identical and unfixed. Introduced by `b175fc0c12` (2021-06-29, "AMD/IOMMU: redo awaiting of command completion") and `f95b7b37cf` (2021-06-29, "AMD/IOMMU: re-work locking around sending of commands"); only cosmetic changes followed (`cfb777791d` zeroing `cmd[3]`, `a6b1b892e4` `iommu->sbdf`).
  - `xsa-history.tsv`: `iommu_cmd.c` lists XSA-373 (`df242851ddc9`, `c4e4434357`, `e4fee66043`) and XSA-442 (`5fc98b97084a`). Notably, XSA-373 explicitly eliminated premature timeout returns because a late completion could satisfy a later command; `b175fc0c12` + `f95b7b37cf` re-introduced that mechanism via IRQ reentrancy.
  - Tracker grep (`/srv/qubes-lab/tracker`): no advisory, proof, or issue mentions `flush_command_buffer` or `poll_slot` reentrancy (only chunk/function-diff tables and `EXP-U39/covered-clean.md:107` marking VT-d `qinval.c` clean).

- **Comparison with r43**:
  - `r43` (`xen/drivers/passthrough/amd/iommu_cmd.c:57-101`) has the exact same `poll_slot` code and bug; the only diff vs `r44` is `&PCI_SBDF(iommu->seg, iommu->bdf)` vs `&iommu->sbdf` in `printk` calls (lines 88, 98).

- **Variants**:
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_cmd.c:flush_command_buffer -k 10`: checked `send_iommu_command` (uses `spin_lock_irqsave(&iommu->lock)`), `vtd/iommu.c:iommu_flush_write_buffer` (MMIO status poll), `amd_iommu_flush_*` wrappers, `iommu_init.c:set_iommu_command_buffer_control` / `allocate_cmd_buffer`.
  - `xenidx.py query --tree r44 "per-CPU poll_slot completion wait loop spinning with interrupts enabled" -k 10`: returned scheduling/vm_event pollers (unrelated), so also checked the Intel VT-d analogue directly (`xen/drivers/passthrough/vtd/qinval.c:153-214`, `queue_invalidate_wait`).
  - **Variant found (outside this chunk)**: `xen/drivers/passthrough/vtd/qinval.c:153-214` (`queue_invalidate_wait`) uses the same `static DEFINE_PER_CPU(uint32_t, poll_slot)` with binary `QINVAL_STAT_INIT` (0) / `QINVAL_STAT_DONE` (1). Although VT-d holds `spin_lock_irqsave(&iommu->register_lock)` across setting `QINVAL_STAT_INIT` and submitting the wait descriptor (`qinval.c:163-177`), it releases `register_lock` with `spin_unlock_irqrestore()` at line 177 before polling `*this_poll_slot` with IRQs enabled at lines 190-202, and is re-entered from `do_IRQ -> move_native_irq -> set_msi_affinity / set_ioapic_affinity_irq -> msi_msg_write_remap_rte / io_apic_write_remap_rte -> iommu_flush_iec_index` (`vtd/intremap.c:389, 605`) -> `queue_invalidate_iec_sync` -> `invalidate_sync` -> `queue_invalidate_wait`, exhibiting the same in-flight premature-return and stray-write-poisoning race (Windows 2 and 3).

- **Optional features / Qubes defaults**:
  - AMD IOMMU + interrupt remapping (`iommu_intremap`): defaults to `iommu_intremap_full` in Xen (`xen/drivers/passthrough/x86/iommu.c:38`); Qubes OS does not disable it in `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779, 783`). Guest cannot change it.
  - HVM driver domains with PCI passthrough and multiple vCPUs (`sys-net`, `sys-usb`): Qubes defaults to `virt_mode: hvm` (`qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-net.sls:38`, `sys-usb.sls:60`) and `vcpus: 2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`). Guest cannot change domain config, but can drive vCPU activity, memory ops, and device interrupts.
  - Posted interrupts (`iommu_intpost`): off on AMD (`pirq_dpci->gmsi.posted = false` in `xen/drivers/passthrough/x86/hvm.c:370`), so `hvm_migrate_pirq()` (`hvm.c:478-490`) is active by default. Guest cannot change it.

- **Ratings**:
  - `defect: high` — Clear IRQ-reentrancy bug on unsynchronized per-CPU completion state that directly breaks IOMMU TLB and IRTE flush ordering guarantees (the exact failure class of XSA-373).
  - `trigger under Qubes defaults: medium` — All preconditions hold under stock Qubes OS defaults on AMD hosts with PCI passthrough (`sys-net`/`sys-usb`), and a driver domain can trigger both sides of the race repeatedly, though landing the IRQ inside the flush window requires race timing alignment.

---

## LEAD X44-0153-02 | xen/drivers/passthrough/amd/iommu_cmd.c:213 | invalidate_iotlb_pages() passes S-flag mask as shift, clearing S bit on all ATS IOTLB flushes

- **Path from attacker to the line**:
  - Guest memory/P2M/grant unmap (`XENMEM_decrease_reservation` / `XENMEM_remove_from_physmap` / `XENMEM_add_to_physmap` / `GNTTABOP_unmap_grant_ref`) -> `iommu_iotlb_flush` / `iommu_iotlb_flush_all` (`xen/drivers/passthrough/iommu.c:478, 507`) -> `amd_iommu_flush_iotlb_pages` (`xen/drivers/passthrough/amd/iommu_map.c:606, 625/640/642/644`) -> `amd_iommu_flush_pages` / `amd_iommu_flush_all_pages` (`xen/drivers/passthrough/amd/iommu_cmd.c:356, 361`) -> `_amd_iommu_flush_pages` (`iommu_cmd.c:330, 343-352`, gated on `ats_enabled`) -> `amd_iommu_flush_all_iotlbs` (`iommu_cmd.c:312, 322`) -> `amd_iommu_flush_iotlb` (`iommu_cmd.c:279, 308`) -> `invalidate_iotlb_pages` (`iommu_cmd.c:160, 213-215`).
  - Also reached on device setup/reassignment when ATS is enabled: `amd_iommu_setup_domain_device` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:282`) -> `amd_iommu_flush_iotlb` (`iommu_cmd.c:308`) -> `invalidate_iotlb_pages` (`iommu_cmd.c:213-215`).

- **What the attacker controls and what goes wrong**:
  - A driver domain with an ATS-enabled passthrough PCI device (when Xen boots with `ats=1`) unmaps >= 2 pages (triggering `order = 9`, `order = 18`, or `INV_IOMMU_ALL_PAGES_ADDRESS` in `amd_iommu_flush_iotlb_pages` at `iommu_map.c:625, 639-644`).
  - In `invalidate_iotlb_pages()`:
    ```c
    /* xen/drivers/passthrough/amd/iommu_cmd.c:170-180, 213-220 */
    if ( order || (io_addr == INV_IOMMU_ALL_PAGES_ADDRESS ) )
        sflag = 1;

    if ( order )
    {
        u64 mask = 1ULL << (order - 1 + PAGE_SHIFT);
        io_addr &= ~mask;
        io_addr |= mask - 1;
    }
    ...
    set_field_in_reg_u32(sflag, 0,
                         IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK,
                         IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK, &entry);
    ```
  - In `iommu-defs.h:224-225`, `IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK` is `0x00000001U` and `IOMMU_INV_IOTLB_PAGES_S_FLAG_SHIFT` is `0`. `set_field_in_reg_u32()` (`iommu.h:309`) computes `(field << shift) & mask = (sflag << 1) & 1`, which is always `0`.
  - Consequences:
    1. **Multi-page and full-domain ATS IOTLB flushes never set `S = 1` (`shown`)**: Because `io_addr` was already rewritten to encode the range size (`base + 0xFF000` for `order=9`, `base + 0x1FFFF000` for `order=18`, or `0x7FFFFFFFFFFFF000` for `INV_IOMMU_ALL_PAGES_ADDRESS`), clearing `S` causes the IOMMU and PCIe ATS endpoint to invalidate only that single 4 KiB address. For `INV_IOMMU_ALL_PAGES_ADDRESS`, zero real guest pages are invalidated; for `order=9` / `order=18`, 511 of 512 / 262,143 of 262,144 pages (including a 2-page unmap at the start of the range) remain cached.
    2. **Retained ATS DMA access to freed/reallocated pages (`inferred`)**: Once Xen frees the unmapped pages back to the heap or allocates them to dom0 or another qube, an ATS-enabled passthrough device retains valid cached translations in its device IOTLB for those host physical frames.

- **Preconditions under Qubes defaults**:
  - Requires Xen boot parameter `ats=1` (`ats_enabled` is `false` by default in `xen/drivers/passthrough/ats.c:21`) plus an AMD IOMMU with `IotlbSup` and an ATS-capable passthrough PCI device.
  - Not reachable under Qubes OS defaults because Qubes does not pass `ats=1`.

- **Decisive observation for a lab test**:
  - On an AMD host booted with `ats=1` and an ATS-capable passthrough device, inspect the raw `cmd[2]` dword written to the AMD IOMMU command buffer during an `order=9`, `order=18`, or `amd_iommu_flush_all_pages()` flush: bit 0 (`S`) of `cmd[2]` is `0` while `cmd[2..3]` carry `0x7FFFFFFFFFFFF000` (all-pages) or `(base & ~mask) | (mask - 1)` (superpage), leaving prior ATS translations valid in the endpoint IOTLB.

- **Duplicate search**:
  - `git log -L 210,220:xen/drivers/passthrough/amd/iommu_cmd.c` in newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`): **fixed upstream** by commit `847d34f232` (2026-10-27, Stefano Stabellini, "amd-vi: set the size flag in the IOTLB page invalidation command"), replacing the fourth argument with `IOMMU_INV_IOTLB_PAGES_S_FLAG_SHIFT`. **Unfixed in both `r44` (Xen 4.22.0) and `r43` (Xen 4.19.6)**.
  - `xsa-history.tsv`: no XSA for this bug (Xen does not security-support ATS).
  - Tracker grep (`/srv/qubes-lab/tracker`): already noted as known upstream drift in `verification/verified-patches/saturation/coverage-ledgers/s1b-xen-deep-subsystems-coverage.md:44` and `work/EXP-U39/covered-clean.md:119`.

- **Comparison with r43**:
  - `r43` (`xen/drivers/passthrough/amd/iommu_cmd.c:213-215`) has the exact same unfixed bug.

- **Variants**:
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_cmd.c:invalidate_iotlb_pages -k 10`: checked `invalidate_iommu_pages` (`iommu_cmd.c:140-142`, correctly passes `IOMMU_INV_IOMMU_PAGES_S_FLAG_SHIFT`), `vtd/qinval.c:dev_invalidate_iotlb` (`346, 356`) and `qinval_device_iotlb_sync` (`254-284`, sets `sbit` directly without `set_field_in_reg_u32`).
  - `xenidx.py query --tree r44 "set_field_in_reg_u32 bitfield flag mask shift IOMMU command" -k 10` plus full `grep` of all 27 `set_field_in_reg_u32()` call sites across `r44` (`iommu_cmd.c`, `iommu.h`, `iommu_init.c`): every other call site passes `*_SHIFT` correctly; line 215 is the sole instance of `*_MASK` passed as `shift`.

- **Optional features / Qubes defaults**:
  - Xen `ats` boot parameter (`ats_enabled`): defaults to `false` (`xen/drivers/passthrough/ats.c:21-22`). Qubes OS `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779, 783`) does not enable `ats`. Guests cannot change it.

- **Ratings**:
  - `defect: high` — Unconditional logic error (confirmed and fixed upstream in `847d34f232`) that breaks every multi-page and full-domain ATS device IOTLB invalidation on AMD-Vi.
  - `trigger under Qubes defaults: low` — Requires non-default Xen boot option `ats=1`, which Qubes OS does not enable and guests cannot toggle.

---

## LEAD X44-0153-03 | xen/drivers/passthrough/amd/iommu_cmd.c:317 | amd_iommu_flush_all_iotlbs() traverses d->pdev_list without holding d->pci_lock or pcidevs_lock()

- **Path from attacker to the line**:
  - Guest memory/P2M/grant unmap (`XENMEM_decrease_reservation` / `XENMEM_remove_from_physmap` / `XENMEM_add_to_physmap` / `GNTTABOP_unmap_grant_ref`) -> `iommu_iotlb_flush` / `iommu_iotlb_flush_all` (`xen/drivers/passthrough/iommu.c:478, 507`) -> `amd_iommu_flush_iotlb_pages` (`xen/drivers/passthrough/amd/iommu_map.c:606`) -> `amd_iommu_flush_pages` / `amd_iommu_flush_all_pages` (`xen/drivers/passthrough/amd/iommu_cmd.c:356, 361`) -> `_amd_iommu_flush_pages` (`iommu_cmd.c:330, 343-352`, gated on `ats_enabled`) -> `amd_iommu_flush_all_iotlbs` (`iommu_cmd.c:312, 317`).
  - None of these callers hold `d->pci_lock` or `pcidevs_lock()`.

- **What the attacker controls and what goes wrong**:
  - A driver domain (or dom0 when flushing `dom_xen` at line 352) triggers continuous IOMMU page flushes while a PCI device is concurrently detached, reassigned, or removed from `d` (`reassign_device` in `xen/drivers/passthrough/amd/pci_amd_iommu.c:488-496`, `pci_release_devices` in `xen/drivers/passthrough/pci.c:975-1015`, or `pci_remove_device` -> `free_pdev`).
  - In `amd_iommu_flush_all_iotlbs()`:
    ```c
    /* xen/drivers/passthrough/amd/iommu_cmd.c:312-327 */
    static void amd_iommu_flush_all_iotlbs(const struct domain *d, daddr_t daddr,
                                           unsigned int order)
    {
        struct pci_dev *pdev;

        for_each_pdev( d, pdev )
        {
            u8 devfn = pdev->devfn;

            do {
                amd_iommu_flush_iotlb(devfn, pdev, daddr, order);
                devfn += pdev->phantom_stride;
            } while ( devfn != pdev->devfn &&
                      PCI_SLOT(devfn) == PCI_SLOT(pdev->devfn) );
        }
    }
    ```
  - `for_each_pdev(d, pdev)` expands to `list_for_each_entry(pdev, &(d)->pdev_list, domain_list)` (`xen/include/xen/pci.h:183-184`). All writers to `d->pdev_list` protect it with `write_lock(&d->pci_lock)` (and `pcidevs_lock()`). `amd_iommu_flush_all_iotlbs()` takes neither lock and even spins inside `flush_command_buffer()` for each device while walking the list.
  - Consequences:
    1. **Linked-list corruption / `LIST_POISON1` dereference crash (`shown`)**: Concurrent `list_del(&pdev->domain_list)` in `reassign_device()` (`pci_amd_iommu.c:489`) writes `LIST_POISON1` into `pdev->domain_list.next` while `for_each_pdev()` advances to the next node, causing a non-canonical pointer fault and Xen host crash; or if `pdev` is moved onto another domain's `pdev_list` (`list_add` at line 495), `for_each_pdev()` walks off into the target domain's list and never reaches `&d->pdev_list` (infinite loop or invalid dereference).
    2. **Use-after-free of `struct pci_dev` (`shown`)**: Concurrent PCI hot-removal (`free_pdev()` in `xen/drivers/passthrough/pci.c:436`) frees `pdev` while `amd_iommu_flush_iotlb()` reads `pdev->sbdf`, `pdev->bus`, `pdev->ats.queue_depth`, and `pdev->phantom_stride`.

- **Preconditions under Qubes defaults**:
  - Requires Xen boot parameter `ats=1` (`ats_enabled == true`, off by default in Qubes OS) and concurrent PCI device reassignment/deassignment/removal (a dom0/toolstack operation, or PCI hot-unplug) overlapping with an IOMMU flush on the domain.

- **Decisive observation for a lab test**:
  - On an AMD host booted with `ats=1`, run continuous IOMMU unmap/remap flushes in a domain while attaching/detaching a PCI device (or instrument `ASSERT(rw_is_locked(&d->pci_lock) || pcidevs_locked())` at `iommu_cmd.c:317`): the assertion fires immediately on the first flush, and concurrent detach triggers `LIST_POISON1` fault or infinite list walk.

- **Duplicate search**:
  - `git blame` / `git log -L 279,327:xen/drivers/passthrough/amd/iommu_cmd.c` in newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`): `for_each_pdev(d, pdev)` at line 317 remains unlocked (unchanged since 2011 commit `489fddfc08`, aside from `const struct domain *d` added in `036432e8b2`).
  - `xsa-history.tsv`: no XSA covers this race.
  - Tracker grep (`/srv/qubes-lab/tracker`): no mention of `amd_iommu_flush_all_iotlbs` or unlocked `for_each_pdev` in `iommu_cmd.c`.

- **Comparison with r43**:
  - `r43` (`xen/drivers/passthrough/amd/iommu_cmd.c:312-327`) has the exact same unlocked `for_each_pdev(d, pdev)` code.

- **Variants**:
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_cmd.c:amd_iommu_flush_all_iotlbs -k 10` and `xenidx.py query --tree r44 "iterate domain PCI devices for_each_pdev to flush IOTLB without pci_lock" -k 10`: checked `vtd/qinval.c:dev_invalidate_iotlb` (`323-381`), `pci.c:pci_release_devices` (`961-1018`, holds `pcidevs_lock` + `write_lock(&d->pci_lock)`), `pci.c:iommu_dev_iotlb_flush_timeout` (`1734-1756`).
  - **Variant found (outside this chunk)**: `xen/drivers/passthrough/vtd/qinval.c:333` (`dev_invalidate_iotlb`) walks `&iommu->ats_devices` using `list_for_each_entry_safe()` without holding `pcidevs_lock()` while `enable_ats_device()` / `disable_ats_device()` (`ats.c:58, 78`) mutate `&iommu->ats_devices` under `pcidevs_lock()`; `list_for_each_entry_safe` does not protect against concurrent deletion/free on another CPU.

- **Optional features / Qubes defaults**:
  - Xen `ats` boot parameter (`ats_enabled`): defaults to `false` (`xen/drivers/passthrough/ats.c:21-22`); not enabled in Qubes OS (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779, 783`). Guests cannot change it.

- **Ratings**:
  - `defect: high` — Unsynchronized linked-list traversal against concurrent deletion and `xfree()` (classic UAF / list-poison crash), present in `r43`, `r44`, and `4.23-unstable`.
  - `trigger under Qubes defaults: low` — Requires non-default Xen boot option `ats=1` plus concurrent dom0/toolstack PCI detach/reassign or PCI hot-removal.

---

## LEAD X44-0153-04 | xen/drivers/passthrough/amd/iommu_cmd.c:288 | amd_iommu_flush_iotlb() calls pci_ats_enabled() (BUG_ON(!pos)) on all domain PCI devices when ats=1

- **Path from attacker to the line**:
  - Guest memory/P2M/grant unmap (`XENMEM_decrease_reservation` / `XENMEM_remove_from_physmap` / `XENMEM_add_to_physmap` / `GNTTABOP_unmap_grant_ref`) -> `iommu_iotlb_flush` / `iommu_iotlb_flush_all` (`xen/drivers/passthrough/iommu.c:478, 507`) -> `amd_iommu_flush_iotlb_pages` (`xen/drivers/passthrough/amd/iommu_map.c:606`) -> `amd_iommu_flush_pages` / `amd_iommu_flush_all_pages` (`xen/drivers/passthrough/amd/iommu_cmd.c:356, 361`) -> `_amd_iommu_flush_pages` (`iommu_cmd.c:330, 343-352`, gated on `ats_enabled`) -> `amd_iommu_flush_all_iotlbs` (`iommu_cmd.c:312, 317-322`) -> `amd_iommu_flush_iotlb` (`iommu_cmd.c:279, 288`) -> `pci_ats_enabled` (`xen/drivers/passthrough/ats.h:30, 35-36`).

- **What the attacker controls and what goes wrong**:
  - When `ats=1`, `amd_iommu_flush_all_iotlbs()` passes every `struct pci_dev` in `d->pdev_list` (and `dom_xen->pdev_list` when `d` is dom0) to `amd_iommu_flush_iotlb()` without checking `pci_ats_device(pdev)` or `pdev->ats.cap_pos`.
  - `amd_iommu_flush_iotlb()` unconditionally invokes `pci_ats_enabled(pdev)`:
    ```c
    /* xen/drivers/passthrough/amd/iommu_cmd.c:285-289 */
    if ( !ats_enabled )
        return;

    if ( !pci_ats_enabled(pdev) )
        return;
    ```
    ```c
    /* xen/drivers/passthrough/ats.h:30-41 */
    static inline int pci_ats_enabled(const struct pci_dev *pdev)
    {
        u32 value;
        int pos;

        pos = pci_find_ext_capability(pdev, PCI_EXT_CAP_ID_ATS);
        BUG_ON(!pos);

        value = pci_conf_read16(pdev->sbdf, pos + ATS_REG_CTL);

        return value & ATS_ENABLE;
    }
    ```
  - `pci_find_ext_capability()` -> `pci_find_next_ext_capability()` (`xen/drivers/pci/pci.c:108-140`) returns `0` whenever: (a) `pdev` lacks extended config space (`!pdev->ext_cfg`), (b) `pdev` does not implement `PCI_EXT_CAP_ID_ATS`, or (c) live PCIe config read returns `0` or `0xFFFFFFFF` (`(header == 0) || (header == -1)` at `pci.c:128`), e.g. when a driver domain puts a passthrough device into D3cold, resets it (FLR/link reset), or causes a device hang.
  - Consequences:
    1. **Immediate host hypervisor panic on any domain containing a non-ATS PCI device (`shown`)**: Under `ats=1`, the first IOMMU flush on any domain (including `sys-net`, `sys-usb`, or dom0) that owns any non-ATS PCI device returns `pos == 0` and hits `BUG_ON(!pos)` in `ats.h:36` (active in release builds), crashing the entire host.
    2. **Guest-triggered host hypervisor panic even when all assigned devices support ATS (`shown`)**: Because `pci_ats_enabled()` re-walks live PCIe extended config space instead of checking cached `pdev->ats.cap_pos`, a driver domain that places an ATS-capable passthrough device into a reset/unresponsive/D3cold state where config space reads `0xFFFFFFFF` or `0` and issues an IOMMU-flushing memory op triggers `pos == 0` -> `BUG_ON(!pos)` and panics Xen.

- **Preconditions under Qubes defaults**:
  - Requires Xen boot parameter `ats=1` (`ats_enabled == true`, off by default in Qubes OS) on an AMD IOMMU host. Once `ats=1` is enabled, any unprivileged passthrough driver domain can trigger it deterministically via a normal memory/P2M unmap hypercall.

- **Decisive observation for a lab test**:
  - Boot an AMD host with `ats=1` and a domain owning at least one non-ATS PCI device (or an ATS passthrough device placed in reset/D3cold). Trigger one IOMMU page flush (`XENMEM_decrease_reservation` / `XENMEM_add_to_physmap` or dom0 DMA unmap); observe Xen crashing immediately at `BUG_ON(!pos)` in `pci_ats_enabled()` called from `amd_iommu_flush_iotlb()`.

- **Duplicate search**:
  - `git blame` / `git log -L 279,327:xen/drivers/passthrough/amd/iommu_cmd.c` in newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`): unfixed; commit `6ada70ef0f` (2026-01-13) changed `pci_ats_enabled(pdev->seg, pdev->bus, pdev->devfn)` to `pci_ats_enabled(pdev)` while leaving `BUG_ON(!pos)` and the missing `pci_ats_device(pdev)` / `pdev->ats.cap_pos` check intact.
  - `xsa-history.tsv`: no XSA covers this bug (ATS is not security-supported by Xen).
  - Tracker grep (`/srv/qubes-lab/tracker`): no mention of this `BUG_ON(!pos)` panic in `amd_iommu_flush_iotlb`.

- **Comparison with r43**:
  - `r43` (`xen/drivers/passthrough/amd/iommu_cmd.c:288`) has the same unfixed bug (passing `(pdev->seg, pdev->bus, pdev->devfn)` to `pci_ats_enabled()`, which likewise performs `pci_find_ext_capability()` followed by `BUG_ON(!pos)`).

- **Variants**:
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_cmd.c:amd_iommu_flush_iotlb -k 10` and `xenidx.py query --tree r44 "check pci_ats_enabled extended capability before device IOTLB flush" -k 10`: checked all call sites of `pci_ats_enabled()` across `r44`:
    - `xen/drivers/passthrough/amd/pci_amd_iommu.c:277` (`use_ats() && !pci_ats_enabled(pdev)`) and `pci_amd_iommu.c:420` (`pci_ats_device(pdev) && pci_ats_enabled(pdev)`): both guard with `pci_ats_device(pdev)` first, avoiding the non-ATS crash, though a device dropping off the link between the two consecutive live config walks can still hit `BUG_ON(!pos)`.
    - Intel VT-d (`vtd/qinval.c:dev_invalidate_iotlb`) never calls `pci_ats_enabled()`; it iterates only `iommu->ats_devices` populated by `enable_ats_device()`.

- **Optional features / Qubes defaults**:
  - Xen `ats` boot parameter (`ats_enabled`): defaults to `false` (`xen/drivers/passthrough/ats.c:21-22`); not enabled in Qubes OS (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779, 783`). Guests cannot change it.

- **Ratings**:
  - `defect: high` — Unconditional `BUG_ON(!pos)` hypervisor panic on any non-ATS device (and on any reset/unreachable ATS device) during normal IOMMU flushes when `ats=1`, present in `r43`, `r44`, and `4.23-unstable`.
  - `trigger under Qubes defaults: low` — Requires non-default Xen boot option `ats=1`, which Qubes OS does not enable and guests cannot toggle.
