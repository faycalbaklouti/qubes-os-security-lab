# Findings for X44-0336 (`xen/arch/x86/include/asm/io_apic.h:1-219`)

Summary: Three of the five functions in this BOOT-classed header (`__io_apic_read`, `io_apic_read`, `__io_apic_write`) are reachable by driver domains with PCI passthrough and PV64 stub domains under Qubes OS defaults (moved `BOOT -> G`; see `CLASS.md`). The remaining two (`io_apic_write`, `io_apic_modify`) are unused (`built=no`, zero callers). A full bug-class pass (`CHECKLIST.md`, items a to l) found no attacker-triggerable security leads on the G-class paths. One dom0-only memory-safety defect in `io_apic_read()` / `ioapic_reg_remapped()` is recorded below as a `code-note` lead (overlapping `X44-0282-01`, `X44-0282-02`, `V-017-01`, and `X44-0156-03`).

## LEAD X44-0336-01 | xen/arch/x86/include/asm/io_apic.h:152 | io_apic_read() and ioapic_reg_remapped() lack an upper bound on reg before iommu_read_apic_from_ire(), allowing dom0 OOB heap reads (code-note)

- **Classification**: `code-note` (not security; dom0 only under the Qubes OS threat model).
- **Path**:
  1. `do_physdev_op()` (`xen/arch/x86/physdev.c:382-394`, `case PHYSDEVOP_apic_read`) copies `struct physdev_apic apic` from the caller (`physdev.c:385`), enforces `xsm_apic(XSM_PRIV, currd, cmd)` (`physdev.c:387`), and calls `ioapic_guest_read(apic.apic_physbase, apic.reg, &apic.value)` (`physdev.c:390`). (Similarly, `case PHYSDEVOP_apic_write` at `physdev.c:396-406` calls `ioapic_guest_write()`, which calls `io_apic_read(apic, 0x10 + 2 * pin)` at `io_apic.c:2281` with unchecked `pin = (reg - 0x10) >> 1` when `desc->action != NULL`.)
  2. `ioapic_guest_read()` (`xen/arch/x86/io_apic.c:2195-2208`) resolves `apic = ioapic_physbase_to_id(physbase)` (`:2200`) and passes the unchecked `unsigned int reg` straight to `io_apic_read(apic, reg)` (`:2204`).
  3. `io_apic_read()` (`xen/arch/x86/include/asm/io_apic.h:150-155`) tests `ioapic_reg_remapped(reg)` (`io_apic.h:140`), which evaluates `iommu_intremap && ((reg) >= 0x10)`, and dispatches into `iommu_read_apic_from_ire(apic, reg)` (`xen/drivers/passthrough/x86/iommu.c:173-176`).
  4. On Intel VT-d, `io_apic_read_remap_rte()` (`xen/drivers/passthrough/vtd/intremap.c:396-415`) computes `unsigned int ioapic_pin = (reg - 0x10) / 2` (`:399`) and reads `apic_pin_2_ir_idx[apic][ioapic_pin]` (`:406`).
  5. On AMD-Vi, `amd_iommu_read_ioapic_from_ire()` (`xen/drivers/passthrough/amd/iommu_intr.c:365-408`) computes `unsigned int pin = (reg - 0x10) / 2` (`:371`) and reads `ioapic_sbdf[idx].pin_2_idx[pin]` (`:381`).
- **Defect in code**:
  ```c
  /* Only need to remap ioapic RTE (reg: 10~3Fh) */
  #define ioapic_reg_remapped(reg) (iommu_intremap && ((reg) >= 0x10))

  static inline unsigned int io_apic_read(unsigned int apic, unsigned int reg)
  {
      if ( ioapic_reg_remapped(reg) )
          return iommu_read_apic_from_ire(apic, reg);
      return __io_apic_read(apic, reg);
  }
  ```
  Although the comment states that only IO-APIC RTE registers should be remapped, `ioapic_reg_remapped(reg)` checks only the lower bound `(reg) >= 0x10` and omits the upper bound `(reg) < 0x10 + 2 * nr_ioapic_entries[apic]` (with `nr_ioapic_entries[]` already declared at `io_apic.h:80`). Neither `ioapic_guest_read()` nor the VT-d/AMD-Vi `read_apic_from_ire` hooks validate the upper bound either. Both per-IO-APIC lookup arrays are heap-allocated to `nr_ioapic_entries[apic]` entries (`apic_pin_2_ir_idx` at `vtd/intremap.c:69-88`, `ioapic_sbdf[idx].pin_2_idx` at `amd/iommu_acpi.c:830,1144`). Consequently, any `reg >= 0x10 + 2 * nr_ioapic_entries[apic]` (up to `UINT_MAX`, yielding `pin` up to `0x7ffffff7`) causes an out-of-bounds heap read in Xen (a `#PF` host crash at unmapped offsets, or interpreting out-of-bounds heap data as an IRTE index). On the G-class caller path (`io_apic_level_ack_pending()` at `io_apic.c:1586`), `apic` and `pin` come from hypervisor-owned `irq_2_pin[irq]`, so untrusted guests cannot supply an out-of-range `reg`.
