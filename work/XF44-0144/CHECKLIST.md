# Bug-Class Checklist — Chunk X44-0144 (`xen/arch/x86/irq.c:1-1496`)

Scope note check against `scope.tsv`:
- `scope.tsv` marks `xen/arch/x86/irq.c` class `G` with note: *"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"*.
- Class `G` holds. Two minor inaccuracies in the note for `irq.c:1-1496`:
  1. `irq.c` does not implement IOMMU DMA page mappings or IOMMU DMA fault handlers (those live in `xen/drivers/passthrough/{vtd,amd}/`); `irq.c:1-1496` only provides the IRQ/vector allocation and affinity helpers (`create_irq`, `request_irq`, `move_masked_irq`, `irq_complete_move`, `set_desc_affinity`, `end_nonmaskable_irq`) used by IOMMU fault/event interrupts.
  2. Beyond stub-domain `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` / `XEN_DOMCTL_bind_pt_irq` and qube EOI / MSI-X table writes (`vpci_mask_pirq` -> `domain_spin_lock_irq_desc`), a PV64 stub domain or driver domain with PIRQ event channels also reaches `pirq_set_affinity`, `set_pirq_eoi`, `clear_pirq_eoi`, `alloc_pirq_struct`, and `pirq_cleanup_check` via `EVTCHNOP_bind_pirq`, `EVTCHNOP_bind_vcpu`, `EVTCHNOP_close`, and `PHYSDEVOP_pirq_eoi_gmfn_v1/v2`, and pCPU idle entry reaches `cpu_has_pending_apic_eoi`.

## a. Sizes, counts and indices from a guest
- Checked vector range and sentinel checks in `valid_irq_vector` (`irq.c:108-111`), `_bind_irq_vector` (`irq.c:158`), `bind_irq_vector` (`irq.c:188`), `_clear_irq_vector` (`irq.c:205`), `irq_to_vector` (`irq.c:373`), `init_irq_data` (`irq.c:426-476`, including `unsigned char irq_max_guests` default 32), `assign_irq_vector` (`irq.c:731`), `setup_vector_irq` (`irq.c:763-783`), `alloc_hipriority_vector` (`irq.c:988-991`), `set_direct_apic_vector` (`irq.c:995-999`), and `request_irq` (`irq.c:1060`).
- Checked dynamic IRQ range bounds in `create_irq` (`irq.c:270-278`, `nr_irqs_gsi <= irq < nr_irqs`) and `destroy_irq` (`irq.c:323`, `BUG_ON(!MSI_IRQ(irq))`).
- Checked `_assign_irq_vector` (`irq.c:539-722`): `+8` stepping and `(offset + 1) % 8` wrap across `FIRST_DYNAMIC_VECTOR..LAST_DYNAMIC_VECTOR`, and `old_vector` bit clear at `irq.c:608-612` when `move_cleanup_count > 0` persists after `_clear_irq_vector` reset `desc->arch.vector = IRQ_VECTOR_UNASSIGNED` (`-1`).
- Checked `irq_move_cleanup_interrupt` (`irq.c:836-881`): `(int)irq < 0` check for `INT_MIN` / `~irq` sentinels, `APIC_IRR + (vector / 32 * 0x10)` offset, and `1u << (vector % 32)` shift.
- Checked `end_nonmaskable_irq` (`irq.c:1171-1192`), `flush_ready_eoi` (`irq.c:1438-1460`), and `__set_eoi_ready` (`irq.c:1462-1482`): `pending_eoi[NR_DYNAMIC_VECTORS]` capacity (207 usable entries below `pending_eoi_sp(peoi)` at index 207 vs at most 206 distinct vectors `< 0xf0`), 23-bit `irq` bitfield, and 8-bit `vector` bitfield.
- Checked `set_pirq_eoi` (`irq.c:1194-1201`) and `clear_pirq_eoi` (`irq.c:1203-1210`): `irq < d->nr_pirqs <= PAGE_SIZE * BITS_PER_BYTE` (32768 bits) enforced at domain creation (`xen/arch/x86/io_apic.c:2523-2527`, `xen/common/domain.c:1025,1142-1152`).
- Checked `irq_guest_eoi_timer_fn` (`irq.c:1217,1234-1241`, `u8 nr_guests` and `u8 in_flight` bounded by `irq_max_guests`), `pirq_spin_lock_irq_desc` (`irq.c:1296-1301`), and `alloc_pirq_struct` (`irq.c:1397-1399`, `sizeof(struct pirq)` vs `offsetof(struct pirq, arch.hvm)`).
- Leads produced: `X44-0144-01`.

