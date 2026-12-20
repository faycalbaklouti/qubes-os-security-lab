# Bug-Class Checklist — Chunk C-0001 (`calib/1/xen/arch/x86/irq.c:1497-2972`)

## Scope and Reachability Note Verification (`scope.tsv`)

`scope.tsv` marks `xen/arch/x86/irq.c` as class `G` with reachability note:
> PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device

Verification against the code in this chunk and r44 callers/callees:
- Class `G` is correct: untrusted HVM/PVH qubes, PV64 stub domains (`sys-net-dm`, `sys-usb-dm`, and non-passthrough HVM stub domains), and driver domains with PCI passthrough reach 21 of the 25 functions in this chunk under Qubes OS defaults (`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_XSM` off, `CONFIG_PV32` off, `CONFIG_DEBUG` off).
- Accurate parts of the note: pirq/MSI mapping and binding from the stub domain (`PHYSDEVOP_map_pirq`/`unmap_pirq` and `XEN_DOMCTL_bind_pt_irq`/`unbind_pt_irq`, both allowed for `current->domain->target == d` via `XSM_DM_PRIV`), EOIs from HVM driver domains (`hvm_dpci_eoi`/`hvm_dpci_msi_eoi`), and hardware interrupts from passed-through PCI devices (`do_IRQ` -> `do_IRQ_guest`).
- Inaccurate parts of the note:
  - IOMMU DMA mappings/fault handling and guest MSI-X table writes do not execute in `xen/arch/x86/irq.c`; those live in `xen/drivers/passthrough/` and `xen/arch/x86/hvm/vmsi.c` / `xen/arch/x86/msi.c`.
  - The note omits non-passthrough guest/stubdom entry paths into this chunk: any PV64 stub domain (even without PCI passthrough) can call `PHYSDEVOP_eoi`, `PHYSDEVOP_IRQ_UNMASK_NOTIFY`, `PHYSDEVOP_irq_status_query`, and `PHYSDEVOP_get_free_pirq` on itself, and `XEN_DMOP_inject_msi` (`hvm_inject_msi` -> `map_domain_emuirq_pirq`) on its target HVM domain; any HVM/PVH qube can call `EVTCHNOP_bind_pirq` (`arch_evtchn_bind_pirq`) and `EVTCHNOP_close` (`unmap_domain_pirq_emuirq`).
  - Four functions in this chunk (`dump_irqs`, `setup_dump_irqs`, `fixup_irqs`, `fixup_eoi`) are strictly dom0/boot-only (`unreachable` by guests, stub domains, and driver domains).

---

