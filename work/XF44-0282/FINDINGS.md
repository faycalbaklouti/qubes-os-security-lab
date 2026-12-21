# Findings for X44-0282 (`xen/arch/x86/io_apic.c:1477-2542`)

Summary: Eight functions in this D0-classed chunk are reachable by guests, stub domains, or driver domains (moved D0 -> G; see `CLASS.md`). A full bug-class pass (`CHECKLIST.md`, items a to l) over those eight G-class functions found no security leads. Two dom0-only functions (`ioapic_guest_read()` and `ioapic_guest_write()`) contain clear memory-safety bugs and are reported below as `code-note` leads (not security issues under the Qubes OS threat model).

## LEAD X44-0282-01 | xen/arch/x86/io_apic.c:2204 | ioapic_guest_read() passes an unchecked register number to io_apic_read(), causing an out-of-bounds heap read in the IOMMU interrupt-remapping table (code-note)

- **Classification**: `code-note` (not security; dom0 only under the Qubes OS threat model).
- **Path**:
  1. `do_physdev_op()` (`xen/arch/x86/physdev.c:382-394`, `case PHYSDEVOP_apic_read`) copies `struct physdev_apic apic` from the caller (`physdev.c:385`), checks `xsm_apic(XSM_PRIV, currd, cmd)` (`physdev.c:387`), and calls `ioapic_guest_read(apic.apic_physbase, apic.reg, &apic.value)` (`physdev.c:390`).
  2. `ioapic_guest_read()` (`xen/arch/x86/io_apic.c:2195-2208`) validates `physbase` via `ioapic_physbase_to_id(physbase)` (`io_apic.c:2200`) and passes the unchecked `unsigned int reg` directly to `io_apic_read(apic, reg)` (`io_apic.c:2204`).
  3. `io_apic_read()` (`xen/arch/x86/include/asm/io_apic.h:150-155`) checks `ioapic_reg_remapped(reg)` (`iommu_intremap && ((reg) >= 0x10)` at `io_apic.h:140`) and calls `iommu_read_apic_from_ire(apic, reg)` (`xen/drivers/passthrough/x86/iommu.c:173-176`).
  4. On Intel VT-d, `io_apic_read_remap_rte()` (`xen/drivers/passthrough/vtd/intremap.c:396-415`) computes `unsigned int ioapic_pin = (reg - 0x10) / 2` (`:399`) and indexes `apic_pin_2_ir_idx[apic][ioapic_pin]` (`:406`).
  5. On AMD-Vi, `amd_iommu_read_ioapic_from_ire()` (`xen/drivers/passthrough/amd/iommu_intr.c:365-408`) computes `unsigned int pin = (reg - 0x10) / 2` (`:371`) and indexes `ioapic_sbdf[idx].pin_2_idx[pin]` (`:381`).
- **Defect in code**:
  ```c
  int ioapic_guest_read(unsigned long physbase, unsigned int reg, u32 *pval)
  {
      int apic;
      unsigned long flags;

      if ( (apic = ioapic_physbase_to_id(physbase)) < 0 )
          return apic;

      spin_lock_irqsave(&ioapic_lock, flags);
      *pval = io_apic_read(apic, reg);
      spin_unlock_irqrestore(&ioapic_lock, flags);

      return 0;
  }
  ```
  Neither `do_physdev_op()`, `ioapic_guest_read()`, nor the VT-d / AMD-Vi `read_apic_from_ire` hooks validate that `reg < 0x10 + 2 * nr_ioapic_entries[apic]` (i.e. `pin < nr_ioapic_entries[apic]`). The per-IO-APIC arrays are heap-allocated to `nr_ioapic_entries[apic]` elements (`apic_pin_2_ir_idx` at `xen/drivers/passthrough/vtd/intremap.c:69-88`, `ioapic_sbdf[idx].pin_2_idx` at `xen/drivers/passthrough/amd/iommu_acpi.c:830,1144`). Any `reg >= 0x10 + 2 * nr_ioapic_entries[apic]` (up to `UINT_MAX`, giving `pin` up to `0x7ffffff7`) causes an out-of-bounds heap read in Xen, crashing the host on unmapped offsets or reading arbitrary Xen heap words into the IRE lookup index.
