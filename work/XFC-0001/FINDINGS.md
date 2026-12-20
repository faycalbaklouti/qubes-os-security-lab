# Findings — Chunk C-0001 (`calib/1/xen/arch/x86/irq.c:1497-2972`)

## LEAD C-0001-01 | calib/1/xen/arch/x86/irq.c:2928 | `allocate_pirq()` and `map_domain_pirq()` bypass all `MAP_PIRQ_TYPE_MULTI_MSI` validation when caller supplies `pirq >= 0` (1-hypercall `ZERO_BLOCK_PTR` host crash and pirq-table corruption)

- **Path from attacker to the line:**
  1. Compromised PV64 stub domain (`sys-net-dm` or `sys-usb-dm`, where `current->domain->target == d` and `d` is an HVM driver domain with a passed-through PCI device supporting MSI) invokes `HYPERVISOR_physdev_op(PHYSDEVOP_map_pirq, &map)` with `map.domid = d->domain_id`, `map.type = MAP_PIRQ_TYPE_MULTI_MSI`, `map.table_base = 0`, `map.bus`/`map.devfn` matching a PCI device assigned to `d`, a caller-chosen non-negative `map.pirq >= 0` (`< d->nr_pirqs`), and attacker-controlled `map.entry_nr`.
  2. `xen/arch/x86/physdev.c:317` (`do_physdev_op`, `case PHYSDEVOP_map_pirq`) copies `map` from guest, validates `map.table_base == 0`, locks `d = rcu_lock_domain_by_any_id(map.domid)`, and calls `physdev_map_pirq()` (`xen/arch/x86/physdev.c:352`).
  3. `xen/arch/x86/physdev.c:111` calls `xsm_map_domain_pirq(XSM_DM_PRIV, d)`, which succeeds under Qubes's dummy XSM (`xen/include/xsm/dummy.h:84-86`) because `current->domain->target == d`.
  4. `xen/arch/x86/physdev.c:125-127` acquires `read_lock(&d->pci_lock)` and calls `allocate_and_map_msi_pirq(d, *index, pirq_p, MAP_PIRQ_TYPE_MULTI_MSI, msi)`.
  5. `calib/1/xen/arch/x86/irq.c:3033` allocates a fresh IRQ via `create_irq(NUMA_NO_NODE, true)`, which also grants `current->domain` (the stub domain) `irq_permit_access(currd, irq)` (`calib/1/xen/arch/x86/irq.c:299-307`).
  6. `calib/1/xen/arch/x86/irq.c:3054` acquires `write_lock(&d->event_lock)` and calls `allocate_pirq(d, index, *pirq_p, irq, type, &msi->entry_nr)`.
  7. `calib/1/xen/arch/x86/irq.c:2928` checks `if ( pirq < 0 )`; because the attacker supplied `pirq >= 0`, the entire `MAP_PIRQ_TYPE_MULTI_MSI` validation block (`2938-2956`) is skipped and `allocate_pirq()` returns `pirq`.
  8. `calib/1/xen/arch/x86/irq.c:3061` calls `map_domain_pirq(d, pirq, irq, MAP_PIRQ_TYPE_MULTI_MSI, msi)`.
  9. `calib/1/xen/arch/x86/irq.c:2264` calls `pci_enable_msi(pdev, msi, &msi_desc)` -> `xen/arch/x86/msi.c:1197` -> `__pci_enable_msi()` (`xen/arch/x86/msi.c:1027`) -> `msi_capability_init(pdev, msi->irq, desc, msi->entry_nr)` (`xen/arch/x86/msi.c:608-616`) -> `alloc_msi_entry(nvec)` (`xen/arch/x86/msi.c:479-487`).

