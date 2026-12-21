# Bug-Class Checklist — X44-0156 (`xen/drivers/passthrough/amd/iommu_intr.c:1-790`)

Scope-note check against `scope.tsv`: `class G` is accurate because a PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, etc.) directly drives `amd_iommu_msi_msg_update_ire()` -> `update_intremap_entry_from_msi_msg()` -> `alloc_intremap_entry()` / `free_intremap_entry()` / `update_intremap_entry()` via `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` (`XSM_DM_PRIV`), and HVM driver domains indirectly trigger legacy INTx IO-APIC RTE updates (`amd_iommu_ioapic_update_ire()` -> `update_intremap_entry_from_ioapic()`). However, `scope.tsv`'s generic passthrough note overstates this file's reach: `iommu_intr.c` does not perform DMA mappings or DMA/IO page fault handling (`iommu_map.c`, `iommu_init.c`), does not execute on device interrupt receipt, and guest MSI-X table MMIO traps (`vmsi.c`) do not enter `iommu_intr.c` directly. Eight of the 25 functions are boot-only `__init`, dom0-only PCI plug/unplug (`XSM_PRIV`), or console/dom0 debug keyhandler `'V'` (`XSM_PRIV`), and arbitrary `reg` values in `amd_iommu_read_ioapic_from_ire()` are reachable only from dom0 (`PHYSDEVOP_apic_read`, `XSM_PRIV`).

## a. Sizes, counts, and indices from a guest
- Checked `amd_iommu_intremap_table_order()` (`:84-89`) and `intremap_table_entries()` (`:91-95`): `PAGE_SHIFT` (12) > 4 and allocation order <= 3 (`<= 32 KiB`), so order <= `INTREMAP_MAX_ORDER` (11) and `1u << order <= 2048`; no underflow or shift overflow.
- Checked `ioapic_id_to_index()` (`:97-109`) and `get_next_ioapic_sbdf_index()` (`:111-117`): bounded by `nr_ioapic_sbdf <= MAX_IO_APICS`.
- Checked `set_rte_index()` (`:259-263`) and `get_full_dest()` (`:265-268`): 11-bit `offset < 2048` fits in `vector:8` + `delivery_mode:3`; `dest_hi:8` is cast to `unsigned int` before `<< 24`.
- Checked `amd_iommu_alloc_intremap_table()` (`:609-638`): `nr` is `0` (clamped to `2048`), `pdev->msix->nr_entries` (`<= 2048`), or `pdev->msi_maxvec` (`<= 128`); `nr * sizeof(union irte128) <= 32768`, no integer overflow.
- Checked `amd_iommu_free_intremap_table()` (`:580`): `i` bounded by `PCI_FUNC(bdf + i) && bdf + i < ivrs_bdf_entries`.
- Checked `update_intremap_entry_from_msi_msg()` (`:453-458`): signed `int *remap_index` (`-1` when unallocated) converts to `unsigned int offset` (`0xffffffff >= INTREMAP_MAX_ENTRIES`), triggering allocation; however, `:457` passes raw `bdf` instead of `req_id` into `alloc_intremap_entry()`, indexing an unallocated `ivrs_mappings[bdf]` entry for IVRS-aliased devices.
- Checked `alloc_intremap_entry()` (`:132-164`): alignment arithmetic `(slot + nr - 1) & ~(nr - 1)` (`:150`) and `(end + nr) & ~(nr - 1)` (`:157`) assumes `nr` is a non-zero power of two; when a stub domain passes `MAP_PIRQ_TYPE_MULTI_MSI` with `pirq >= 0`, `allocate_pirq()` (`xen/arch/x86/irq.c:2931-2959`) skips power-of-two rounding and forwards non-power-of-two `nr` (e.g. 3, 5, 6, 7) to `alloc_intremap_entry()`, yielding unaligned IRTE slots.
- Checked `amd_iommu_read_ioapic_from_ire()` (`:371,381`): computes `pin = (reg - 0x10) / 2` and indexes `ioapic_sbdf[idx].pin_2_idx[pin]` without checking `pin < nr_ioapic_entries[apic]`; `ioapic_guest_read()` (`xen/arch/x86/io_apic.c:2195-2208`) also omits any upper bound on `reg` (only `reg >= 0x10` is checked in `ioapic_reg_remapped()` at `io_apic.h:140`).
- Leads produced: `X44-0156-01`, `X44-0156-02`, `X44-0156-03`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `iommu_intr.c`:
  - `ioapic_sbdf[idx]` (`:102,339,352,381,385,670`): `idx` is derived from host `IO_APIC_ID(apic)`.
  - `ioapic_sbdf[idx].pin_2_idx[pin]` (`:352,381`): `pin` is host-bounded on all non-dom0 paths; arbitrary `reg` reaches `:381` only from dom0 (`PHYSDEVOP_apic_read`, `XSM_PRIV`).
  - `get_ivrs_mappings(seg)[bdf|req_id|alias_id]` (`:122,129,136,138,170,187,206,489,491,492`): `bdf` comes from `pdev->sbdf` looked up via `pci_get_pdev(d, msi->sbdf)` (`irq.c:2260`) on `d->pdev_list`, or from host `ioapic_sbdf`/`hpet_sbdf`, not a guest-indexed array lookup.
  - `table.ptr128[index]` / `table.ptr32[index]` (`:176,178,732-748`): `index` is a Xen-allocated IRTE slot (`offset`).
  - `msi_desc[i]` (`:540,552`): `nr` comes from `msi_desc->msi.nvec <= dev->msi_maxvec`.