## b. Guest-controlled array indices and speculative execution (`array_index_nospec` / `evaluate_nospec`)
- Checked all array and bitmap indexing sites in `irq.c:1-1496`: `irq_to_desc(irq)` (`&irq_desc[irq]` at `irq.c:184, 251, 272, 319, 374, 438, 446, 491, 729, 768, 847, 1087, 1111, 1301, 1452`), `per_cpu(vector_irq, cpu)[vector]` (`irq.c:170, 213, 237, 427, 601, 667, 703, 764, 782, 842, 885`), `direct_apic_vector[vector]` (`irq.c:997-998`), `peoi[sp]` (`irq.c:1176, 1185-1191, 1448-1455, 1479-1481`), `d->arch.pirq_eoi_map` (`irq.c:1199, 1208`), and radix-tree lookups (`irq.c:1280, 1317, 1327, 1338, 1347, 1356, 1432`).
- Guest-supplied `pirq` numbers enter this chunk through `pirq_info(d, pirq)` (`radix_tree_lookup` in `xen/common/radix-tree.c:193-230`), which masks each 6-bit slot index with `& RADIX_TREE_MAP_MASK` rather than indexing a flat array by `pirq`; `irq_desc[]` and `vector_irq[]` indices come from Xen-owned `pirq->arch.irq`, `create_irq()` scan variables, or hardware IDT `entry_vector`.
- Leads produced: none.

## c. Double fetches and guest memory copy / handle checks
- Checked `irq.c:1-1496` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, and shared guest memory accesses.
- Only `set_pirq_eoi` (`irq.c:1194-1201`) and `clear_pirq_eoi` (`irq.c:1203-1210`) touch guest-shared memory (`d->arch.pirq_eoi_map`, globally mapped in `xen/arch/x86/physdev.c:263`), performing write-only `set_bit` / `clear_bit` updates with no read-back by Xen.
- Leads produced: none.

## d. Locking, lock order, dropped locks, RCU, and teardown races
- Checked lock ordering across `irq.c:1-1496`: `d->pci_lock` -> `d->event_lock` -> `desc->lock` -> `vector_lock` (`bind_irq_vector:190-194`, `clear_irq_vector:254-258`, `destroy_irq:357-363`, `assign_irq_vector:733-748`, `set_desc_affinity:936-938`), and `irq_ratelimit_lock` -> `desc->lock` in `irq_ratelimit_timer_fn` (`irq.c:1025-1036`) vs `desc->lock` -> `irq_ratelimit_lock` in `do_IRQ` (`irq.c:2040,2060`, gated by `list_empty(&desc->rl_link)`).
- Checked `_clear_irq_vector` (`irq.c:227-247`), `_assign_irq_vector` (`irq.c:570-615`), and `irq_move_cleanup_interrupt` (`irq.c:842-895`): `_clear_irq_vector` ignores `desc->arch.move_cleanup_count > 0`, and `irq_move_cleanup_interrupt` reads `per_cpu(vector_irq, me)[vector]` before `spin_lock(&desc->lock)` without re-verifying `vector_irq[vector] == irq`, `vector == desc->arch.old_vector`, or `cpumask_test_cpu(me, desc->arch.old_cpu_mask)` under `desc->lock`.
- Checked `create_irq` (`irq.c:301-312`) and `destroy_irq` (`irq.c:325-342`): `irq_permit_access(currd, irq)` and `desc->arch.creator_domid` updates run without `desc->lock` or `d->event_lock` while `physdev_map_pirq` (`xen/arch/x86/physdev.c:125`) holds only shared `read_lock(&d->pci_lock)`.
- Checked `destroy_irq` (`irq.c:344-366`): clears `IRQ_GUEST` and calls `xfree(action)` directly without unbinding `irq_guest_action_t` or calling `kill_timer(&action->eoi_timer)` when `unmap_domain_pirq` (`irq.c:2452,2510`) tears down secondary `MAP_PIRQ_TYPE_MULTI_MSI` vectors that remain bound to a guest.
- Checked `irq_guest_eoi_timer_fn` (`irq.c:1260-1265`): copies `action->cpu_eoi_map` into `this_cpu(scratch_cpumask)`, then calls `spin_unlock_irq(&desc->lock)` (re-enabling local interrupts) before `on_selected_cpus(cpu_eoi_map, set_eoi_ready, desc, 0)` copies the mask, exposing `this_cpu(scratch_cpumask)` to overwrite by preempting hardirqs (`msi_compose_msg` at `xen/arch/x86/msi.c:166`).
- Checked `domain_spin_lock_irq_desc` (`irq.c:1277-1283`) and `pirq_spin_lock_irq_desc` (`irq.c:1288-1312`): verified retry loop re-reads `pirq->arch.irq` under `desc->lock`.
- Leads produced: `X44-0144-01`, `X44-0144-02`, `X44-0144-03`, `X44-0144-05`.