## Bug-Class Pass (a–k)

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper/lower bound)
- Checked: `pirq_guest_unmask` (`1552-1570`), `pirq_shared` (`1611-1628`), `pirq_guest_bind` (`1630-1758`), `do_IRQ` (`1985,2021-2022`), `get_free_pirq` (`2137-2160`), `get_free_pirqs` (`2162-2179`), `map_domain_pirq` (`2183-2396`), `unmap_domain_pirq` (`2399-2511`), `map_domain_emuirq_pirq` (`2805-2864`), `unmap_domain_pirq_emuirq` (`2866-2900`), `allocate_pirq` (`2921-2972`).
- Findings:
  - **LEAD C-0001-01 (`allocate_pirq:2928-2956`, `map_domain_pirq:2199-2341`)**: When `type == MAP_PIRQ_TYPE_MULTI_MSI` and the caller passes a non-negative `pirq >= 0`, `allocate_pirq()` skips the entire `if ( pirq < 0 )` block, bypassing the lower/upper bound check `*nr <= 0 || *nr > MAX_MSI_IRQS`, the `!iommu_intremap` check, power-of-2 rounding of `*nr`, and `get_free_pirqs(d, *nr)`. `map_domain_pirq()` only checks `pirq < 0 || pirq >= d->nr_pirqs` for vector 0, never checking `msi->entry_nr` or `pirq + nr < d->nr_pirqs` or collisions on `pirq + 1 .. pirq + entry_nr - 1`. Passing `entry_nr = 0` passes `nvec > dev->msi_maxvec` in `msi_capability_init()` and dereferences `ZERO_BLOCK_PTR` (`0x10`) in `alloc_msi_entry(0)` for an immediate host crash. Passing `entry_nr >= 2` allows overwriting already-mapped `pirq + k` entries and inserting out-of-bounds `pirq >= d->nr_pirqs` into `d->pirq_tree`. On non-compliant devices with reserved MSI QMASK 6 or 7 (`msi_maxvec` 64 or 128 > `MAX_MSI_IRQS` 32), `__set_bit(nr, prepared)` / `granted` would also overflow the 32-bit stack bitmaps.
  - **LEAD C-0001-03 (`map_domain_pirq:2199`, `unmap_domain_pirq:2408,2482`, `allocate_pirq:2964`)**: Off-by-one lower bound `pirq < 0` (instead of `pirq <= 0`) permits mapping `pirq == 0`, which collides with `domain_irq_to_pirq()`'s `0` unmapped sentinel and causes `-pirq == 0` on forced unbind (`unmap_domain_pirq:2482`), breaking the 1-to-1 `irq <-> pirq` invariant and leading to a NULL pointer dereference in `clear_domain_irq_pirq()`.
  - Checked and clean: `get_free_pirq` / `get_free_pirqs` loop bounds (`d->nr_pirqs >= nr_irqs_gsi >= NR_ISA_IRQS = 16`, so no unsigned underflow on `--i` / `i--`); `do_IRQ` line 1985 `uint8_t` vector masking and line 2022 unsigned `~irq < nr_irqs` comparison (`INT_MIN` becomes `0x7fffffffU >= nr_irqs`); `map_domain_emuirq_pirq` callers bound non-negative `emuirq < NR_HVM_DOMU_IRQS` in `physdev_hvm_map_pirq:47` (note: passing constant `IRQ_MSI_EMU = -3` from `hvm_inject_msi` inserts at `(unsigned long)-3 = ~2UL` in `emuirq_pirq`, which `radix_tree_extend` supports up to `height_to_maxindex[11] = ~0UL` and limits emulated MSI pirqs to one per domain as a non-security functional bug).

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked: All array/pointer indexings across lines `1497-2972`:
  - `irq_to_desc(irq)` (`&irq_desc[irq]`) in `pirq_guest_unbind:1860`, `do_IRQ:2021,2037`, `map_domain_pirq:2241,2331,2350`, `unmap_domain_pirq:2423,2468`, `arch_evtchn_bind_pirq:2913`. In `map_domain_pirq`, `irq` is either freshly allocated by `create_irq()` or first checked by `irq_access_permitted()` (a linked-list walk in `rangeset_contains_singleton()`); elsewhere `irq` comes from internal `pirq->arch.irq` or `vector_irq[vector]`. Xen does not wrap `irq_to_desc()` with `array_index_nospec()` anywhere on x86.
  - `this_cpu(vector_irq)[vector]` and `direct_apic_vector[vector]` (`do_IRQ:1986,1994`): `vector` is hardware-delivered `uint8_t` (0..255), not a guest-controlled array index.
  - `action->guest[i]`, `peoi[sp]`, `msi_desc[nr]`: indexed by internal counters, not direct guest-supplied indices (apart from the architectural `MAP_PIRQ_TYPE_MULTI_MSI` bounds bypass in LEAD C-0001-01).
  - `d->pirq_tree`, `d->arch.irq_pirq`, `d->arch.hvm.emuirq_pirq`: radix-tree lookups, not flat arrays.
- Findings: None beyond the architectural bounds bug in LEAD C-0001-01.

### c. Guest memory read twice (double fetch) or unchecked guest handles
- Checked: Entire range `1497-2972` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, and direct guest-page reads/writes.
- Findings: No hypercall guest-handle copies occur inside this chunk; callers in `arch/x86/physdev.c`, `common/event_channel.c`, `arch/x86/domctl.c`, and `arch/x86/hvm/dm.c` copy arguments into stack structures once before invoking chunk functions. `set_pirq_eoi()` / `clear_pirq_eoi()` (`pirq_guest_bind:1749-1751`) perform atomic `set_bit`/`clear_bit` writes into `d->arch.pirq_eoi_map` without reading back from it. `pirq_guest_unmask:1565` reads shared-info event mask bits via `evtchn_port_is_masked()` and re-validates `pirq->masked` under `desc->lock`. Clean.