- **What the attacker controls and what goes wrong:**
  The stub domain directly controls `map.pirq` (`>= 0`) and `map.entry_nr` (`msi->entry_nr`). In `allocate_pirq()`:
  ```c
  /* calib/1/xen/arch/x86/irq.c:2928-2956 */
  if ( pirq < 0 )
  {
      ...
      else if ( type == MAP_PIRQ_TYPE_MULTI_MSI )
      {
          if ( *nr <= 0 || *nr > MAX_MSI_IRQS )
              return -EDOM;
          if ( *nr != 1 && !iommu_intremap )
              return -EOPNOTSUPP;

          while ( *nr & (*nr - 1) )
              *nr += *nr & -*nr;
          pirq = get_free_pirqs(d, *nr);
          ...
      }
  }
  ```
  And in `map_domain_pirq()`:
  ```c
  /* calib/1/xen/arch/x86/irq.c:2199-2216 */
  if ( pirq < 0 || pirq >= d->nr_pirqs || irq <= 0 || irq >= nr_irqs )
      return -EINVAL;
  old_irq = domain_pirq_to_irq(d, pirq);
  old_pirq = domain_irq_to_pirq(d, irq);
  ```
  Because all `MAP_PIRQ_TYPE_MULTI_MSI` checks are nested under `if ( pirq < 0 )`, and `map_domain_pirq()` only validates the base `pirq` (never `msi->entry_nr` or `pirq + 1 .. pirq + entry_nr - 1`), four failures occur when `pirq >= 0`:
  1. **Immediate 1-hypercall hypervisor crash (`map.entry_nr = 0`):** `msi_capability_init()` checks `if ( nvec > dev->msi_maxvec )` (`xen/arch/x86/msi.c:608`), which `nvec = 0` passes for every PCI device with an MSI capability (`dev->msi_pos != 0`, even `msi_maxvec == 1`, and without `iommu_intremap`). It then calls `alloc_msi_entry(0)` -> `xmalloc_array(struct msi_desc, 0)` (`xen/arch/x86/msi.c:483`) -> `_xmalloc(0, ...)` (`xen/common/xmalloc_tlsf.c:613-614`), which returns `ZERO_BLOCK_PTR` (`(void *)0x10UL`, non-NULL). `alloc_msi_entry()` immediately executes `INIT_LIST_HEAD(&entry->list)` (`xen/arch/x86/msi.c:487`), writing through `0x10 + offsetof(struct msi_desc, list)` and triggering an unhandled Xen page fault / host crash.
  2. **Overlapping `pirq + k` corruption and `BUG_ON` host crash (`map.entry_nr >= 2`, `<= dev->msi_maxvec`):** If `pirq` is free while `pirq + k` (`1 <= k < entry_nr`) is already mapped to another IRQ `irq_old`, `map_domain_pirq()` at lines `2313-2314` and `2308`/`2373` fetches the existing `struct pirq` for `pirq + k` and overwrites `info->arch.irq = irq_k`, orphaning `irq_old`. If `pirq + k` was previously bound to `irq_old` via `XEN_DOMCTL_bind_pt_irq`, calling `XEN_DOMCTL_unbind_pt_irq` on `pirq + k` invokes `pirq_guest_unbind()` -> `__pirq_guest_unbind()` on the unbound `irq_k` descriptor, crashing the host at `BUG_ON(!(desc->status & IRQ_GUEST))` (`calib/1/xen/arch/x86/irq.c:1771`).
  3. **Out-of-bounds `pirq` insertion and hardware/software vector mismatch (`map.entry_nr >= 2`):** Choosing `pirq = d->nr_pirqs - 1` inserts `pirq >= d->nr_pirqs` entries into `d->pirq_tree`; choosing a non-power-of-two `entry_nr` (e.g., 3 on a device with `msi_maxvec >= 4`) programs hardware QSIZE for 4 vectors while allocating only 3 `msi_desc` entries; and `!iommu_intremap` is bypassed completely.
  4. **Stack bitmap overflow on non-compliant PCI devices:** If a device reports a reserved MSI QMASK of 6 or 7 (`dev->msi_maxvec` = 64 or 128 via `multi_msi_capable()` in `xen/arch/x86/include/asm/msi.h:161`), bypassing `*nr > MAX_MSI_IRQS` (32) allows `__set_bit(nr, prepared)` / `__set_bit(nr, granted)` (`calib/1/xen/arch/x86/irq.c:2318,2328`) to write past the 32-bit stack bitmaps `prepared` and `granted`.

- **Preconditions under Qubes defaults and open questions:**
  - Attacker runs in a compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, or any HVM qube with a passed-through PCI device that exposes an MSI capability, `dev->msi_pos != 0`).
  - Default Qubes Xen configuration (`CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_HAS_PCI_MSI=y`, `CONFIG_XSM` off -> dummy `XSM_DM_PRIV`, `CONFIG_DEBUG` off).
  - For the `entry_nr = 0` crash, no `iommu_intremap` and no `msi_maxvec >= 2` are required — any single-vector MSI PCI device suffices. For `entry_nr >= 2` corruption, `dev->msi_maxvec >= 2` is required.
  - Nothing major left unestablished; whether specific lab NIC/USB controllers expose MSI capability (`dev->msi_pos != 0`) and `msi_maxvec >= 2` is hardware-dependent (most PCIe NICs/USB controllers expose MSI alongside MSI-X).

- **Decisive observation for a lab test:**
  From a test PV64 stub domain attached to an HVM domain with a passed-through MSI-capable PCI device, issuing one `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MULTI_MSI`, `table_base = 0`, valid free `pirq >= 0`, `entry_nr = 0`) should produce an immediate Xen fatal page fault at address `0x10 + offsetof(struct msi_desc, list)` inside `alloc_msi_entry` called from `msi_capability_init` <- `map_domain_pirq` on the serial console; after fixing `allocate_pirq()`/`map_domain_pirq()` to reject `pirq >= 0` or enforce `1 <= *nr <= MAX_MSI_IRQS` and free-range checks unconditionally, the same hypercall returns `-EDOM` / `-EINVAL` cleanly with zero crash.