- **Preconditions and Qubes defaults**:
  - Caller must pass `xsm_apic(XSM_PRIV, currd, cmd)` (`xen/include/xsm/dummy.h:626-631`; Qubes default: `CONFIG_XSM` is off, dummy policy restricts `XSM_PRIV` to dom0).
  - `PHYSDEVOP_apic_read` is accepted only on the PV hypercall path (rejected with `-ENOSYS` by `hvm_physdev_op()` at `xen/arch/x86/hvm/hypercall.c:67-97`); Qubes dom0 runs as PV64 by default.
  - `iommu_intremap` must be enabled for the IOMMU heap OOB read (Qubes default: enabled on both Intel VT-d and AMD-Vi hardware).
- **Duplicate search**:
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` commit `119f9b8f47`): unchanged at `xen/arch/x86/io_apic.c:2157-2170` (`git log -L :ioapic_guest_read:xen/arch/x86/io_apic.c` shows no recent changes).
  - `xsa-history.tsv`: no XSAs touch `xen/arch/x86/io_apic.c`.
  - `r43`: identical code at `xen/arch/x86/io_apic.c:2400-2413`.
  - Tracker (`/srv/qubes-lab/tracker`): overlaps `XV-017` (`work/XV-017/VARIANTS.md` `V-017-01` for VT-d `io_apic_read_remap_rte()` and `X44-0156-03` for AMD-Vi `amd_iommu_read_ioapic_from_ire()`, both already recorded as dom0-only `code-note`s).
- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/io_apic.c:ioapic_guest_read -k 10` and `xenidx.py query --tree r44 "unchecked IO-APIC register or pin index passed to io_apic_read or irq_to_desc" -k 10` surfaced `vioapic_read_indirect` (bounds-checked `redir_index >= vioapic->nr_pins` at `vioapic.c:119`), `iommu_read_apic_from_ire` (wrapper), `amd_iommu_read_ioapic_from_ire` (callee, same OOB), and `ioapic_guest_write` (reported separately as `X44-0282-02`).
- **Ratings**:
  - `defect: high` — missing bounds check produces an arbitrary-offset out-of-bounds heap read in the hypervisor on both VT-d and AMD-Vi interrupt-remapping paths.
  - `trigger under Qubes defaults: low` — `PHYSDEVOP_apic_read` is gated by `xsm_apic(XSM_PRIV)` (PV dom0 only); dom0 is trusted under the Qubes threat model, and no unprivileged guest, stub domain, or driver domain can reach it (though `iommu_intremap` and PV dom0 are both enabled by default).
- **Confidence**: `high` (direct code path verified from `do_physdev_op` through `ioapic_guest_read` into both VT-d and AMD-Vi array allocations).

## LEAD X44-0282-02 | xen/arch/x86/io_apic.c:2230 | ioapic_guest_write() derives pin and irq from an unchecked register number without bounds checks, causing out-of-bounds heap accesses and a NULL dereference (code-note)