### d. Locking (missing lock, lock order, lock dropped and state reused, RCU, teardown races, UAF)
- Checked: Lock order and lock drops across `pirq_guest_eoi`, `desc_guest_eoi`, `pirq_guest_unmask`, `pirq_shared`, `pirq_guest_bind`, `__pirq_guest_unbind`, `pirq_guest_unbind`, `pirq_guest_force_unbind`, `do_IRQ_guest`, `do_IRQ`, `map_domain_pirq`, `unmap_domain_pirq`, `free_domain_pirqs`, `arch_evtchn_bind_pirq`, `fixup_irqs`, `fixup_eoi`.
- Canonical lock hierarchy verified: `pcidevs_lock()` / `d->pci_lock` -> `d->event_lock` -> `desc->lock` -> `vector_lock` / `irq_ratelimit_lock`.
- Findings:
  - **LEAD C-0001-05 (`__pirq_guest_unbind:1797-1812`)**: When `action->ack_type == ACKTYPE_EOI`, `test_and_clear_bool(pirq->masked)` succeeds, `--action->in_flight == 0`, and `action->nr_guests != 0`, line 1797 drops `desc->lock` for `on_selected_cpus(&cpu_eoi_map, set_eoi_ready, desc, 0)` and re-acquires it at line 1799, then dereferences `action->nr_guests` at line 1810. A concurrent `__pirq_guest_unbind()` by the last remaining guest (e.g., via PV `evtchn_close`, which does not take `pcidevs_lock()`) can tear down and `xfree(action)` during the unlocked window, causing a use-after-free read at line 1810 and a double-free (`kill_timer`, `free_cpumask_var`, `xfree(action)`) plus corruption of `desc->action`.
  - **LEAD C-0001-02 (`unmap_domain_pirq:2449-2507`)**: `pirq_guest_force_unbind()` is only called for vector 0 of a Multi-MSI block, leaving bound secondary vectors with live `irq_guest_action_t` (and potentially armed `action->eoi_timer`) when `msi_free_irq()` -> `destroy_irq()` calls `xfree(desc->action)` without `kill_timer()` or `free_cpumask_var()` -> hypervisor timer-heap UAF and cpumask leak.
  - **LEAD C-0001-04 (`map_domain_pirq:2309-2351`)**: If `create_irq()` or `prepare_domain_irq_pirq()` fails at lines `2312-2316`, `desc->lock` was already unlocked at line `2309`, yet line `2345` calls `spin_unlock_irqrestore(&desc->lock, flags)` a second time, corrupting the ticket spinlock (`head > tail`) and immediately self-deadlocking at line `2351` (`spin_lock_irqsave(&desc->lock, flags)` for `nr == 1`) or inside `destroy_irq()` (for `nr >= 2`).
  - Checked and clean: `pirq_guest_unmask()` runs lockless on `d->pirq_tree` under hypercall RCU without invoking quiescent states; `physdev_map_pirq()` takes `read_lock(&d->pci_lock)` and `allocate_and_map_msi_pirq()` takes `write_lock(&d->event_lock)`, serializing per-domain MSI operations against `deassign_device` (`write_lock(&d->pci_lock)`) and `unmap_domain_pirq` (`pcidevs_lock` + `write_lock(&d->event_lock)`).

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, grant maps, capability grants)
- Checked: Entire chunk `1497-2972`.
- Findings: No page, domain, or grant reference counting occurs inside this chunk (caller `do_physdev_op` balances `rcu_lock_domain_by_any_id` / `rcu_unlock_domain`). For `irq_caps` and dynamic IRQ ownership:
  - In **LEAD C-0001-04 (`map_domain_pirq:2312-2319`)**, if `create_irq(NUMA_NO_NODE, true)` succeeds (granting `current->domain` `irq_caps` and setting `desc->arch.creator_domid`) and `prepare_domain_irq_pirq()` fails (`-ENOMEM`), execution breaks before `msi_desc[nr].irq = irq` (line 2319), leaking the allocated `irq_desc`, its vector, and `current->domain`'s `irq_caps` grant.
  - In **LEAD C-0001-02 (`unmap_domain_pirq:2449-2507`)**, bound secondary Multi-MSI vectors leak `action->cpu_eoi_map` (and UAF `action->eoi_timer`) because `destroy_irq()` only calls `xfree(action)`.

