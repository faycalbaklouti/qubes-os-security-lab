# Bug-Class Checklist — Chunk X44-0146 (`xen/arch/x86/irq.c:2976-3083`)

Scope note check (`scope.tsv` row for `r44` `xen/arch/x86/irq.c`, class `G`): `scope.tsv` notes `"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"`. For the two functions in chunk `X44-0146`, both `allocate_and_map_gsi_pirq()` (`:2977-3018`) and `allocate_and_map_msi_pirq()` (`:3020-3083`) are called from `physdev_map_pirq()` (`xen/arch/x86/physdev.c:120,126`) behind `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:112`, dummy XSM check `src->target == target || is_control_domain(src)` at `xen/include/xsm/dummy.h:93-100`). Any PV64 Linux stub domain (`src->target == d`, even for an HVM qube without PCI passthrough) reaches both functions via `do_physdev_op(PHYSDEVOP_map_pirq)` (`physdev.c:317,352`); driver domains (`sys-net`, `sys-usb`, `src->target == NULL`) and HVM/PVH qubes without a target domain do not pass `XSM_DM_PRIV`. The other callers are `vioapic_hwdom_map_gsi()` (`xen/arch/x86/hvm/vioapic.c:191`, `is_hardware_domain(d)` only) and `vpci_msi_enable()` (`xen/arch/x86/hvm/vmsi.c:914`, `has_vpci(d)` / `X86_EMU_VPCI`, permitted only for PVH hardware domain in `xen/arch/x86/domain.c:777-793`).

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound

- `allocate_and_map_gsi_pirq()` (`xen/arch/x86/irq.c:2977-3018`):
  - Checked `index` (`int`, from `map.index`): `:2981` checks `if ( index < 0 || index >= nr_irqs_gsi )` before converting `index` to `unsigned int` against `nr_irqs_gsi`. When `index == 0`, a non-hwdom caller gets `domain_pirq_to_irq(current->domain, 0) == 0` (`<= 0`) and returns `-EINVAL` at `:2997`; `hwdom` sets `irq = 0` (`:2992`), which `map_domain_pirq()` rejects at `irq <= 0` (`:2199`).
  - Checked `*pirq_p` (`int`, from `map.pirq`): `:3003` passes `*pirq_p` to `allocate_pirq()` (`:2931`, checks `pirq < 0`) and `:3010` passes `pirq` to `map_domain_pirq()` (`:2199`, checks `pirq < 0 || pirq >= d->nr_pirqs`). Neither caller nor callee rejects `*pirq_p == 0`, colliding with the `0` unmapped sentinel of `domain_irq_to_pirq()` (`xen/arch/x86/include/asm/irq.h:211-214`). Produced lead: `X44-0146-01`.