- **Preconditions and Qubes defaults**:
  - Caller must pass `xsm_apic(XSM_PRIV, currd, cmd)` (`xen/include/xsm/dummy.h:626-631`; Qubes default: `CONFIG_XSM` is not set, so dummy XSM limits `XSM_PRIV` to dom0).
  - `PHYSDEVOP_apic_read` and `PHYSDEVOP_apic_write` are only available on the PV hypercall path (`hvm_physdev_op()` at `xen/arch/x86/hvm/hypercall.c:67-97` returns `-ENOSYS`); Qubes dom0 runs as PV64 by default.
  - `iommu_intremap` must be enabled (Qubes default: enabled on both Intel VT-d and AMD-Vi platforms).
- **Decisive observation (for reference only; dom0-only `code-note`)**:
  - A `PHYSDEVOP_apic_read` call from PV dom0 with `apic_physbase` equal to a live IO-APIC physical base and `reg >= 0x10 + 2 * nr_ioapic_entries[apic]` (for example `reg = 0xffffffff`) enters `iommu_read_apic_from_ire()` and faults on the out-of-bounds read of `apic_pin_2_ir_idx[apic][pin]` (Intel VT-d) or `ioapic_sbdf[idx].pin_2_idx[pin]` (AMD-Vi).
- **Duplicate search**:
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` commit `119f9b8f47`): unchanged at `xen/arch/x86/include/asm/io_apic.h:140,150-155` (`git log -L 139,156:xen/arch/x86/include/asm/io_apic.h` last touched `ioapic_reg_remapped` in `fae0372140` and `__io_apic_read` in `dae7ea5138`).
  - `xsa-history.tsv`: no XSAs touch `xen/arch/x86/include/asm/io_apic.h` or `xen/arch/x86/io_apic.c`.
  - Other tree (`r43`): identical code at `xen/arch/x86/include/asm/io_apic.h:139,149-154`.
  - Tracker (`/srv/qubes-lab/tracker`): directly overlaps the same chain tracked as dom0-only `code-note`s in `XF44-0282` (`X44-0282-01` at `ioapic_guest_read`, `X44-0282-02` at `ioapic_guest_write`) and `XV-017` (`V-017-01` at `io_apic_read_remap_rte`, `X44-0156-03` at `amd_iommu_read_ioapic_from_ire`).
- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/include/asm/io_apic.h:io_apic_read -k 10` and `xenidx.py query --tree r44 "IO-APIC register number checked only for lower bound before interrupt remapping lookup" -k 10`:
    - `vioapic_read_indirect` (`xen/arch/x86/hvm/vioapic.c:90-135`): properly checks `redir_index >= vioapic->nr_pins` (`:119`) and uses `array_index_nospec` (`:126`).
    - `apic_read` / `apic_mem_read` (`xen/arch/x86/include/asm/apic.h:59-105`): internal local-APIC helpers with constant register offsets only.
    - `ioapic_id_to_index` (`xen/drivers/passthrough/amd/iommu_intr.c:97-109`): returns `MAX_IO_APICS` sentinel checked by callers.
    - `ioapic_guest_read`, `io_apic_read_remap_rte`, `amd_iommu_read_ioapic_from_ire`: part of the same chain noted above.
- **Ratings**:
  - `defect: high` — missing upper bound in `ioapic_reg_remapped(reg)` / `io_apic_read()` routes arbitrary `reg >= 0x10 + 2 * nr_ioapic_entries[apic]` into IOMMU IRE lookup functions that index heap arrays of length `nr_ioapic_entries[apic]` without bounds checks, causing an arbitrary-offset hypervisor out-of-bounds heap read on both VT-d and AMD-Vi.
  - `trigger under Qubes defaults: low` — `PHYSDEVOP_apic_read`/`write` are restricted by `xsm_apic(XSM_PRIV)` to PV dom0, which is trusted under the Qubes OS threat model; no untrusted HVM/PVH qube, stub domain, or driver domain can supply an out-of-range `reg`.
- **Confidence**: `high` (verified end to end across `physdev.c`, `io_apic.c`, `io_apic.h`, `vtd/intremap.c`, and `amd/iommu_intr.c`).