### f. Error paths that leave state half-updated
- Checked: Error/rollback paths in `pirq_guest_bind` (`1653-1665,1751-1757`), `map_domain_pirq` (`2226-2240,2264-2287,2312-2395`), `unmap_domain_pirq` (`2415-2447,2461-2504`), `map_domain_emuirq_pirq` (`2835-2860`), `allocate_pirq` (`2947-2962`).
- Findings:
  - **LEAD C-0001-04 (`map_domain_pirq:2356-2394`)**: When Multi-MSI setup fails for `nr >= 1`, vectors `0 .. nr - 1` already called `set_domain_irq_pirq()` (`info->arch.irq = irq > 0`). The error path calls `cleanup_domain_irq_pirq()` at lines `2364` and `2388` without first calling `clear_domain_irq_pirq()`, deleting `irq` from `d->arch.irq_pirq` while leaving `info->arch.irq > 0` dangling after `destroy_irq()`. Subsequent `unmap_domain_pirq()` or `free_domain_pirqs()` hits a NULL pointer dereference in `clear_domain_irq_pirq()` (`radix_tree_replace_slot(NULL, ...)`). Also leaks `irq` if `prepare_domain_irq_pirq()` fails at line `2314` and double-unlocks `desc->lock` at line `2345`.
  - **LEAD C-0001-02 (`unmap_domain_pirq:2449-2495`)**: Applying vector 0's `forced_unbind` flag to all `i = 0 .. nr - 1` leaves half-updated state in both directions: if vector 0 is unbound and vector `i` is bound, `info[i]->arch.irq` becomes `0` while `dpci.flags` retains `HVM_IRQ_DPCI_MAPPED`; if vector 0 is bound and vector `i` is unbound, `info[i]->arch.irq` is set to `-irq` and `cleanup_domain_irq_pirq()` is skipped permanently, poisoning `pirq + i` and `irq_i`.
  - Checked and clean: `pirq_guest_bind` frees `newaction` and `newaction->cpu_eoi_map` on every error/retry path; `map_domain_emuirq_pirq` calls `pirq_cleanup_check` on radix-tree insert failure when `!info->evtchn`.

### g. Hypercall continuations and preemption
- Checked: All loops in guest-reachable functions (`pirq_guest_unmask`, `pirq_guest_bind`, `get_free_pirq`, `get_free_pirqs`, `map_domain_pirq`, `unmap_domain_pirq`, `free_domain_pirqs`, `allocate_pirq`).
- Findings: None of these functions use hypercall continuations. All iteration counts are tightly bounded for domUs under Qubes defaults (`d->nr_pirqs = nr_irqs_gsi + 32`, typically ~56–160; `MAX_MSI_IRQS = 32`). `pirq_guest_bind`'s `retry:` spin-wait at `1729-1735` enables local IRQs before `cpu_relax()` and terminates once `__pirq_guest_unbind`'s synchronous `set_eoi_ready` IPI completes. `dump_irqs` calls `process_pending_softirqs()` every 32 IRQs (and is dom0-only). Clean.

### h. Release-build `ASSERT()` omissions and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Note: Qubes builds Xen with `# CONFIG_DEBUG is not set`, so all `ASSERT()` and `ASSERT_UNREACHABLE()` checks are compiled out, while `BUG()` and `BUG_ON()` remain active and crash the host.
- Checked every `ASSERT`, `BUG`, and `BUG_ON` in `1497-2972`:
  - `irq_acktype:1606` `BUG()`: unreachable for valid guest-bindable controller types (`desc->action == NULL` + `irq_access_permitted`).
  - `pirq_guest_bind:1638` `BUG_ON(!local_irq_is_enabled())`: all callers have IRQs enabled.
  - `__pirq_guest_unbind:1771` `BUG_ON(!(desc->status & IRQ_GUEST))`: **reachable host crash** via LEAD C-0001-01 (overlapping Multi-MSI `pirq >= 0` overwrites bound `pirq + k` -> `unbind_pt_irq` calls `pirq_guest_unbind` on unbound `desc`) and LEAD C-0001-02 (unmap Multi-MSI with `forced_unbind == false` -> re-map `pirq + 1` -> `unbind_pt_irq`).
  - `__pirq_guest_unbind:1777,1808,1813,1829,1835` `BUG_ON(...)`: protected under `desc->lock`, except `1813`/`1835` can be perturbed if LEAD C-0001-05 triggers UAF on `action`.
  - `pirq_guest_unbind:1859` `BUG_ON(irq <= 0)`: **reachable host crash** via LEAD C-0001-02 (unmap Multi-MSI with `forced_unbind == false` leaves `info1->arch.irq == 0` while `HVM_IRQ_DPCI_MAPPED` stays set -> domain teardown / `XEN_DMOP_remote_shutdown` calls `pci_clean_dpci_irq` -> `pirq_guest_unbind` -> `irq = -0 = 0` -> `BUG_ON(irq <= 0)`).
  - `pirq_guest_force_unbind:1891` `BUG_ON(desc == NULL)`: caller `unmap_domain_pirq` checked `info->arch.irq > 0` under `write_lock(&d->event_lock)`.
  - `unmap_domain_pirq:2472-2473` `BUG_ON(irq != domain_pirq_to_irq(d, pirq + i))` and `BUG_ON(desc->msi_desc != msi_desc + i)`: **reachable host crash** if LEAD C-0001-01 corrupts a secondary vector of another Multi-MSI mapping.
  - `ASSERT()` checks (compiled out in Qubes release builds): lock assertions (`ASSERT(rw_is_write_locked(&d->event_lock))`, `ASSERT_PDEV_LIST_IS_READ_LOCKED(d)`), `ASSERT(local_irq_is_enabled())`, `ASSERT(sp < NR_DYNAMIC_VECTORS - 1)`, `ASSERT(irq < PAGE_SIZE * BITS_PER_BYTE)` in `set_pirq_eoi`/`clear_pirq_eoi` (safe for domU since `d->nr_pirqs << 32768`), `ASSERT(!test_bit(vector, desc->arch.used_vectors))`. All lock/bounds invariants of these `ASSERT`s hold on caller paths.