- Leads produced: none.

## c. Guest memory double fetch / `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Searched the entire chunk (`:1-790`) for guest memory access helpers (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`, `raw_copy_*`).
- `iommu_intr.c` performs no guest memory reads or writes; all inputs arrive as Xen-internal structures already copied and validated at hypercall entry (`physdev.c`).
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `get_intremap_lock()` (`:119-124`), `update_intremap_entry_from_ioapic()` (`:285-316`), `update_intremap_entry_from_msi_msg()` (`:425-478`), `amd_setup_hpet_msi()` (`:703-713`), `dump_intremap_mapping()` (`:761-763`), and `amd_iommu_dump_intremap_tables()` (`:784-788`).
- Checked lock ordering against callers (`ioapic_lock` -> `intremap_lock`; `d->event_lock` -> `desc->lock` -> `intremap_lock`; `amd_iommu_flush_intremap()` acquires `iommu->lock` after `intremap_lock` is dropped): no lock-order inversion inside `iommu_intr.c`.
- Checked `update_intremap_entry_from_msi_msg()` (`:428-442`, `:454-478`): on teardown (`msg == NULL`), `free_intremap_entry()` clears `intremap_inuse` and `update_intremap_entry_from_msi_msg()` drops `intremap_lock` at `:432` before calling `amd_iommu_flush_intremap()` at `:436-438`, while concurrent allocations set `fresh = true` (`:464`, also `update_intremap_entry_from_ioapic:305`) and skip `amd_iommu_flush_intremap()` (`:472`, `:314`), allowing a reclaimed slot to be used with a stale cached IRTE whenever an IRT is shared.
- Checked `amd_iommu_msi_msg_update_ire()` (`:549-552`): writes `msi_desc[i].remap_index = msi_desc->remap_index + i` for `i = 1..nr-1` on `rc >= 0` (including `rc == 0` during `set_msi_affinity` holding only `desc[0]->lock`, not `desc[i]->lock`); writes the same `int` value already present (benign on x86_64).
- Checked `amd_iommu_read_ioapic_from_ire()` (`:390-405`): reads IRTE without `intremap_lock`, relying on caller's `ioapic_lock` (held by `ioapic_read_entry` and `ioapic_guest_read`, serializing against `amd_iommu_ioapic_update_ire` on dedicated IO-APIC IRTs).
- Checked `amd_iommu_free_intremap_table()` (`:566-607`): does not acquire `ivrs_mapping->intremap_lock` (can race only with console/dom0 debug key `'V'` `dump_intremap_mapping()` during dom0 PCI removal) and only zaps forward functions `bdf + i` (`:580-586`), which interacts with `find_iommu_for_device()` (`pci_amd_iommu.c:48-54`) copying function 0's pointers into an unlisted function > 0 if dom0 removes function > 0 before function 0 (dom0-only; root cause is in `pci_amd_iommu.c`).
- Leads produced: `X44-0156-04`.