- `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3020-3083`):
  - Checked `index` and `irq` (`int`): for `MAP_PIRQ_TYPE_MSI`, `irq = index` (`:3032`); for `MAP_PIRQ_TYPE_MULTI_MSI`, `irq` remains `-1` (`:3023`), so `:3035-3036` always calls `create_irq(NUMA_NO_NODE, true)`. At `:3038`, `if ( irq < nr_irqs_gsi || irq >= nr_irqs )` promotes `int irq` to `unsigned int`; any negative `irq` (guest `index <= -2` or negative error from `create_irq()`) promotes to `>= 0x80000000U >= nr_irqs` and returns `-EINVAL` at `:3042`.
  - Checked `*pirq_p` (`int`): `:3057` and `:3064` accept `*pirq_p == 0`, colliding with the `0` / `-pirq` sentinel in `d->arch.irq_pirq` (`irq.c:2485,2930`). Produced lead: `X44-0146-01`.
  - Checked `msi->entry_nr` (`int`, from `map.entry_nr`) and contiguous `pirq` range for `MAP_PIRQ_TYPE_MULTI_MSI`: `:3030-3031` forces `msi->entry_nr = 1` only for `MAP_PIRQ_TYPE_MSI` when `!msi->table_base`. For `MAP_PIRQ_TYPE_MULTI_MSI`, `:3057` passes `&msi->entry_nr` to `allocate_pirq()`, which checks `*nr <= 0 || *nr > MAX_MSI_IRQS`, `!iommu_intremap`, power-of-2 rounding, and contiguous `pirq` bounds only when `pirq < 0` (`:2931,2941-2959`). When `*pirq_p >= 0`, `msi->entry_nr == 0` and `msi->entry_nr >= 2` (including `pirq + nr >= d->nr_pirqs`) bypass those checks. For `MAP_PIRQ_TYPE_MSI` with `msi->table_base != 0` (MSI-X), `__pci_enable_msix()` (`xen/arch/x86/msi.c:1070`) compares `int msi->entry_nr` (`xen/arch/x86/include/asm/msi.h:63`) against `unsigned int pdev->msix->nr_entries` (`asm/msi.h:215`), converting negative `entry_nr` to `unsigned int >= nr_entries` and returning `-EINVAL`. Produced lead: `X44-0146-03`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`

- Checked `xen/arch/x86/irq.c:2977-3083`: neither `allocate_and_map_gsi_pirq()` nor `allocate_and_map_msi_pirq()` indexes an array directly.
- In `allocate_and_map_gsi_pirq()`, `:2988` passes bounds-checked `index` to `domain_pirq_to_irq(current->domain, index)` -> `radix_tree_lookup(&d->pirq_tree, index)` (`xen/common/radix-tree.c:193-228`), which masks each level offset with `& RADIX_TREE_MAP_MASK`.
- In `allocate_and_map_msi_pirq()`, `:3064` passes `irq` in `[nr_irqs_gsi, nr_irqs)` to `map_domain_pirq()`, which acquires locks and walks `rangeset_contains_singleton(current->domain->irq_caps, irq)` (`irq.c:2196`) and `radix_tree_insert()` (`irq.c:2239`) before indexing `irq_to_desc(irq)` (`&irq_desc[irq]` at `irq.c:2245`). No leads produced.

## c. Guest memory read twice (double fetch) or unchecked guest handles

- Checked `xen/arch/x86/irq.c:2977-3083` and caller `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317-361`): neither function accesses guest memory directly. `do_physdev_op()` copies `physdev_map_pirq_t map` once to a hypervisor stack buffer via `copy_from_guest(&map, arg, 1)` (`physdev.c:322`), builds stack `struct msi_info msi` (`physdev.c:325-346`), passes pointers to those stack locals, and writes back once via `__copy_to_guest(arg, &map, 1)` (`physdev.c:358`). No leads produced.

## d. Locking: missing lock, wrong order, lock dropped while state reused, RCU, teardown races, UAF

- Checked `allocate_and_map_gsi_pirq()` (`:2988-3016`):
  - `:2988` reads `domain_pirq_to_irq(current->domain, index)` outside `current->domain->event_lock`. Both `radix_tree_node` (`xen/common/radix-tree.c:70-74`) and `struct pirq` (`xen/common/domain.c:2425-2430`) are freed via `call_rcu()`, preventing UAF during the hypercall, and `map_domain_pirq()` re-verifies `irq_access_permitted(current->domain, irq)` (`irq.c:2196`) while holding `write_lock(&d->event_lock)` (`:3002-3015`). Target `d` is held via `rcu_lock_domain_by_any_id()` (`physdev.c:347-354`).
- Checked `allocate_and_map_msi_pirq()` (`:3025-3080`):
  - `:3025` asserts `ASSERT_PDEV_LIST_IS_READ_LOCKED(d)`, satisfied by `read_lock(&d->pci_lock)` at `physdev.c:125-127` (and by `vmsi.c:933`). Lock hierarchy `d->pci_lock` -> `write_lock(&d->event_lock)` (`:3056-3069`) -> `desc->lock` (`irq.c:2275`) is consistent across `irq.c` and `physdev.c`.
  - `:3036` calls `create_irq(NUMA_NO_NODE, true)` (granting `irq_permit_access(current->domain, irq)` at `irq.c:305`) before `write_lock(&d->event_lock)` (`:3056`), and `:3077` calls `destroy_irq(irq)` after `write_unlock(&d->event_lock)` (`:3069`). On a multi-vCPU caller, a concurrent `MAP_PIRQ_TYPE_MSI` call passing `index = irq` between `create_irq()` and `destroy_irq()` can map `irq` to a live `msi_desc` and `pirq` before the failing call runs `destroy_irq(irq)` and resets `desc->msi_desc = NULL` and `desc->arch.used = IRQ_UNUSED`. Produced lead: `X44-0146-04`.

## e. Reference counts and resource lifetimes on every error path

- Checked domain RCU locks and IRQ capability/descriptor lifetimes across `allocate_and_map_gsi_pirq()` (`:2977-3018`) and `allocate_and_map_msi_pirq()` (`:3020-3083`):
  - Domain RCU lock is balanced in `do_physdev_op()` (`physdev.c:347,354`) and `destroy_irq()` (`irq.c:327,338`).
  - In `allocate_and_map_msi_pirq()`, `create_irq(NUMA_NO_NODE, true)` (`:3036`) allocates a global `irq_desc` (`IRQ_RESERVED`), an x86 CPU interrupt vector, and `irq_permit_access(current->domain, irq)`. Cleanup at `:3070-3080` runs `destroy_irq(irq)` only `if ( ret )`. When `*pirq_p` names an already-mapped `pirq` of `d` (`old_irq > 0 && old_irq != irq`), `map_domain_pirq()` returns `0` without mapping `irq` (`irq.c:2209-2216`), so `ret == 0` skips `destroy_irq(irq)` and leaks the host IRQ, vector, and `irq_caps` grant across domain destruction. Produced lead: `X44-0146-02`.

## f. Error paths that leave state half-updated

- Checked `:3003-3016` and `:3056-3080`:
  - `*pirq_p` is written only when `!ret` (`:3011-3012`, `:3065-3066`).
  - When `*pirq_p < 0`, `allocate_pirq()` -> `get_free_pirq[s]()` calls `pirq_get_info(d, i)` (`irq.c:2148,2155,2171`), leaving a zeroed `struct pirq` (`arch.irq == 0`, `emuirq == IRQ_UNBOUND`) in `d->pirq_tree` if `map_domain_pirq()` subsequently fails; `is_free_pirq()` (`:2130-2135`) still treats that node as free for reuse and `domain_destroy()` frees `d->pirq_tree` (`xen/common/domain.c:1111,1534`).
  - Early `return 0` in `map_domain_pirq()` (`irq.c:2209-2216`) leaves the newly created `irq` in `allocate_and_map_msi_pirq()` unattached to `d` without calling `destroy_irq(irq)`. Produced lead: `X44-0146-02`.
  - Forced unbind of `*pirq_p == 0` leaves `d->arch.irq_pirq[irq]` with `radix_tree_int_to_ptr(-0)` (`0`), indistinguishable from an unmapped entry, allowing premature reuse and subsequent deletion of a live `irq_pirq` slot. Produced lead: `X44-0146-01`.

## g. Hypercall continuations and preemption

- Checked `:2977-3083` and callees `allocate_pirq()`, `get_free_pirq[s]()`, `create_irq()`, `map_domain_pirq()`, `destroy_irq()`: no hypercall continuations; loops are bounded by `nr_irqs` / `d->nr_pirqs` (`nr_static_irqs + extra_domU_irqs` for DomU, `xen/common/domain.c:1025`) and `MAX_MSI_IRQS` (32, `irq.c:2181`). No leads produced.

## h. Checks that exist only as `ASSERT()`, and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()` or `panic()` paths