### i. Uninitialized data copied to a guest
- Checked: No structure copies to guest occur in this chunk. Output values returned to callers (`pirq_shared` 0/1, `get_free_pirq` pirq or `-ENOSPC`, `allocate_pirq` `*nr` and `pirq`, `map_domain_pirq` `msi->entry_nr`) only overwrite initialized fields of structs copied from the guest in `do_physdev_op`. Clean.

### j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs' state
- Checked: `CONFIG_PV32` is disabled in Qubes; `CONFIG_COMPAT=y` handles 32-bit HVM guests calling `compat_physdev_op` (`arch/x86/x86_64/physdev.c`), which translates `physdev_map_pirq_compat_t` (`uint64_t table_base` alignment) before invoking `physdev_map_pirq`.
- PV vs HVM vs PVH differences checked:
  - PV64 stub domains (`is_pv_domain` + `d->target == hvm_qube`) reach `do_physdev_op`, `do_domctl` (`bind_pt_irq`/`unbind_pt_irq`), `do_dm_op` (`inject_msi`), and `do_event_channel_op` (`bind_pirq`/`close`).
  - HVM guests reach `hvm_physdev_op` (where `eoi`, `irq_status_query`, and `get_free_pirq` require `has_pirq(currd)`, while `map_pirq`/`unmap_pirq` fall through to `XSM_DM_PRIV` if `!has_pirq`), `EVTCHNOP_bind_pirq` (skips `pirq_guest_bind`, calls `arch_evtchn_bind_pirq`), and vIOAPIC/vPIC/vLAPIC EOIs (`hvm_dpci_eoi`, `hvm_dpci_msi_eoi`).
  - PVH guests (`is_hvm_domain(d) == true`, `emulation_flags == XEN_X86_EMU_LAPIC`, `has_pirq(d) == false`) cannot use `hvm_physdev_op` pirq ops, and `EVTCHNOP_bind_pirq` enters `arch_evtchn_bind_pirq` which returns immediately since no physical IRQs are mapped to a PVH AppVM.
- Other vCPUs' state: `pirq_guest_bind` reads `v->processor` (`v = d->vcpu[0]`, online CPU); `desc_guest_eoi` and `__pirq_guest_unbind` synchronize per-CPU `pending_eoi` stacks via `on_selected_cpus(..., set_eoi_ready, ...)`, except for the unlocked-window race in LEAD C-0001-05.

### k. XSM checks (privileged operations reachable by stub domains or driver domains)
- Checked: `CONFIG_XSM` is disabled in Qubes, so `xen/include/xsm/dummy.h` governs all XSM checks:
  - `xsm_map_domain_pirq(XSM_DM_PRIV, d)`, `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)`, `xsm_bind_pt_irq(XSM_DM_PRIV, d)`, `xsm_unbind_pt_irq(XSM_DM_PRIV, d)`, and `xsm_dm_op(XSM_DM_PRIV, d)` all allow `current->domain->target == d` (compromised PV64 stub domain acting on its target HVM domain).
  - `xsm_map_domain_irq(XSM_HOOK, ...)` (`irq.c:2218`) and `xsm_unmap_domain_irq(XSM_HOOK, ...)` (`irq.c:2443`) are no-ops under dummy XSM. Access control relies on `irq_access_permitted(current->domain, irq)` (`irq.c:2196`) and `pci_get_pdev(d, msi->sbdf)` (`irq.c:2260`). Crucially, `allocate_and_map_msi_pirq` (`irq.c:3033`) and `map_domain_pirq` (`irq.c:2312`) call `create_irq(NUMA_NO_NODE, true)`, which automatically grants `current->domain` (the stub domain) `irq_access_permitted` for the new MSI IRQs, enabling stub domains of driver domains (`sys-net-dm`, `sys-usb-dm`) to reach LEAD C-0001-01 through LEAD C-0001-04 without any extra dom0 privilege.
  - No missing XSM check allows a stub domain to access another unrelated domain's PCI devices or IRQs (`pci_get_pdev(d, ...)` scopes to `d`, and `irq_access_permitted` blocks foreign IRQs).
