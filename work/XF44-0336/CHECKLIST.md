# Bug-Class Checklist for X44-0336 (`xen/arch/x86/include/asm/io_apic.h:1-219`)

Scope reviewed: all 219 lines of `xen/arch/x86/include/asm/io_apic.h` in tree `r44`, covering macros (`IO_APIC_BASE`, `IO_APIC_ID`, `IO_APIC_REDIR_*`, `ioapic_reg_remapped`), register/RTE unions and structs (`union IO_APIC_reg_00`..`03`, `struct IO_APIC_route_entry`), and all five `static inline` functions (`__io_apic_read`, `io_apic_read`, `__io_apic_write`, `io_apic_write`, `io_apic_modify`). Three built functions (`__io_apic_read`, `io_apic_read`, `__io_apic_write`) moved `BOOT -> G` (see `CLASS.md`); two (`io_apic_write`, `io_apic_modify`) are unused (`built=no`, zero callers).

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing upper bound)**:
  - Checked `IO_APIC_BASE(idx)` (`:17-20`), `IO_APIC_ID(idx)` (`:22`), `ioapic_reg_remapped(reg)` (`:140`), and all five inline functions.
  - `FIX_IO_APIC_BASE_0` through `FIX_IO_APIC_BASE_END` spans `MAX_IO_APICS` (128) fixmap slots (`fixmap.h:58-59`), matching `mp_ioapics[MAX_IO_APICS]` (`:134`) and `nr_ioapic_entries[MAX_IO_APICS]` (`:80`). `mp_register_ioapic()` (`mpparse.c:875`) panics if `nr_ioapics >= MAX_IO_APICS`, and `ioapic_init_mappings()` (`io_apic.c:2445`) enforces 1 KiB alignment so `regs[0]` (+0x00) and `regs[4]` (+0x10) stay inside the single mapped fixmap page.
  - On all G-class paths (`io_apic_level_ack_pending`, `__ioapic_read_entry`, `__ioapic_write_entry`), `apic` and `pin` come from hypervisor-owned `irq_2_pin[irq]` (`0 <= apic < nr_ioapics`, `0 <= pin < nr_ioapic_entries[apic]`, skipping `pin == -1`), so `reg = 0x10/0x11 + 2 * pin` is bounded and cannot overflow.
  - **Finding (dom0-only `code-note`, `X44-0336-01`)**: `ioapic_reg_remapped(reg)` (`:140`) checks only `iommu_intremap && ((reg) >= 0x10)` with no upper bound against `0x10 + 2 * nr_ioapic_entries[apic]`, despite the comment `/* Only need to remap ioapic RTE (reg: 10~3Fh) */`. When PV dom0 calls `PHYSDEVOP_apic_read` -> `ioapic_guest_read()` (`io_apic.c:2204`) or `PHYSDEVOP_apic_write` -> `ioapic_guest_write()` (`io_apic.c:2281`) with `reg >= 0x10 + 2 * nr_ioapic_entries[apic]`, `io_apic_read()` (`:152-153`) dispatches into `iommu_read_apic_from_ire()`, causing an out-of-bounds heap read in VT-d `apic_pin_2_ir_idx[apic][pin]` (`vtd/intremap.c:406`) and AMD-Vi `ioapic_sbdf[idx].pin_2_idx[pin]` (`amd/iommu_intr.c:381`). Overlaps `X44-0282-01`, `X44-0282-02`, `V-017-01`, and `X44-0156-03`.
- **b. Speculative bounds (`array_index_nospec()` / `evaluate_nospec()`)**:
  - Checked `mp_ioapics[idx]` in `IO_APIC_BASE(idx)` (`:20`) and `IO_APIC_ID(idx)` (`:22`). On G-class paths, `apic` comes from hypervisor-owned `irq_2_pin[irq].apic`, where `irq` was resolved through `d->pirq_tree` radix lookup or `hvm_irq_dpci->girq[guest_gsi]` list walk rather than a raw guest-supplied array index into `mp_ioapics[]`. No missing `array_index_nospec()` in `io_apic.h`.
