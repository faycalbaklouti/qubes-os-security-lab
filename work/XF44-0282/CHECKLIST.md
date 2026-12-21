# Bug-Class Checklist for X44-0282 (`xen/arch/x86/io_apic.c:1477-2542`)

Applied items `a` to `l` from METHOD step 4 of `XEN-FINDER.template.md` to all **8 functions moved from `D0` to `G`** (`startup_edge_ioapic_irq`, `ack_edge_ioapic_irq`, `startup_level_ioapic_irq`, `io_apic_level_ack_pending`, `mask_and_ack_level_ioapic_irq`, `end_level_ioapic_irq_old`, `end_level_ioapic_irq_new`, `apic_pin_2_gsi_irq`), and checked memory safety across all remaining 23 `D0`/`BOOT` functions.

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing upper bound)**:
  - **G-class functions**: Checked all array indices and shifts.
    - `startup_edge_ioapic_irq` (`:1500-1515`): `desc->irq < nr_irqs_gsi`; `platform_legacy_irq(desc->irq)` restricts 8259A `1 << irq` shift to `< 16`.
    - `io_apic_level_ack_pending` (`:1573-1596`): `irq < nr_irqs_gsi < PIN_MAP_SIZE`; `entry->pin == -1` skipped; valid `entry->apic < nr_ioapics` and `entry->pin < nr_ioapic_entries[apic]`.
    - `mask_and_ack_level_ioapic_irq` (`:1598-1645`) and `end_level_ioapic_irq_new` (`:1668-1714`): `apic_tmr_read()` receives assigned GSI vector in `[FIRST_LEGACY_VECTOR..LAST_HIPRIORITY_VECTOR]` (`< 256`).
    - `apic_pin_2_gsi_irq` (`:2182-2193`): on the G-class `gsi_2_irq` path (`:997-1014`), `gsi <= highest_gsi()` and `mp_find_ioapic(gsi)` bound `0 <= ioapic < nr_ioapics` and `0 <= pin <= gsi_end - gsi_base`; `find_irq_entry` loops `0..mp_irq_entries-1` (`<= MAX_IRQ_SOURCES`).
  - **D0-only functions**: Found **two clear memory-safety bugs** (`code-note` leads):
    - `ioapic_guest_read()` (`:2195-2208`): missing upper-bound check on `reg` before `io_apic_read(apic, reg)` causes an OOB heap read in VT-d `apic_pin_2_ir_idx[apic][pin]` and AMD-Vi `ioapic_sbdf[idx].pin_2_idx[pin]` (`LEAD X44-0282-01`).
    - `ioapic_guest_write()` (`:2216-2352`): missing upper-bound check on `pin = (reg - 0x10) >> 1` and `irq = apic_pin_2_gsi_irq(apic, pin)` causes OOB reads/writes on `irq_desc[]`, `irq_2_pin[]`, VT-d/AMD-Vi IRE pin arrays, and `io_apic_pin_eoi[][]`, plus NULL deref on `desc->handler->enable` (`LEAD X44-0282-02`).
  - All other D0/BOOT functions (`ioapic_pm_state_alloc`, `ioapic_suspend`, `ioapic_resume`, `io_apic_set_pci_routing`, `dump_ioapic_irq_info`, `ioapic_init_mappings`, `ioapic_init`, `arch_hwdom_irqs`) were verified to have bounded loops and allocations.

- **b. Speculative array indexing (`array_index_nospec` / `evaluate_nospec`)**:
  - In the 7 `ioapic_*_type` handlers, `desc->irq` is hypervisor-resolved via radix-tree / `vector_irq` lookup, not a raw guest array index.
  - In `apic_pin_2_gsi_irq` (reached via `XEN_DOMCTL_gsi_permission` -> `gsi_2_irq`), `mp_find_ioapic(gsi)` returns loop index `i < nr_ioapics`, and `pin` is compared against `mp_irqs[i].mpc_dstirq` rather than used as an array index. No missing `array_index_nospec` in chunk `X44-0282`.

- **c. Guest memory reads / double fetch / unchecked guest handles**:
  - No function in `xen/arch/x86/io_apic.c:1477-2542` touches guest memory or guest handles (`copy_from_guest` / `copy_to_guest` occur in callers `physdev.c` and `domctl.c` into stack structs).