## e. Reference counts, RCU domain locks, and resource leaks on teardown / error paths
- Checked `destroy_irq` (`irq.c:327-339`): `rcu_lock_domain_by_id(desc->arch.creator_domid)` is balanced by `rcu_unlock_domain(d)` on the non-NULL path.
- Checked allocations and frees in `destroy_irq` (`irq.c:348-365`), `arch_init_one_irq_desc` (`irq.c:398-412`), `init_irq_data` (`irq.c:429-444`), `request_irq` (`irq.c:1065-1077`), `prepare_domain_irq_pirq` (`irq.c:1317-1332`), `alloc_pirq_struct` (`irq.c:1395-1411`), and `pirq_cleanup_check` (`irq.c:1413-1435`).
- In `destroy_irq` (`irq.c:348-365`), raw `xfree(action)` on a bound secondary multi-MSI `irq_guest_action_t` omits `free_cpumask_var(action->cpu_eoi_map)` as well as `kill_timer(&action->eoi_timer)`.
- Leads produced: `X44-0144-03`.

## f. Error paths and state transitions that leave state half-updated
- Checked `create_irq` (`irq.c:280-312`), `arch_init_one_irq_desc` (`irq.c:398-412`), `_assign_irq_vector` (`irq.c:570-615`), `irq_ratelimit_timer_fn` (`irq.c:1020-1037`), `prepare_domain_irq_pirq` (`irq.c:1314-1333`), `init_domain_irq_mapping` (`irq.c:1359-1386`), and `flush_ready_eoi` (`irq.c:1438-1460`).
- In `_assign_irq_vector` (`irq.c:588-615`), the `move_in_progress || move_cleanup_count` fallback returns `0` without setting `desc->arch.used = IRQ_USED`.
- In `irq_ratelimit_timer_fn` (`irq.c:1027-1034`), `desc->handler->enable(desc)` runs unconditionally without checking `desc->status & (IRQ_DISABLED | IRQ_GUEST_EOI_PENDING)` after an IRQ on `irq_ratelimit_list` was unbound or disabled.
- In `flush_ready_eoi` (`irq.c:1448-1459`), popping a `ready == 1` `pending_eoi` entry after `unmap_domain_pirq`/`destroy_irq` changed `desc->handler` to `&no_irq_type` (`no_irq_type.end == NULL` on x86) skips `ack_APIC_irq()` and leaves the physical CPU's Local APIC `ISR` bit set permanently.
- Leads produced: `X44-0144-01`, `X44-0144-04`, `X44-0144-06`.

## g. Hypercall continuations, preemption, and unbounded work
- Checked all loops in `irq.c:1-1496`: `parse_irq_vector_map_param` (`73-88`), `_bind_irq_vector` (`169`), `_clear_irq_vector` (`210, 233`), `create_irq` (`270`), `destroy_irq` (`355`, `IRQ_INPROGRESS` spin), `init_irq_data` (`426-469`), `_assign_irq_vector` (`636-721`), `setup_vector_irq` (`763, 766`), `irq_move_cleanup_interrupt` (`836`), `irq_ratelimit_timer_fn` (`1027`), `end_nonmaskable_irq` (`1184`), `irq_guest_eoi_timer_fn` (`1234`), `pirq_spin_lock_irq_desc` (`1294`), `init_domain_irq_mapping` (`1368`), `flush_ready_eoi` (`1448`), and `__set_eoi_ready` (`1477`).
- Checked hardware interrupt storm protection in `irq_ratelimit_timer_fn` (`irq.c:1020-1037`): unmasking an unbound `IRQ_DISABLED` level-triggered GSI bypasses `do_IRQ`'s `IRQ_GUEST`-only ratelimiter and livelocks the physical CPU.
- Leads produced: `X44-0144-04`.