- **c. Guest memory reads / double fetch / `copy_from_guest` / `copy_to_guest`**:
  - None of the functions access guest memory. MMIO accesses in `__io_apic_read()` (`:144-147`) and `__io_apic_write()` (`:159-162`) use `volatile uint32_t *regs` over `PAGE_HYPERVISOR_UCMINUS` fixmap pages, preserving IOREGSEL (`regs[0]`) then IOWIN (`regs[4]`) ordering.
- **d. Locking, lock order, RCU, teardown races, UAF**:
  - Checked every runtime caller of `__io_apic_read`, `io_apic_read`, and `__io_apic_write` for `ioapic_lock` and IRQ-disable discipline.
  - All G-class callers (`io_apic_level_ack_pending`, `mask_IO_APIC_irq`, `unmask_IO_APIC_irq`, `eoi_IO_APIC_irq`, `startup_edge_ioapic_irq`, `set_ioapic_affinity_irq`, `mask_and_ack_level_ioapic_irq`, `end_level_ioapic_irq_old`, `end_level_ioapic_irq_new`) hold `ioapic_lock` with local IRQs disabled (`spin_lock_irqsave`, or `spin_lock` while holding `desc->lock` with IRQs disabled in `pirq_guest_bind`/`flush_ready_eoi`/hard IRQ). Lock order is consistently `desc->lock -> ioapic_lock -> IOMMU intremap lock`.
  - `mp_ioapics[]` and IO-APIC fixmap entries are static/boot-initialized and never freed at runtime; no UAF or teardown race.
  - Note outside this chunk: dom0-only debug key `'V'` (`vtd_dump_iommu_info`, `xen/drivers/passthrough/vtd/utils.c:260,266`) reads `__io_apic_read`/`__ioapic_read_entry` without `ioapic_lock` (not memory-safety and outside `X44-0336`).
- **e. Reference counts**:
  - No domain, page, or grant reference counts are touched in `io_apic.h`.
- **f. Error paths leaving state half-updated**:
  - None of the five functions allocate resources or have partial-update error paths.
- **g. Hypercall continuations, preemption, unbounded work**:
  - All five functions execute in O(1) time with no loops or continuations.
- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`**:
  - `__io_apic_read`, `io_apic_read`, and `__io_apic_write` contain no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
  - `io_apic_write` (`:168`) and `io_apic_modify` (`:179`) have `BUG_ON(reg >= 0x10)`, but both are `built=no` (unused `static inline`, zero callers).
- **i. Uninitialized data copied to a guest**:
  - No guest copies occur in `io_apic.h`. All register unions (`reg_00`..`03`) cover all 32 bits and `struct IO_APIC_route_entry` covers all 64 bits with no padding holes.
- **j. 32-bit compat; PV/HVM/PVH differences; other vCPUs**:
  - `CONFIG_PV32` is disabled in Qubes `xen/.config`. `io_apic.h` has no guest ABI structs.
  - `PHYSDEVOP_apic_read`/`write` are PV-only (`hvm_physdev_op` rejects them with `-ENOSYS`), so only PV dom0 reaches `ioapic_guest_read`/`write`. HVM driver domains and PV64 stub domains reach `__io_apic_read`, `io_apic_read`, and `__io_apic_write` via passthrough GSI IRQ paths.
- **k. XSM**:
  - `io_apic.h` has no XSM hooks; access control lives in callers: `xsm_apic(XSM_PRIV)` for `PHYSDEVOP_apic_read`/`write`, `xsm_resource_setup_gsi(XSM_PRIV)` for `PHYSDEVOP_setup_gsi`, `xsm_bind_pt_irq(XSM_DM_PRIV)`/`xsm_unbind_pt_irq(XSM_DM_PRIV)` + `irq_access_permitted(currd, irq)` for stubdom passthrough IRQ bind/unbind, and per-domain PIRQ/GSI binding for driver-domain EOI/affinity/event-channel ops.
- **l. XSA history**:
  - `xsa-history.tsv` records no XSAs touching `xen/arch/x86/include/asm/io_apic.h` or `xen/arch/x86/io_apic.c`.