- **Classification**: `code-note` (not security; dom0 only under the Qubes OS threat model).
- **Path**:
  1. `do_physdev_op()` (`xen/arch/x86/physdev.c:396-406`, `case PHYSDEVOP_apic_write`) copies `struct physdev_apic apic` from the caller (`:399`), checks `xsm_apic(XSM_PRIV, currd, cmd)` (`:401`), and calls `ioapic_guest_write(apic.apic_physbase, apic.reg, apic.value)` (`:404`).
  2. `ioapic_guest_write()` (`xen/arch/x86/io_apic.c:2216-2352`) validates `physbase` via `ioapic_physbase_to_id(physbase)` (`:2223`), rejects `reg < 0x10` or odd `reg` (`:2227`), and computes `pin = (reg - 0x10) >> 1` (`:2230`) without checking `pin < nr_ioapic_entries[apic]`.
  3. Line `:2257` computes `irq = apic_pin_2_gsi_irq(apic, pin)` which, for any `pin` not found in `mp_irqs[]`, returns `io_apic_gsi_base(apic) + pin` (`:2192`) without checking `irq < nr_irqs_gsi` or `irq < nr_irqs`. Only `irq < 0` is rejected (`:2258`).
  4. Line `:2261` indexes `desc = irq_to_desc(irq)` (`&irq_desc[irq]`, `xen/include/xen/irq.h:110`), followed by dereferences of `desc->action` (`:2278`), `io_apic_read(apic, 0x10 + 2 * pin)` (`:2281`), `desc->arch.vector` (`:2291`), `desc->handler->enable` (`:2292`), `add_pin_to_irq(irq, apic, pin)` (`:2296`), `desc->handler = ...` (`:2324`), `desc->status |= IRQ_DISABLED` (`:2343`), and `__ioapic_write_entry(apic, pin, false, rte)` (`:2347`).