## e. Reference counts
- Searched the entire chunk (`:1-790`) for page, domain, RCU, and grant reference count operations (`get_page`, `put_page`, `get_domain`, `put_domain`, `rcu_lock_domain*`, `gnttab_*`).
- None are used in `iommu_intr.c`. Checked Xen heap page and bitmap lifecycle in `amd_iommu_alloc_intremap_table()` (`:622-635`) and `amd_iommu_free_intremap_table()` (`:588-604`): on `inuse_map` OOM at `:630-634`, `tb` is freed cleanly (omitting `intremap_page_order(tb) = 0` is benign because `free_xenheap_pages()` overwrites `PFN_ORDER`).
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `update_intremap_entry_from_ioapic()` (`:298-303`) and `amd_iommu_ioapic_update_ire()` (`:354-360`): on `-ENOSPC`, lock is released, `*index` is untouched, and caller returns before `__ioapic_write_entry()`. (`rte->mask = 1` at `:301` mutates only the caller's discarded stack copy.)
- Checked `update_intremap_entry_from_msi_msg()` (`:458-462`) and `amd_iommu_msi_msg_update_ire()` (`:549-563`): on `-ENOSPC`, lock is released without mutating `*remap_index`, `*data`, `msi_desc[1..nr-1].remap_index`, or `msg`.
- Checked `amd_iommu_alloc_intremap_table()` (`:628-634`), `iov_supports_xt()` (`:644-676`), and `amd_setup_hpet_msi()` (`:688-714`): all failure paths clean up or restore sentinel values (`remap_index = -1`).
- Checked `update_intremap_entry()` (`:234-241`): `cmpxchg16b` mismatch does not retry or return an error, relying on `intremap_lock` exclusivity.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all loops in `iommu_intr.c` (`:101`, `:141`, `:153`, `:430`, `:502`, `:539`, `:551`, `:580`, `:663`, `:729`):
  - `ioapic_id_to_index()` (`:101`): <= `MAX_IO_APICS` (128).
  - `alloc_intremap_entry()` (`:141-161`): `slot` strictly increases each iteration for `nr >= 1` and terminates within `nr_ents <= 2048` steps (`nr == 0` exits immediately on iteration 1).
  - `update_intremap_entry_from_msi_msg()` (`:430`) and `amd_iommu_msi_msg_update_ire()` (`:539,551`): bounded by `nr <= dev->msi_maxvec` (<= 32 on spec-compliant hardware, <= 128 from 3-bit `QMASK`).
  - `_find_iommu_for_device()` (`:502`): bounded by host AMD IOMMU count.
  - `dump_intremap_mapping()` (`:765`): calls `process_pending_softirqs()` after each device table dump.
- No hypercall continuations or guest-controlled unbounded loops exist in this file.
- Leads produced: none.

## h. `ASSERT()`-only checks and reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Audited every `ASSERT`, `ASSERT_UNREACHABLE`, and `BUG_ON` in `iommu_intr.c` (Qubes release builds leave `CONFIG_DEBUG` unset, compiling out all `ASSERT*` checks):
  - `:128` `ASSERT( bdf < ivrs_bdf_entries )` in `get_intremap_requestor_id()`: callers validate `bdf < ivrs_bdf_entries` via `find_iommu_for_device()` (`pci_amd_iommu.c:39`).
  - `:173` `ASSERT(table.ptr && (index < intremap_table_entries(table.ptr, iommu)))` in `get_intremap_entry()`: compiled out in release builds; exposed to `table.ptr == NULL` under select+alias IVRS entries (`X44-0156-01`) and to OOB-derived `offset` in `amd_iommu_read_ioapic_from_ire()` (`X44-0156-03`).
  - `:240` `ASSERT_UNREACHABLE()` in `update_intremap_entry()`: only reachable if two writers update the same 128-bit IRTE concurrently without sharing `intremap_lock`.
  - `:394` `ASSERT(offset == (val & (INTREMAP_MAX_ENTRIES - 1)))` in `amd_iommu_read_ioapic_from_ire()`: tripped in debug builds when OOB `pin_2_idx[pin]` reads `< 2048` (`X44-0156-03`).
  - `:456` `ASSERT(nr)` in `update_intremap_entry_from_msi_msg()`: compiled out in release builds; no check for `nr == 0` or non-power-of-two `nr` (`X44-0156-02`).
  - `:491-492` `BUG_ON(ivrs_mappings[req_id].intremap_table != ivrs_mappings[alias_id].intremap_table)` in `update_intremap_entry_from_msi_msg()`: active in release builds; panics Xen if a device with both select and alias IVRS entries has distinct non-NULL IRTs on `req_id` and `alias_id` (`X44-0156-01`).
- No `domain_crash()` or `panic()` calls exist in `iommu_intr.c`.
- Leads produced: `X44-0156-01`, `X44-0156-02`, `X44-0156-03`.

## i. Uninitialised data copied to a guest
- Checked `update_intremap_entry()` (`:216-225,245-253`): designated initializers for `union irte128` and `union irte32` zero all reserved/MBZ bits (`guest_mode`, unnamed padding fields).
- Checked `amd_iommu_read_ioapic_from_ire()` (`:370-407`): `val` is initialized from `__io_apic_read(apic, reg)` and modified only with defined IRTE fields (except when OOB `pin_2_idx[pin]` occurs in `X44-0156-03`, which can disclose IRTE/heap state to dom0).
- No guest structures are copied directly from `iommu_intr.c`.
- Leads produced: `X44-0156-03` (indirect via OOB read).

## j. 32-bit compat translation, PV / HVM / PVH differences, and other vCPUs
- Checked for PV/HVM/PVH and compat paths: `iommu_intr.c` is guest-type agnostic (`CONFIG_PV32` is unset in Qubes `xen/.config`). Under Qubes defaults (`qubes-core-admin/qubes/vm/qubesvm.py:187,261-263` and `templates/libvirt/xen.xml:187-205`), PVH AppVMs have no PCI devices, while HVM driver domains (`sys-net`, `sys-usb`) run with PV64 Linux stubdoms that call `PHYSDEVOP_map_pirq` / `unmap_pirq`.
- Checked multi-vCPU concurrency: within one domain, `d->event_lock` write-lock (`irq.c:3056`, `physdev.c:160`) serializes `map_domain_pirq` and `unmap_domain_pirq`; `set_msi_affinity` can run concurrently on different vectors of a multi-MSI block (benign identical-value rewrite at `:551-552`); across domains sharing an IRT, concurrent vCPUs hit `X44-0156-04`.
- Leads produced: `X44-0156-04`.

## k. XSM checks
- Checked all entry paths into `iommu_intr.c` under Qubes default dummy XSM (`CONFIG_XSM` unset):
  - `PHYSDEVOP_apic_read` / `write` -> `xsm_apic(XSM_PRIV, ...)` (`physdev.c:387,401`, dom0 only).
  - `PHYSDEVOP_pci_device_add` / `remove` -> `xsm_resource_plug_pci` / `unplug_pci(XSM_PRIV, ...)` (`pci.c:683,840`, dom0 only).
  - `XEN_SYSCTL_debug_keys` -> `xsm_sysctl(XSM_PRIV, ...)` (dom0 only).
  - `PHYSDEVOP_map_pirq` / `unmap_pirq` -> `xsm_map_domain_pirq(XSM_DM_PRIV, d)` / `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:112,145`) + `xsm_map_domain_irq` / `xsm_unmap_domain_irq` (`irq.c:2218,2446`), intentionally allowing a PV64 stubdom to manage MSI/MSI-X on its target HVM domain's assigned PCI devices.