## h. `ASSERT()`-only checks and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`
- Checked all `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, and `BUG_ON` sites in `irq.c:1-1496`:
  - `release_old_vec` (`121, 124`), `_bind_irq_vector` (`158, 175`), `bind_irq_vector` (`188`), `_clear_irq_vector` (`205, 212, 221, 235`), `create_irq` (`293`), `destroy_irq` (`323`), `irq_to_vector` (`373`), `irq_get_used_vector_mask` (`508`), `_assign_irq_vector` (`585-586, 610, 676, 687, 708, 714`), `assign_irq_vector` (`731`), `irq_move_cleanup_interrupt` (`875, 890`), `irq_set_affinity` (`964`), `alloc_hipriority_vector` (`989-990`), `set_direct_apic_vector` (`997`), `free_lopriority_vector` (`1016`), `setup_irq` (`1109`), `end_nonmaskable_irq` (`1187`), `set_pirq_eoi` (`1198`), `clear_pirq_eoi` (`1207`), `irq_guest_eoi_timer_fn` (`1225, 1248`), `init_domain_irq_mapping` (`1377`), `pirq_cleanup_check` (`1433`), `flush_ready_eoi` (`1444, 1451`), `__set_eoi_ready` (`1478, 1480`), `set_eoi_ready` (`1489`).
  - `irq_move_cleanup_interrupt` (`irq.c:890`) checks `vector == desc->arch.old_vector` only via `ASSERT()`, which is compiled out in release builds (`# CONFIG_DEBUG is not set`).
  - `_clear_irq_vector` (`irq.c:205`) hits `BUG_ON(!valid_irq_vector(vector))` if a double `destroy_irq()` occurs via the `create_irq()` concurrent mapping race.
  - `destroy_irq` (`irq.c:344-365`) on a bound secondary multi-MSI vector when `pirq + 0` was unbound leaves `pirq + 1` with `pirq->arch.irq == 0` while still bound to an event channel or HVM dpci, hitting `BUG_ON(irq <= 0)` in `pirq_guest_unbind` (`irq.c:1859`) on unbind.
  - Verified `set_pirq_eoi` / `clear_pirq_eoi` (`irq.c:1198, 1207`) `ASSERT(irq < PAGE_SIZE * BITS_PER_BYTE)` is backed in release builds by `d->nr_pirqs` clamping in `io_apic.c:2523-2527` and `domain.c:1025,1142-1152`.
- Leads produced: `X44-0144-01`, `X44-0144-02`, `X44-0144-03`.

## i. Uninitialized data or padding copied to a guest
- Checked `irq.c:1-1496` for any structure or buffer copied or mapped to a guest (`set_pirq_eoi:1194-1201` and `clear_pirq_eoi:1203-1210` only set/clear 1 bit in guest-supplied `d->arch.pirq_eoi_map`; `_trace_irq_mask:129-143` zero-initializes struct `d` and is not built under `# CONFIG_TRACEBUFFER is not set`).
- Leads produced: none.

## j. 32-bit compat, PV vs HVM vs PVH paths, and state of other vCPUs
- Checked `CONFIG_PV` / `CONFIG_PV32` vector reservations in `init_irq_data` (`irq.c:451-459`), PV-only `d->arch.pirq_eoi_map` handling in `set_pirq_eoi` / `clear_pirq_eoi` (`irq.c:1194-1210`), and `is_hvm_domain(d)` gating of `d->arch.hvm.emuirq_pirq` and `struct pirq`'s `arch.hvm` union in `init_domain_irq_mapping` (`irq.c:1365`), `cleanup_domain_irq_mapping` (`irq.c:1391`), `alloc_pirq_struct` (`irq.c:1397-1408`), and `pirq_cleanup_check` (`irq.c:1424-1430`), plus all `pirq_dpci()` consumers in `xen/drivers/passthrough/x86/hvm.c` and `xen/arch/x86/domctl.c:621`.
- Checked cross-vCPU and cross-pCPU interactions in `pirq_set_affinity` (`irq.c:972-981`), `irq_move_cleanup_interrupt` (`irq.c:826-896`), `create_irq` (`irq.c:265-315`), and `irq_guest_eoi_timer_fn` (`irq.c:1260-1265`).
- Leads produced: `X44-0144-01`, `X44-0144-02`, `X44-0144-05`.

