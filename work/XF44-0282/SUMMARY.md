# Summary: XF44-0282 (`xen/arch/x86/io_apic.c:1477-2542`)

## Counts

- **Chunk**: `X44-0282` (`r44`, `xen/arch/x86/io_apic.c:1477-2542`, 1,066 lines, setup class `D0`)
- **Total functions**: 31 (all `built=yes`)
- **Verdicts**:
  - `clean`: 8 (the 8 functions moved `D0` -> `G`)
  - `lead`: 2 (both dom0-only memory-safety `code-note`s, not security)
  - `unreachable`: 21 (12 boot-only, 6 dom0-only, 3 Xen IRQ0 hardware-only)
  - `not-built`: 0
- **Class changes**: 8 (`D0` -> `G`)
- **Security leads**: 0
- **Code-note leads**: 2 (both `high` confidence, `defect: high`, `trigger under Qubes defaults: low`)
- **Ledger gate (`ledger_check.py`)**: `OK X44-0282 rows=31`

## Class Changes (`D0` -> `G`)

1. `startup_edge_ioapic_irq` (`1500-1515`) — `ioapic_edge_type.startup` via `pirq_guest_bind()` (`XEN_DOMCTL_bind_pt_irq` from PV64 stubdom / `EVTCHNOP_bind_pirq`).
2. `ack_edge_ioapic_irq` (`1522-1531`) — `ioapic_edge_type.ack` via `do_IRQ()` on passed-through device edge GSI.
3. `startup_level_ioapic_irq` (`1547-1552`) — `ioapic_level_type.startup` via `pirq_guest_bind()` (`XEN_DOMCTL_bind_pt_irq` from PV64 stubdom / `EVTCHNOP_bind_pirq` on PCI legacy INTx GSI).
4. `io_apic_level_ack_pending` (`1573-1596`) — called by `mask_and_ack_level_ioapic_irq`, `end_level_ioapic_irq_old`, and `end_level_ioapic_irq_new` during `IRQ_MOVE_PENDING`.
5. `mask_and_ack_level_ioapic_irq` (`1598-1645`) — `ioapic_level_type.ack` (active default on x86 CPUs with directed EOI) via `do_IRQ()` on passed-through PCI INTx.
6. `end_level_ioapic_irq_old` (`1647-1666`) — `ioapic_level_type.end` (active default with directed EOI) via HVM driver-domain vIOAPIC/vPIC `hvm_dpci_eoi()`, `PHYSDEVOP_eoi`, stubdom `XEN_DOMCTL_unbind_pt_irq`, or withheld-EOI timer.
7. `end_level_ioapic_irq_new` (`1668-1714`) — `ioapic_level_type.end` (when `ioapic_ack_new` is active) via `ACKTYPE_EOI` / `flush_ready_eoi()` from the same driver-domain and stubdom paths.
8. `apic_pin_2_gsi_irq` (`2182-2193`) — reached by any unprivileged PV/HVM/PVH guest via `do_domctl(XEN_DOMCTL_gsi_permission)` -> `gsi_2_irq()` (`arch/x86/domctl.c:302`) before `xsm_irq_permission(XSM_PRIV)` (`:309`).

All 8 G-class functions were audited against items `a` to `l` of `XEN-FINDER.template.md` (`CHECKLIST.md`) and are `clean`.

## Leads (`FINDINGS.md`)

- `X44-0282-01` (`xen/arch/x86/io_apic.c:2204`, `code-note`, high confidence): `ioapic_guest_read()` passes an unchecked `reg` from PV dom0 `PHYSDEVOP_apic_read` into `io_apic_read()`, causing an OOB heap read in VT-d `apic_pin_2_ir_idx[apic][pin]` and AMD-Vi `ioapic_sbdf[idx].pin_2_idx[pin]` when `iommu_intremap` is enabled. Overlaps tracker `XV-017` (`V-017-01` / `X44-0156-03`).
- `X44-0282-02` (`xen/arch/x86/io_apic.c:2230`, `code-note`, high confidence): `ioapic_guest_write()` computes `pin = (reg - 0x10) >> 1` and `irq = apic_pin_2_gsi_irq(apic, pin)` without bounding `pin < nr_ioapic_entries[apic]` or `irq < nr_irqs_gsi`, causing OOB heap reads/writes on `irq_desc[]`, `irq_2_pin[]`, VT-d/AMD-Vi IRE pin tables, and `io_apic_pin_eoi[][]`, plus a NULL dereference on `desc->handler->enable`. Overlaps tracker `XV-017` (`V-017-02`).

## Model Record (from session transcript)

- Session model (`PI_PROVIDER` / `PI_MODEL` / `PI_REASONING_LEVEL`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Transcript assistant turns: 100% `ai-gateway/gemini/gemini-4-neon` (no refusal fallback occurred).
- Steps performed by `ai-gateway/gemini/gemini-4-neon`: source reading, reachability and class check, bug-class audit (`a`–`l`), duplicate and variant searches (`xenidx.py`, upstream git log, tracker grep), ledger generation and validation (`ledger_check.py`), and internal lane documentation (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `CHECKLIST.md`, `SUMMARY.md`, `STATUS`). No submitted code or public prose was written.