- Checked `ASSERT_PDEV_LIST_IS_READ_LOCKED(d)` (`:3025`): `d->pci_lock` is held at both callers (`physdev.c:125`, `vmsi.c:933`).
- Checked `ASSERT_UNREACHABLE()` (`:3049`): `switch ( type )` default arm is unreachable from both callers (`physdev.c:123-127`, `vmsi.c:915-916`) and followed by `return -EINVAL;` (`:3050`).
- Checked downstream hypervisor crash sites reachable from inputs accepted in `X44-0146`:
  - `*pirq_p == 0` accepted at `:3003` and `:3057` leads to `clear_domain_irq_pirq()` passing `radix_tree_lookup_slot(&d->arch.irq_pirq, irq) == NULL` into `radix_tree_replace_slot()` (`*pslot` NULL dereference at `xen/include/xen/radix-tree.h:161`). Produced lead: `X44-0146-01`.
  - `*pirq_p >= 0` for `MAP_PIRQ_TYPE_MULTI_MSI` at `:3057` with `msi->entry_nr == 0` reaches `alloc_msi_entry(0)` -> `ZERO_BLOCK_PTR` (`0xBAD0BAD0BAD0BAD0UL`) `#GP` dereference in `xen/arch/x86/msi.c:487,635`; with `msi->entry_nr >= 2` overlapping an existing mapped `pirq + nr`, unmapping hits `BUG_ON(irq != domain_pirq_to_irq(d, pirq + i))` or `BUG_ON(desc->msi_desc != msi_desc + i)` at `irq.c:2475-2476`. Produced lead: `X44-0146-03`.

## i. Data copied to a guest that wasn't fully initialised

- Checked `:3011-3012`, `:3065-3066`, and caller `do_physdev_op()` (`physdev.c:318-360`): `map` is fully initialized from the guest buffer via `copy_from_guest(&map, arg, 1)` before `physdev_map_pirq()` mutates `map.index`, `map.pirq`, and (for `MULTI_MSI`) `map.entry_nr`, and copies `map` back. No uninitialized hypervisor stack bytes are copied out. No leads produced.