- **Defect in code**:
  ```c
      /* Only write to the first half of a route entry. */
      if ( (reg < 0x10) || (reg & 1) )
          return 0;

      pin = (reg - 0x10) >> 1;
      ...
      irq = apic_pin_2_gsi_irq(apic, pin);
      if ( irq < 0 )
          return irq;

      desc = irq_to_desc(irq);
  ```
  Because `pin` is never bounded by `nr_ioapic_entries[apic]` and `irq` is never bounded by `nr_irqs_gsi` (or `nr_irqs`), an out-of-range even `reg >= 0x10 + 2 * nr_ioapic_entries[apic]` triggers multiple hypervisor memory-safety failures:
  1. When `irq >= nr_irqs`: `irq_to_desc(irq)` (`&irq_desc[irq]`) reads and writes out of bounds past the `irq_desc` array allocated for `nr_irqs` entries (`xen/arch/x86/irq.c:429`).
  2. When `nr_irqs_gsi <= irq < nr_irqs`: `init_irq_data()` (`xen/arch/x86/irq.c:434-446`) leaves `irq_desc[irq]` uninitialized (`desc->handler == NULL`, `desc->arch.cpu_mask == NULL`), causing an immediate NULL pointer dereference at `desc->handler->enable == enable_8259A_irq` (`io_apic.c:2292`). If `irq >= PIN_MAP_SIZE` (`2 * nr_irqs_gsi`), `add_pin_to_irq(irq, apic, pin)` (`io_apic.c:141,2296`) also reads/writes past `irq_2_pin[]`; if `nr_irqs_gsi <= irq < PIN_MAP_SIZE`, it corrupts the `irq_2_pin` free list.
  3. Even if `irq < nr_irqs_gsi` (possible on a multi-IO-APIC host where `apic = 0` and `pin >= nr_ioapic_entries[0]` overlaps IO-APIC 1's GSI range):
     - If `desc->action` is non-NULL, `io_apic_read(apic, 0x10 + 2 * pin)` (`:2281`) reads out of bounds on `apic_pin_2_ir_idx[apic][pin]` (VT-d, `vtd/intremap.c:406`) or `ioapic_sbdf[idx].pin_2_idx[pin]` (AMD-Vi, `amd/iommu_intr.c:381`).
     - If `desc->action` is NULL, `__ioapic_write_entry(apic, pin, false, rte)` (`:2347`) writes out of bounds on `apic_pin_2_ir_idx[apic][pin]` (VT-d, `vtd/intremap.c:332,337`) or `ioapic_sbdf[idx].pin_2_idx[pin]` (AMD-Vi, `amd/iommu_intr.c:352`), and then `__ioapic_write_entry(..., true, ...)` writes out of bounds to `io_apic_pin_eoi[apic][pin]` (`io_apic.c:306`, allocated to `nr_ioapic_entries[apic]` bytes at `io_apic.c:1358`).
  - Secondary code-hygiene notes in the same function: `desc->action`, `desc->arch.vector`, `desc->handler`, and `desc->status` are accessed without holding `desc->lock`, `add_pin_to_irq()` is called without `ioapic_lock`, and a failed `map_domain_pirq()` (`:2315`) does not roll back the `add_pin_to_irq()`/`assign_irq_vector()` changes from `:2291-2308`.
- **Preconditions and Qubes defaults**:
  - Caller must pass `xsm_apic(XSM_PRIV, currd, cmd)` (`xen/include/xsm/dummy.h:626-631`; Qubes default: `CONFIG_XSM` is off, dummy policy restricts `XSM_PRIV` to dom0).
  - `PHYSDEVOP_apic_write` is accepted only on the PV hypercall path (rejected with `-ENOSYS` by `hvm_physdev_op()` at `xen/arch/x86/hvm/hypercall.c:67-97`); Qubes dom0 runs as PV64 by default.
  - The `irq_desc[]` OOB and `desc->handler` NULL dereference occur regardless of whether `iommu_intremap` is enabled; the IOMMU IRE table and `io_apic_pin_eoi` OOB writes occur with `iommu_intremap` enabled (Qubes default on Intel VT-d and AMD-Vi).
- **Duplicate search**:
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` commit `119f9b8f47`): unchanged at `xen/arch/x86/io_apic.c:2178-2314` (latest touch `dc6f5458e9` only replaced `*(u32 *)&rte` with `rte.low`).
  - `xsa-history.tsv`: no XSAs touch `xen/arch/x86/io_apic.c`.
  - `r43`: identical missing bounds checks at `xen/arch/x86/io_apic.c:2421-2557`.
  - Tracker (`/srv/qubes-lab/tracker`): overlaps `XV-017` (`work/XV-017/VARIANTS.md` `V-017-02`, already recorded as a dom0-only `code-note`). This review additionally identifies the `desc->handler->enable` NULL dereference for `nr_irqs_gsi <= irq < nr_irqs`, `irq_2_pin[]` OOB/free-list corruption, and `io_apic_pin_eoi[apic][pin]` / IOMMU IRE table OOB heap writes.
- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/io_apic.c:ioapic_guest_write -k 10`: checked `io_apic_set_pci_routing` (callers `PHYSDEVOP_setup_gsi` at `physdev.c:600` and `mp_register_gsi` at `mpparse.c:1072-1098` bound `gsi < nr_irqs_gsi`, `mp_find_ioapic`, and `ioapic_pin <= MP_MAX_IOAPIC_PIN`), `vioapic_write_redirent` (bounds `idx < vioapic->nr_pins` at `vioapic.c:226,229,339`), and `ioapic_guest_read` (reported as `X44-0282-01`).
- **Ratings**:
  - `defect: high` — missing bounds checks on `pin` and `irq` cause arbitrary-offset OOB heap reads/writes (`irq_desc[]`, `irq_2_pin[]`, VT-d/AMD-Vi IRE pin tables, `io_apic_pin_eoi[][]`) and a NULL pointer dereference (`desc->handler->enable`) in hypervisor context.
  - `trigger under Qubes defaults: low` — `PHYSDEVOP_apic_write` is gated by `xsm_apic(XSM_PRIV)` (PV dom0 only); dom0 is trusted under the Qubes threat model, and no unprivileged guest, stub domain, or driver domain can reach it.
- **Confidence**: `high` (direct code path verified through `ioapic_guest_write`, `apic_pin_2_gsi_irq`, `init_irq_data`, `add_pin_to_irq`, `__ioapic_write_entry`, VT-d `intremap.c`, and AMD-Vi `iommu_intr.c`).