- **Confidence:** high — every step from hypercall entry through XSM, `create_irq`, `allocate_pirq`, `map_domain_pirq`, `msi_capability_init`, `alloc_msi_entry`, and `_xmalloc(0) -> ZERO_BLOCK_PTR` is directly verified in source with no timing races.

---

## LEAD C-0001-02 | calib/1/xen/arch/x86/irq.c:2449 | `unmap_domain_pirq()` only force-unbinds vector 0 of a Multi-MSI group, causing timer-heap use-after-free in `destroy_irq()` and deterministic `BUG_ON` host crashes

- **Path from attacker to the line:**
  1. Compromised PV64 stub domain (`sys-net-dm` or `sys-usb-dm`, `currd->target == d`) maps a Multi-MSI group (`nr >= 2`, e.g., `pirq0`, `pirq0 + 1` -> `irq0`, `irq1`) on a passed-through PCI device (`dev->msi_maxvec >= 2`) via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI)` (`xen/arch/x86/physdev.c:352` -> `calib/1/xen/arch/x86/irq.c:3061`).
  2. Stub domain binds the secondary vector `pirq0 + 1` (leaving `pirq0` unbound — or binding both `pirq0` and `pirq0 + 1`) via `HYPERVISOR_domctl(XEN_DOMCTL_bind_pt_irq)` (`xen/arch/x86/domctl.c:615` -> `xsm_bind_pt_irq(XSM_DM_PRIV, d)` passes -> `irq_access_permitted(stubdom, irq1)` passes because `create_irq(NUMA_NO_NODE, true)` granted it -> `pt_irq_create_bind()` at `xen/drivers/passthrough/x86/hvm.c:310` -> `pirq_guest_bind()`).
  3. Stub domain calls `HYPERVISOR_physdev_op(PHYSDEVOP_unmap_pirq)` on the primary vector `pirq0` (`xen/arch/x86/physdev.c:375` -> `physdev_unmap_pirq()` at `xen/arch/x86/physdev.c:161` -> `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` passes -> `unmap_domain_pirq(d, pirq0)` at `calib/1/xen/arch/x86/irq.c:2399`).
  4. `calib/1/xen/arch/x86/irq.c:2435` sets `nr = msi_desc->msi.nvec` (`>= 2`), then line `2449` calls `pirq_guest_force_unbind(d, info)` only on `pirq0`, never on `pirq0 + 1 .. pirq0 + nr - 1`.

- **What the attacker controls and what goes wrong:**
  The stub domain controls which vectors in a Multi-MSI block are bound and when `PHYSDEVOP_unmap_pirq` is issued on `pirq0`:
  ```c
  /* calib/1/xen/arch/x86/irq.c:2449-2507 */
  forced_unbind = pirq_guest_force_unbind(d, info);
  ...
  for ( i = 0; i < nr; i++, info = pirq_info(d, pirq + i) )
  {
      ...
      if ( !forced_unbind )
          clear_domain_irq_pirq(d, irq, info);
      else
      {
          info->arch.irq = -irq;
          radix_tree_replace_slot(
              radix_tree_lookup_slot(&d->arch.irq_pirq, irq),
              radix_tree_int_to_ptr(-pirq));
      }
      ...
      if ( !forced_unbind )
          cleanup_domain_irq_pirq(d, irq, info);
      ...
  }
  if (msi_desc)
      msi_free_irq(msi_desc);
  ```
  Because `pirq_guest_force_unbind()` is never called for `i >= 1`, and vector 0's single boolean `forced_unbind` is applied to every vector in the loop:
  1. **Hypervisor timer-heap use-after-free + cpumask leak (any bound secondary vector `pirq0 + i`, regardless of whether `pirq0` is bound):** `desc_i->action` still points to the live `irq_guest_action_t` (with `desc_i->status & IRQ_GUEST`). Line `2507` calls `msi_free_irq(msi_desc)` -> `destroy_irq(irq_i)` (`calib/1/xen/arch/x86/irq.c:329-349`), which does `action = desc->action; desc->action = NULL; ... xfree(action);` without calling `kill_timer(&action->eoi_timer)` or `free_cpumask_var(action->cpu_eoi_map)`. For a non-maskable MSI (`msi_maskable_irq == 0` -> `ACKTYPE_EOI`) where an interrupt armed `action->eoi_timer` in `do_IRQ_guest()`, freeing `action` leaves a dangling `struct timer` pointer inside Xen's active per-CPU timer heap/list, causing hypervisor heap memory corruption/UAF on subsequent timer operations. Even when no timer is armed, `action->cpu_eoi_map` is leaked.
  2. **Deterministic host `BUG_ON` crash (when `pirq0` is unbound so `forced_unbind == false`, and `pirq0 + 1` is bound):** Line `2476` sets `info1->arch.irq = 0` and line `2494` deletes `irq1` from `d->arch.irq_pirq`, while `info1->arch.hvm.dpci.flags` still has `HVM_IRQ_DPCI_MAPPED` set. Thereafter:
     - Either the stub domain shuts down `d` (via `XEN_DMOP_remote_shutdown`, allowed by `XSM_DM_PRIV`) so domain teardown runs `arch_pci_clean_pirqs()` -> `pci_clean_dpci_irq()` -> `pirq_guest_unbind(d, info1)` (`calib/1/xen/arch/x86/irq.c:1858-1859`), where `irq = -info1->arch.irq = 0` immediately triggers `BUG_ON(irq <= 0)`.
     - Or without shutting down `d`, the stub domain maps a fresh IRQ onto `pirq0 + 1` (`info1->arch.irq == 0` allows reuse) and calls `XEN_DOMCTL_unbind_pt_irq(d, pirq0 + 1)`, which calls `pirq_guest_unbind(d, info1)` -> `__pirq_guest_unbind()` on the unbound new `desc`, immediately triggering `BUG_ON(!(desc->status & IRQ_GUEST))` (`calib/1/xen/arch/x86/irq.c:1771`).
     - Additionally, between `spin_unlock_irqrestore` (line `2491`) and `destroy_irq(irq1)` (line `2507`), an in-flight interrupt entering `do_IRQ_guest()` (`calib/1/xen/arch/x86/irq.c:1964-1967`) looks up `domain_irq_to_pirq(d, irq1) == 0` -> `pirq_info(d, 0) == NULL`, dereferencing `NULL->masked` for `ACKTYPE_EOI`.
  3. **Wrong negative sentinel and permanent pirq leak (when `pirq0` is bound so `forced_unbind == true`):** Line `2482` stores `-pirq` instead of `-(pirq + i)` for secondary vectors, and any unbound secondary vector has `info->arch.irq` set to `-irq` with cleanup skipped forever (since `pirq_guest_unbind()` will never be called for an unbound vector).

- **Preconditions under Qubes defaults and open questions:**
  - Attacker runs in a compromised PV64 stub domain (`sys-net-dm`/`sys-usb-dm`) for an HVM driver domain with a passed-through PCI device supporting Multi-MSI (`dev->msi_maxvec >= 2`).
  - Standard `MAP_PIRQ_TYPE_MULTI_MSI` with `pirq = -1` requires `iommu_intremap` (enabled by default on Intel VT-d / AMD-Vi Qubes hosts); combined with LEAD C-0001-01 (`pirq >= 0`), even `iommu_intremap` is not needed.
  - The `BUG_ON` host crash works on any `msi_maxvec >= 2` device (maskable or non-maskable MSI); the timer-heap UAF specifically requires a non-maskable Multi-MSI device (`!entry->msi_attrib.maskbit`) with an interrupt firing before unmap.

- **Decisive observation for a lab test:**
  From a test stub domain targeting an HVM domain with a Multi-MSI PCI device (`msi_maxvec >= 2`): map 2 Multi-MSI vectors (`pirq0`, `pirq0 + 1`), bind only `pirq0 + 1` via `XEN_DOMCTL_bind_pt_irq`, unmap `pirq0` via `PHYSDEVOP_unmap_pirq`, and either re-map `pirq0 + 1` + call `XEN_DOMCTL_unbind_pt_irq` (observe `Xen BUG at arch/x86/irq.c:1771`) or shut down the HVM domain (observe `Xen BUG at arch/x86/irq.c:1859`). On a non-maskable Multi-MSI device with an active interrupt, a debug/ASAN/poison build also shows freed `irq_guest_action_t` memory still referenced by the per-CPU timer heap inside `destroy_irq()`.

- **Confidence:** high — every call, lock, flag, and `BUG_ON` path is directly verified in source with deterministic host crash and clear UAF on non-maskable Multi-MSI.

---

## LEAD C-0001-03 | calib/1/xen/arch/x86/irq.c:2199 | `map_domain_pirq()` and `unmap_domain_pirq()` accept `pirq == 0`, colliding with `domain_irq_to_pirq()`'s `0` unmapped sentinel (NULL dereference host crash in `clear_domain_irq_pirq()`)

- **Path from attacker to the line:**
  1. Compromised PV64 stub domain (`currd->target == d`) for an HVM driver domain `d` with **any** passed-through PCI device supporting MSI or MSI-X (single-vector is enough; Multi-MSI is not required).
  2. Stub domain calls `HYPERVISOR_physdev_op(PHYSDEVOP_map_pirq)` with `domid = d->domain_id`, `type = MAP_PIRQ_TYPE_MSI` (or `MAP_PIRQ_TYPE_MSI_SEG`), `index = -1`, and **`pirq = 0`** (`xen/arch/x86/physdev.c:352` -> `allocate_and_map_msi_pirq()` -> `allocate_pirq()` -> `map_domain_pirq()` at `calib/1/xen/arch/x86/irq.c:2199`).
  3. Stub domain binds `pirq = 0` via `XEN_DOMCTL_bind_pt_irq(d, PT_IRQ_TYPE_MSI, machine_irq = 0)`.
  4. Stub domain calls `PHYSDEVOP_unmap_pirq(d, pirq = 0)` (`calib/1/xen/arch/x86/irq.c:2408,2449,2479-2482`).
  5. Stub domain calls `PHYSDEVOP_map_pirq(d, MAP_PIRQ_TYPE_MSI, index = -1, pirq = 16)`, which reallocates the same `irq0` via `create_irq()` (`calib/1/xen/arch/x86/irq.c:270-274`, scanning upward from `nr_irqs_gsi`), then calls `PHYSDEVOP_unmap_pirq(d, pirq = 16)`.
  6. Stub domain triggers teardown of `d` via `XEN_DMOP_remote_shutdown(d)` (or `d` shuts down), invoking `arch_pci_clean_pirqs()` -> `pci_clean_dpci_irq()` -> `pirq_guest_unbind(d, info(0))` (`calib/1/xen/arch/x86/irq.c:1862`) -> `clear_domain_irq_pirq(d, irq0, info(0))` (`calib/1/xen/arch/x86/irq.c:1338`).
  - *(Alternate 4-hypercall path when the caller has a permitted GSI `G` mapped in `current->domain`: map `G` to `pirq = 0`, map `G` again to `pirq = 16`, unmap `16`, unmap `0` -> crashes immediately at `calib/1/xen/arch/x86/irq.c:2476` -> `clear_domain_irq_pirq()` without needing shutdown.)*

- **What the attacker controls and what goes wrong:**
  `domain_irq_to_pirq(d, irq)` (`xen/arch/x86/include/asm/irq.h:209-212`) returns `0` when `irq` is not present in `d->arch.irq_pirq`:
  ```c
  #define domain_irq_to_pirq(d, irq) ({                           \
      void *__ret = radix_tree_lookup(&(d)->arch.irq_pirq, irq);  \
      __ret ? radix_tree_ptr_to_int(__ret) : 0;                   \
  })
  ```
  Yet `map_domain_pirq()` and `unmap_domain_pirq()` accept `pirq == 0`:
  ```c
  /* calib/1/xen/arch/x86/irq.c:2199,2209-2210 */
  if ( pirq < 0 || pirq >= d->nr_pirqs || irq <= 0 || irq >= nr_irqs )
      return -EINVAL;
  ...
  if ( (old_irq > 0 && (old_irq != irq) ) ||
       (old_pirq && (old_pirq != pirq)) )

  /* calib/1/xen/arch/x86/irq.c:2479-2482 */
  info->arch.irq = -irq;
  radix_tree_replace_slot(
      radix_tree_lookup_slot(&d->arch.irq_pirq, irq),
      radix_tree_int_to_ptr(-pirq));

  /* calib/1/xen/arch/x86/irq.c:2964 */
  else if ( current_pirq && pirq != current_pirq )
  ```
  Because `pirq == 0` is never used by `init_domain_irq_mapping()` (which starts at `i = 1`) and `-0 == 0`:
  - After step 4 (`PHYSDEVOP_unmap_pirq(d, 0)` with `forced_unbind == true`), `info(0)->arch.irq` is set to `-irq0`, `d->arch.irq_pirq[irq0]` is set to `radix_tree_int_to_ptr(-0)` (`== 0`), and `msi_free_irq()` -> `destroy_irq(irq0)` frees `irq0` back to `IRQ_UNUSED`.
  - In step 5, `create_irq()` reallocates `irq0`. Both `allocate_pirq:2964` (`current_pirq && ...`) and `map_domain_pirq:2210` (`old_pirq && ...`) see `domain_irq_to_pirq(d, irq0) == 0` and treat `irq0` as unmapped instead of force-unbound (`< 0`), allowing `map_domain_pirq(d, 16, irq0, ...)` to overwrite `d->arch.irq_pirq[irq0] = 16`.
  - Unmapping `pirq = 16` (`forced_unbind == false`) calls `cleanup_domain_irq_pirq(d, irq0, info(16))`, which executes `radix_tree_delete(&d->arch.irq_pirq, irq0)`.
  - In step 6, `pirq_guest_unbind(d, info(0))` sees `info(0)->arch.irq == -irq0 < 0` and calls `clear_domain_irq_pirq(d, irq0, info(0))` (`calib/1/xen/arch/x86/irq.c:1335-1342`), where `radix_tree_lookup_slot(&d->arch.irq_pirq, irq0)` returns `NULL` and `radix_tree_replace_slot(NULL, ...)` (`xen/include/xen/radix-tree.h:168`) immediately dereferences `*NULL`, crashing the Xen hypervisor.

- **Preconditions under Qubes defaults and open questions:**
  - Attacker runs in a compromised PV64 stub domain (`sys-net-dm` or `sys-usb-dm`) targeting an HVM driver domain with any passed-through PCI device supporting MSI or MSI-X (no Multi-MSI and no `iommu_intremap` required).
  - Step 5 assumes no unrelated domain allocates `irq0` between steps 4 and 5 (trivial to satisfy since `create_irq()` deterministically picks the lowest `IRQ_UNUSED` slot starting at `nr_irqs_gsi`, and the stub domain can retry if another IRQ was returned).

- **Decisive observation for a lab test:**
  From a test stub domain targeting an HVM domain with any MSI or MSI-X passthrough PCI device: execute the 6-step sequence (`map_pirq` with `pirq=0`, `bind_pt_irq` on `0`, `unmap_pirq` on `0`, `map_pirq` with `pirq=16`, `unmap_pirq` on `16`, `XEN_DMOP_remote_shutdown`), and observe a Xen NULL-pointer page fault in `clear_domain_irq_pirq` <- `pirq_guest_unbind` <- `pci_clean_dpci_irq` during domain teardown. After rejecting `pirq <= 0` in `map_domain_pirq()` (and `unmap_domain_pirq()`), step 2 fails immediately with `-EINVAL`.

- **Confidence:** high — every step, radix-tree operation, and `create_irq()` reuse behavior is directly verified in source.

---

## LEAD C-0001-04 | calib/1/xen/arch/x86/irq.c:2345 | `map_domain_pirq()` Multi-MSI error recovery double-unlocks `desc->lock` (immediate CPU self-deadlock), leaks `irq`, and omits `clear_domain_irq_pirq()` (dangling `info->arch.irq` -> NULL dereference)

- **Path from attacker to the line:**
  1. Compromised PV64 stub domain (`currd->target == d`) calls `HYPERVISOR_physdev_op(PHYSDEVOP_map_pirq)` with `type = MAP_PIRQ_TYPE_MULTI_MSI` and `entry_nr >= 2` on a passed-through Multi-MSI PCI device (`xen/arch/x86/physdev.c:352` -> `allocate_and_map_msi_pirq()` -> `map_domain_pirq()` at `calib/1/xen/arch/x86/irq.c:2183`).
  2. Vector `nr = 0` succeeds through `setup_msi_irq()` (`2290`), `set_domain_irq_pirq(d, irq0, info0)` (`2308`), and `spin_unlock_irqrestore(&desc0->lock, flags)` (`2309`).
  3. On `nr >= 1`, either `create_irq(NUMA_NO_NODE, true)` (`2312`) fails (`-ENOSPC`), `prepare_domain_irq_pirq()` (`2313`) fails (`-ENOMEM`), or `setup_msi_irq()` (`2290`) fails on the next iteration.
  4. Execution enters the error handler `if ( ret )` at `calib/1/xen/arch/x86/irq.c:2343-2371` and `done:` at `2384-2394`.

- **What the attacker controls and what goes wrong:**
  ```c
  /* calib/1/xen/arch/x86/irq.c:2308-2371, 2384-2390 */
      set_domain_irq_pirq(d, irq, info);
      spin_unlock_irqrestore(&desc->lock, flags);

      info = NULL;
      irq = create_irq(NUMA_NO_NODE, true);
      ret = irq >= 0 ? prepare_domain_irq_pirq(d, irq, pirq + nr, &info)
                     : irq;
      if ( ret < 0 )
          break;
      if ( !ret )
          __set_bit(nr, prepared);
      msi_desc[nr].irq = irq;
      ...
  }

  if ( ret )
  {
      spin_unlock_irqrestore(&desc->lock, flags);
      pci_disable_msi(msi_desc);
      if ( nr )
      {
          ASSERT(msi_desc->irq >= 0);
          desc = irq_to_desc(msi_desc->irq);
          spin_lock_irqsave(&desc->lock, flags);
          desc->handler = &no_irq_type;
          desc->msi_desc = NULL;
          spin_unlock_irqrestore(&desc->lock, flags);
      }
      while ( nr )
      {
          ...
          if ( info && test_bit(nr, prepared) )
              cleanup_domain_irq_pirq(d, irq, info);
          info = pirq_info(d, pirq + --nr);
          irq = info->arch.irq;
      }
      msi_desc->irq = -1;
      msi_free_irq(msi_desc);
      goto done;
  }
  ...
  done:
      if ( ret )
      {
          if ( test_bit(0, prepared) )
              cleanup_domain_irq_pirq(d, irq, info);
  ```
  Three distinct bugs occur on this rollback path:
  1. **Double `spin_unlock_irqrestore(&desc->lock, flags)` -> immediate CPU self-deadlock:** When `create_irq()` or `prepare_domain_irq_pirq()` fails at lines `2312-2316`, `desc->lock` was already unlocked at line `2309` (and `desc` still points to `desc_{nr-1}`). Line `2345` unlocks `desc->lock` a second time, advancing the ticket spinlock's `head` past `tail`. When `nr == 1`, `desc` is `desc0 == irq_to_desc(msi_desc->irq)`, so line `2351` (`spin_lock_irqsave(&desc->lock, flags)`) immediately deadlocks permanently on the corrupted spinlock with local IRQs disabled. When `nr >= 2`, `msi_free_irq()` at line `2369` -> `destroy_irq(irq_{nr-1})` (`calib/1/xen/arch/x86/irq.c:324`) likewise immediately self-deadlocks acquiring `desc_{nr-1}->lock`.
  2. **Missing `clear_domain_irq_pirq()` before `cleanup_domain_irq_pirq()` (on ANY failure at `nr >= 1`, including `setup_msi_irq()` failure where `desc->lock` IS held):** Vectors `0 .. nr - 1` already ran `set_domain_irq_pirq()` at line `2308`, setting `info->arch.irq = irq > 0`. Lines `2364` and `2388` call `cleanup_domain_irq_pirq()` without clearing `info->arch.irq` first. Because `pirq_cleanup_check()` (`calib/1/xen/arch/x86/irq.c:1397`) returns immediately when `pirq->arch.irq != 0`, `cleanup_domain_irq_pirq()` deletes `irq` from `d->arch.irq_pirq` while leaving `info->arch.irq > 0` dangling after `destroy_irq()` frees the IRQ. Any subsequent `unmap_domain_pirq()` or `free_domain_pirqs()` (domain teardown) sees `info->arch.irq > 0` and crashes with a NULL pointer dereference in `clear_domain_irq_pirq()` (`radix_tree_replace_slot(NULL, ...)`).
  3. **Leaked IRQ and `irq_caps` grant:** If `create_irq()` succeeds at line `2312` and `prepare_domain_irq_pirq()` fails at line `2313`, the `break` occurs before `msi_desc[nr].irq = irq` at line `2319`, so `msi_free_irq()` skips `destroy_irq(irq)`, leaking the `irq_desc` and leaving `current->domain`'s `irq_caps` granted.

- **Preconditions under Qubes defaults and open questions:**
  - Requires a PV64 stub domain for an HVM driver domain with a Multi-MSI PCI device (`dev->msi_maxvec >= 2`), plus a failure on `nr >= 1` (`create_irq` returning `-ENOSPC`, `setup_msi_irq` failing due to IOMMU IRTE exhaustion or `write_msi_msg` failure, or `prepare_domain_irq_pirq` returning `-ENOMEM`).
  - Unestablished: whether a single unprivileged stub domain alone can exhaust `nr_irqs` or IOMMU IRTEs under default Qubes `d->nr_pirqs` (`nr_irqs_gsi + 32`), since `nr_irqs` is typically much larger than `d->nr_pirqs` unless multiple driver domains or tight host IRQ/IRTE limits are present.

- **Decisive observation for a lab test:**
  With fault injection or tight `nr_irqs` (e.g., booting Xen with `nr_irqs` leaving only 1 free MSI IRQ) and a stub domain calling `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, entry_nr = 2)`: observe an immediate hard lockup / NMI watchdog panic inside `map_domain_pirq` at `spin_lock_irqsave(&desc->lock)` (line `2351`) caused by the double unlock at line `2345`. Similarly, forcing `setup_msi_irq()` to fail on `nr = 1` leaves `info0->arch.irq > 0` without a `d->arch.irq_pirq` entry, causing a NULL pointer dereference in `clear_domain_irq_pirq()` when the domain is destroyed.

- **Confidence:** medium — the three code defects are 100% certain in source, while unilateral triggerability by a single stub domain under default Qubes `nr_irqs`/memory sizing requires exhausting host IRQs, IRTEs, or Xen heap on `nr >= 1`.

---

## LEAD C-0001-05 | calib/1/xen/arch/x86/irq.c:1797 | `__pirq_guest_unbind()` drops `desc->lock` while `action->nr_guests > 0` and reuses stale `action` after relocking (use-after-free and double-free of `irq_guest_action_t`)

- **Path from attacker to the line:**
  1. Two domains `d1` and `d2` share a level-triggered `ACKTYPE_EOI` IRQ (or shared non-maskable MSI) bound with `will_share == 1`, so `action->nr_guests == 2` and `action->ack_type == ACKTYPE_EOI`.
  2. An interrupt fires (`do_IRQ_guest()` sets `pirq->masked = true` for both guests and `action->in_flight = 2`). `d2` EOIs (`action->in_flight` drops to `1`), while `d1`'s `pirq->masked` remains `true`.
  3. On CPU A, `d1` unbinds the IRQ (e.g., compromised stub domain calls `XEN_DOMCTL_unbind_pt_irq` or `PHYSDEVOP_unmap_pirq` -> `pirq_guest_unbind()`/`pirq_guest_force_unbind()` -> `__pirq_guest_unbind()` at `calib/1/xen/arch/x86/irq.c:1760`).
  4. Concurrently on CPU B, `d2` (a PV domain such as dom0, or another PV domain, whose `EVTCHNOP_close` -> `evtchn_close()` at `xen/common/event_channel.c:740` acquires only `d2->event_lock` and does not acquire `pcidevs_lock()`) calls `pirq_guest_unbind(d2, pirq2)` -> `__pirq_guest_unbind()`.

- **What the attacker controls and what goes wrong:**
  ```c
  /* calib/1/xen/arch/x86/irq.c:1778-1814 */
      memmove(&action->guest[i], &action->guest[i+1],
              (action->nr_guests-i-1) * sizeof(action->guest[0]));
      action->nr_guests--;

      switch ( action->ack_type )
      {
      ...
      case ACKTYPE_EOI:
          /* NB. If #guests == 0 then we clear the eoi_map later on. */
          if ( test_and_clear_bool(pirq->masked) &&
               (--action->in_flight == 0) &&
               (action->nr_guests != 0) )
          {
              cpumask_copy(&cpu_eoi_map, action->cpu_eoi_map);
              spin_unlock_irq(&desc->lock);
              on_selected_cpus(&cpu_eoi_map, set_eoi_ready, desc, 0);
              spin_lock_irq(&desc->lock);
          }
          break;
      }

      BUG_ON(pirq->masked);

      if ( action->nr_guests != 0 )
          return NULL;

      BUG_ON(action->in_flight != 0);
  ```
  On CPU A, `action->nr_guests` decrements from `2` to `1` (`!= 0`), `test_and_clear_bool(pirq1->masked)` is `true`, and `--action->in_flight` becomes `0`. CPU A enters `case ACKTYPE_EOI` and drops `desc->lock` at line `1797` to run `on_selected_cpus()`. Because `d1` was not the last guest, CPU A does not own `action`.
  While `desc->lock` is dropped on CPU A, CPU B (`d2`) acquires `desc->lock`, decrements `action->nr_guests` from `1` to `0`, disables and shuts down `desc`, clears `desc->action = NULL` and `IRQ_GUEST`, and returns `action` to `pirq_guest_unbind(d2)`, which calls `kill_timer(&action->eoi_timer)`, `free_cpumask_var(action->cpu_eoi_map)`, and `xfree(action)` (`calib/1/xen/arch/x86/irq.c:1871-1876`).
  When CPU A re-acquires `desc->lock` at line `1799`, it reads `action->nr_guests` from the stale/freed `action` pointer at line `1810`:
  - That read is a hypervisor heap **use-after-free**.
  - If `action->nr_guests` is still `0` (either because CPU B has not yet completed `xfree(action)` — e.g. while CPU B itself dropped `desc->lock` at line `1830` for synchronous `set_eoi_ready` — or before the freed slab slot is overwritten), CPU A falls through lines `1813-1842`, re-disables/shuts down `desc`, overwrites `desc->action = NULL` (potentially corrupting a newly re-bound guest's `irq_guest_action_t`), and returns the same `action` pointer a second time, causing **double `kill_timer()`, double `free_cpumask_var()`, and double `xfree(action)`**.

- **Preconditions under Qubes defaults and open questions:**
  - Requires a shared (`will_share == 1`) `ACKTYPE_EOI` IRQ bound by at least two domains where both unbinds do not serialize on `pcidevs_lock()` (e.g., PV64 dom0 or another PV domain calling `evtchn_close` concurrently with a stub domain calling `XEN_DOMCTL_unbind_pt_irq` / `PHYSDEVOP_unmap_pirq`).
  - `irq_acktype()` selects `ACKTYPE_EOI` for level-triggered IO-APIC IRQs only when `ioapic_ack_new == true` (`xen/arch/x86/io_apic.c:2020-2022`), which is disabled on systems where `directed_eoi_enabled` is turned on (`xen/arch/x86/apic.c:357`), or for non-maskable MSIs (which are normally not shared).
  - Unestablished under Qubes defaults: two HVM driver domains (`sys-net` and `sys-usb`) sharing a legacy PCI INTx GSI both acquire `pcidevs_lock()` in `XEN_DOMCTL_unbind_pt_irq` and `PHYSDEVOP_unmap_pirq`, so racing two HVM unbinds against each other is blocked by `pcidevs_lock()`; hitting the race under Qubes defaults requires a host with `directed_eoi_enabled == false` (or `ioapic_ack=new`) and a shared GSI between a PV domain (such as dom0) and a driver domain (or two PV domains) unbinding concurrently.

- **Decisive observation for a lab test:**
  On a Xen host booted with `ioapic_ack=new` (so level IO-APIC uses `ACKTYPE_EOI`), share a level-triggered GSI between a PV domain and a second domain, trigger an interrupt so `in_flight == 2`, EOI from domain 2, and race domain 1's unbind (`__pirq_guest_unbind` dropping `desc->lock` at line `1797`) against domain 2's PV `evtchn_close` unbind (with a small delay injected at line `1798` or repeated racing). Observe a Xen heap double-free / slab corruption or `BUG_ON` when both callers return the same `oldaction` pointer to `xfree()`. Returning `NULL` immediately after re-locking inside the `if ( ... && action->nr_guests != 0 )` block eliminates the race completely.

- **Confidence:** medium — the UAF and double-free bug in `__pirq_guest_unbind()` is unambiguous in source, while reaching it under Qubes defaults requires `ioapic_ack_new` (no directed EOI) and a concurrent unbind from a PV domain sharing the GSI.