## j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs

- Checked `compat_physdev_op()` (`xen/arch/x86/x86_64/physdev.c:41,84`): `physdev_map_pirq_compat_t` matches `struct physdev_map_pirq` field-for-field and calls the shared `physdev_map_pirq()`; Qubes `xen/.config` has `# CONFIG_PV32 is not set` and `CONFIG_COMPAT=y`.
- Checked PV vs HVM vs PVH paths in `physdev_map_pirq()` (`physdev.c:100-115`): self-targeting HVM/PVH guests either have `!has_pirq(d)` (failing `XSM_DM_PRIV`) or take `physdev_hvm_map_pirq()` (`physdev.c:109`) and never enter `X44-0146`; PV64 stub domains (`src->target == d`) enter `X44-0146`.
- Checked concurrent vCPU execution in `allocate_and_map_msi_pirq()` (`:3036,3069-3078`): unlocked `create_irq()` / `destroy_irq()` window allows another vCPU of a multi-vCPU caller to bind `index = irq` before `destroy_irq(irq)` runs. Produced lead: `X44-0146-04`.

## k. XSM checks for stub domains and driver domains

- Checked `physdev_map_pirq()` (`physdev.c:112`, `xsm_map_domain_pirq(XSM_DM_PRIV, d)`) and `map_domain_pirq()` (`irq.c:2196` `irq_access_permitted(current->domain, irq)`, `irq.c:2218` `xsm_map_domain_irq(XSM_HOOK, d, irq, data)`, `irq.c:2260` `pci_get_pdev(d, msi->sbdf)`):
  - Driver domains (`sys-net`, `sys-usb`) have `target == NULL` and are rejected by `xsm_map_domain_pirq(XSM_DM_PRIV, d)` before reaching `X44-0146`.
  - PV64 stub domains (`src->target == d`) are intentionally authorized by `XSM_DM_PRIV` only for their single target HVM domain `d`. However, in `allocate_and_map_msi_pirq()`, `create_irq(NUMA_NO_NODE, true)` (`:3036`) allocates from the host-global IRQ/vector pool before checking whether `d` owns any PCI device or whether `*pirq_p` is free, enabling any stub domain to leak global host IRQs via `map_domain_pirq()`'s `old_irq > 0` early return (`irq.c:2209-2216`). Produced lead: `X44-0146-02`.

## l. Chunk's XSA history (`xsa-history.tsv` for `xen/arch/x86/irq.c`)

- Checked all 9 XSAs touching `xen/arch/x86/irq.c` (`XSA-36`, `XSA-46`, `XSA-83`, `XSA-221`, `XSA-237`, `XSA-343`, `XSA-356`, `XSA-360`, `XSA-458`):
  - `XSA-46` (`545607eb3cfe`, guest IRQ permission/IRQ0/error-path cleanup): disallowed IRQ 0 (`irq <= 0` at `irq.c:2199`) and added `create_irq()`/`destroy_irq()` caller permission grant/revocation, but left `pirq == 0` accepted (`X44-0146-01`), did not destroy the newly created `irq` when `map_domain_pirq()` returns `0` on `old_irq > 0 && old_irq != irq` (`X44-0146-02`), and left `create_irq()`/`destroy_irq()` unlocked against concurrent explicit-`index` mapping (`X44-0146-04`).
  - `XSA-237` (`3308374b1be7`, `pci_get_pdev(d, msi->sbdf)` ownership check in `map_domain_pirq()` at `irq.c:2260`): `old_irq > 0` returns `0` at `irq.c:2215` before reaching `pci_get_pdev()` at `:2260`, allowing a stub domain without any passed-through PCI device on `d` to leak `create_irq()` descriptors using pre-mapped ISA `pirq = 2` (`X44-0146-02`).
  - `XSA-458` (`57338346f29c`, `MAP_PIRQ_TYPE_MULTI_MSI` loop rollback in `map_domain_pirq()`): `allocate_and_map_msi_pirq()` (`:3057`) still relies on `allocate_pirq()`, which skips `MAP_PIRQ_TYPE_MULTI_MSI` validation when `*pirq_p >= 0` (`X44-0146-03`).
  - `XSA-36`, `XSA-83`, `XSA-221`, `XSA-343`, `XSA-356`, `XSA-360`: fixed unrelated mechanisms elsewhere in `irq.c`; no variant found in `:2976-3083`.