- No missing `xsm_*` check inside `iommu_intr.c`.
- Leads produced: none.

## l. Chunk's own XSA history (`XSA-36` / CVE-2013-0153)
- Inspected XSA-36 fix commit `94d4a1119d93` on `xen/drivers/passthrough/amd/iommu_intr.c` and its successor commits (`2ca9fbd739b8`, `8f3c86381c`, `9e0e225a3a`, `bb038f3116`, `b953a99da9`).
- Verified that XSA-36's core mitigations — per-device IRT isolation (`amd_iommu_perdev_intremap = true` default at `iommu_init.c:38`), in-place IRTE updates on affinity change (no leaked stale IRTE slots), and teardown freeing in `amd_iommu_msi_msg_update_ire()` (`:533-541`) — remain intact.
- Found two XSA-36-adjacent regressions introduced by subsequent rewrites of the XSA-36 paths:
  - `2ca9fbd739b8` introduced dynamic `alloc_intremap_entry()` and mistakenly passed `bdf` instead of `req_id` at `:457`, leaving IVRS-aliased devices crashing on NULL IRT under per-device IRT mode (`X44-0156-01`).
  - `b953a99da9` introduced `if ( !fresh )` flush skipping while `msg == NULL` teardown still clears `inuse` and releases `intremap_lock` before `amd_iommu_flush_intremap()`, allowing stale-IRTE slot reuse whenever an IRT is shared (`X44-0156-04`).
- Leads produced: `X44-0156-01`, `X44-0156-04`.