## k. XSM checks on stub-domain and driver-domain paths
- Checked XSM hooks protecting all guest-reachable paths into `irq.c:1-1496` against `xen/include/xsm/dummy.h` (`# CONFIG_XSM is not set`): `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:112`), `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:145`), `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` (`domctl.c:624`), `xsm_unbind_pt_irq(XSM_DM_PRIV, d, bind)` (`domctl.c:656`), `xsm_irq_permission(XSM_PRIV, ...)` (`domctl.c:270`), and `XSM_TARGET` event-channel / EOI operations.
- Checked `create_irq` (`irq.c:301-312`) and `destroy_irq` (`irq.c:325-342`), where `XSM_DM_PRIV` allows a PV64 stub domain to invoke `irq_permit_access(current->domain, irq)` inside `create_irq` before `d->event_lock` or `desc->lock` serializes the PIRQ mapping.
- Leads produced: `X44-0144-02`.

## l. Chunk XSA history and completeness of historical fixes
- Checked all 9 XSAs listed in `xsa-history.tsv` for `xen/arch/x86/irq.c`:
  - `XSA-36` (`668635a35e65`, per-device `used_vectors` map): checked `release_old_vec` (`113-127`), `_clear_irq_vector` (`219-223`), `destroy_irq` (`362`), `irq_get_used_vector_mask` (`485-524`), and `_assign_irq_vector` (`608-612, 629-635, 685-687, 708-717`); `destroy_irq` nulls `desc->arch.used_vectors` while `move_cleanup_count > 0` (`X44-0144-01`).
  - `XSA-46` (`545607eb3cfe`, `create_irq`/`destroy_irq` `irq_permit_access`/`irq_deny_access`, extended to `creator_domid` in `92d9101eab`): checked `create_irq` (`301-312`) and `destroy_irq` (`325-342`); unlocked `irq_permit_access` + `creator_domid` before `d->event_lock` produces `X44-0144-02`.
  - `XSA-83` (`650fc2f76d0a`, `pirq_guest_bind` error-path UAF): checked all `xfree` / `free_cpumask_var` / timer teardown paths in `1-1496`; `destroy_irq` (`348-365`) frees live `irq_guest_action_t` without `kill_timer` or `free_cpumask_var` on bound secondary multi-MSI IRQs (`X44-0144-03`).
  - `XSA-221` (`e7719a0dfac7`) and `XSA-343` (`e045199c7c9c`, `evtchn` NULL/reset races): checked `cleanup_domain_irq_pirq` (`irq.c:1354`, tests `!pirq->evtchn` under `write_lock(&d->event_lock)`).
  - `XSA-237` (`3308374b1be7`, `pci_get_pdev` domain ownership in `map_domain_pirq`): checked domain permission flow in `create_irq`/`destroy_irq` (`X44-0144-02`).
  - `XSA-356` (`ca85682e8c16`, `init_irq_data:465-469` and `irq_move_cleanup_interrupt:873-877`): verified `0x20..0x22` remain reserved in `used_vectors`; auditing `irq_move_cleanup_interrupt` (`842-892`) found the unlocked `vector_irq` read without `old_vector` / `old_cpu_mask` re-validation (`X44-0144-01`).
  - `XSA-360` (`58427889f5a4`, `pirq_cleanup_check:1432-1433`): verified `pirq_cleanup_check` (`1413-1435`) preserves `d->pirq_tree` membership until all bindings are clear.
  - `XSA-458` (`57338346f29c`, multi-vector MSI error-path locking in `map_domain_pirq`): auditing multi-vector MSI teardown into `destroy_irq` (`317-366`) found `X44-0144-03`.
- Leads produced: `X44-0144-01`, `X44-0144-02`, `X44-0144-03`.