- **d. Locking, lock ordering, RCU, teardown races, UAF**:
  - Verified all callers of `ioapic_edge_type` / `ioapic_level_type` hooks hold `desc->lock` with local IRQs disabled (`irq.c:1220,1444,1453,1503,1641,1891,2040`).
  - Verified lock ordering across `xen/arch/x86/`: `desc->lock` -> `ioapic_lock` -> `vector_lock` (leaf) and `ioapic_lock` -> `i8259A_lock` (leaf in `i8259.c`). No inversions in `io_apic.c`.
  - Verified `spin_lock(&ioapic_lock)` without `irqsave` in `mask_and_ack_level_ioapic_irq` (`:1640`) and `end_level_ioapic_irq_new` (`:1706`) runs exclusively with local IRQs disabled.
  - Verified `io_apic_level_ack_pending` (`:1578,1589,1593`) releases `ioapic_lock` on every return path.
  - Verified `__pirq_guest_unbind()` (`irq.c:1827-1835`) synchronously flushes pending EOIs (`wait=1`) before clearing `desc->action`.
  - Noted in `LEAD X44-0282-02` that dom0-only `ioapic_guest_write()` mutates `desc` fields without `desc->lock` and calls `add_pin_to_irq()` without `ioapic_lock`.

- **e. Reference counts**:
  - None of the 31 functions acquire or release domain, page, or grant reference counts.

- **f. Error paths leaving half-updated state**:
  - None of the 8 G-class functions allocate resources or return mid-operation errors.
  - Noted as secondary hygiene in `LEAD X44-0282-02` that dom0-only `ioapic_guest_write()` does not undo `add_pin_to_irq()`/`assign_irq_vector()` if `map_domain_pirq()` fails (`:2315`).

- **g. Hypercall continuations and preemption**:
  - All 8 G-class functions perform O(1) or tiny `irq_2_pin` / `mp_irqs` (`<= MAX_IRQ_SOURCES = 256`) loops with no unbounded work. `desc_guest_eoi()` (`irq.c:1514`) checks `test_and_clear_bool(pirq->masked)` so a guest cannot repeatedly invoke `end_level_ioapic_irq_*` without real hardware IRQs.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`**:
  - None of the 8 G-class functions contain `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
  - `check_timer()` (`:1984`, `__init`) and `ioapic_pm_state_alloc()` (`:2007`, `__init`) contain boot-only `panic()` / `BUG_ON()`.
  - `ioapic_guest_write()` (`:2296`, D0-only) calls `add_pin_to_irq()` which has `BUG_ON((entry->apic == apic) && (entry->pin == pin))` (`:144,148`) and `panic()` on `irq_2_pin` exhaustion (`:152`).

- **i. Uninitialized data copied to guest**:
  - None of the 8 G-class functions copy structs to guests. `ioapic_guest_read()` writes `*pval` before returning 0 (D0-only).

- **j. 32-bit compat translation, PV vs HVM vs PVH differences, cross-vCPU state**:
  - `PHYSDEVOP_apic_read` / `PHYSDEVOP_apic_write` are rejected by `hvm_physdev_op()` (PV only; `CONFIG_PV32` is off under Qubes defaults).
  - `PHYSDEVOP_eoi` is reachable from both PV and HVM (`has_pirq`); `hvm_dpci_eoi` is HVM-specific; both converge on `pirq_guest_eoi()` -> `desc_guest_eoi()` under `desc->lock`.
  - `XEN_DOMCTL_gsi_permission` is reachable from PV64, HVM64, HVM32, and PVH alike (all pass a `u32 gsi` to `gsi_2_irq` -> `apic_pin_2_gsi_irq`).

- **k. XSM checks for stub domains and driver domains**:
  - Verified `xsm_apic(XSM_PRIV)`, `xsm_resource_setup_gsi(XSM_PRIV)`, `xsm_platform_op(XSM_PRIV)`, and `xsm_sysctl(XSM_PRIV)` restrict `ioapic_guest_read`, `ioapic_guest_write`, `io_apic_set_pci_routing`, `ioapic_suspend`, `ioapic_resume`, and `dump_ioapic_irq_info` to dom0 under the dummy XSM policy (`CONFIG_XSM` off).
  - Verified `xsm_bind_pt_irq(XSM_DM_PRIV)` and `xsm_unbind_pt_irq(XSM_DM_PRIV)` plus `libxl_pci.c:1405` (`xc_domain_irq_permission`) allow a PV64 stub domain to reach `startup_*_ioapic_irq` and `end_level_ioapic_irq_*` for its target domain's passed-through PCI legacy INTx GSI (justifying D0 -> G).
  - Identified pre-XSM call in `arch/x86/domctl.c:302` (`XEN_DOMCTL_gsi_permission` calls `gsi_2_irq()` -> `apic_pin_2_gsi_irq()` before `xsm_irq_permission(XSM_PRIV)` at `:309`, justifying D0 -> G for `apic_pin_2_gsi_irq`; defect itself is outside chunk `X44-0282`).

- **l. XSA history**:
  - `xsa-history.tsv` lists no XSAs touching `xen/arch/x86/io_apic.c`.
