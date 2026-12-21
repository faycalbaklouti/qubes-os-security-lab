# Bug-Class Checklist: X44-0011 (xen/arch/x86/physdev.c:1-670)

Chunk tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue).

## a. Sizes, counts, and indices from a guest
- Checked `physdev_hvm_map_pirq` (`:48`, `:78-80`): `*index` checked `< 0 || >= NR_HVM_DOMU_IRQS` (48) before indexing `hvm_irq_dpci->girq[*index]`; `*pirq` bounds checked in `map_domain_emuirq_pirq` (`irq.c:2818`).
- Checked `do_physdev_op` (`:207` `eoi.irq >= currd->nr_pirqs`, `:291` `irq < 0 || irq >= currd->nr_pirqs`, `:329-345` `map.bus`/`map.devfn` narrowing into `pci_sbdf_t`, `:441` `set_iopl.iopl > 3`, `:457` `set_iobitmap.nr_ports > 65536` against `IOBMP_BYTES = 8192` and x86_64 canonical hole in `access_ok`, `:499` `is_extfn/is_virtfn > 1`, `:600` `setup_gsi.gsi < 0 || >= nr_irqs_gsi`).
- Checked `d->nr_pirqs >= nr_irqs_gsi` invariant (`common/domain.c:1025`) for `get_free_pirq` (`:620`).
- Leads: none.

## b. Guest-controlled array indices without nospec guards
- Checked all array/table accesses in `physdev.c`:
  - `physdev_hvm_map_pirq` (`:48`, `:63`): guest `*index` bounds-checked against `NR_HVM_DOMU_IRQS` then used directly in `&hvm_irq_dpci->girq[*index]` without `array_index_nospec()`, unlike `vioapic.c:126,229` and `event_channel.c:491`.
  - `do_physdev_op` `PHYSDEVOP_eoi` (`:220-228`): `gsi` is fetched from Xen-stored `pirq->arch.hvm.emuirq` (already validated `< NR_HVM_DOMU_IRQS` at map time), not directly from guest input on this call.
- Leads: `X44-0011-01`.

## c. Guest memory fetches, copies, and handle checks
- Checked every `copy_from_guest` and `__copy_to_guest` in `do_physdev_op` (`:204`, `:242`, `:287/:313`, `:322/:358`, `:367`, `:385/:391`, `:399`, `:412/:428`, `:438`, `:453/:456`, `:472`, `:483`, `:495`, `:516`, `:535`, `:566`, `:582`, `:596`, `:615/:636`, `:647`): each guest struct is copied once into a local variable (no double fetch); every `__copy_to_guest(arg, ...)` writes back to a handle already validated by `copy_from_guest` on the same size; `PHYSDEVOP_set_iobitmap` (`:456`) validates `guest_handle_okay(set_iobitmap.bitmap, IOBMP_BYTES)`.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `physdev_hvm_map_pirq` (`:41`, `:91`): `write_lock(&d->event_lock)` matches all writers of `hvm_irq_dpci->girq[]`.
- Checked `physdev_map_pirq` (`:125-127`) and `physdev_unmap_pirq` (`:159-163`): MSI-X mapping/unmapping mutates `pdev->msi_list` and calls `msi_free_irq()` (`list_del` + immediate `xfree`) under `d->pci_lock`/`pcidevs_lock` + `d->event_lock` without RCU synchronization against `vmsi.c:216` `msixtbl_addr_to_desc()` (which holds only `rcu_read_lock(&msixtbl_rcu_lock)`).
- Checked `PHYSDEVOP_eoi` (`:209-231`): `read_lock(&currd->event_lock)` held across `pirq_info`, `evtchn_unmask` (per-port lock), `pirq_guest_eoi`, and `send_guest_pirq` (trylock).
- Checked `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (`:280`) and `PHYSDEVOP_irq_status_query` (`:294-312`): lockless `pirq_tree` radix lookups rely on `call_rcu` freeing of radix nodes and `struct pirq` within non-preemptible hypercall context.
- Checked `PHYSDEVOP_pirq_eoi_gmfn_v1/v2` (`:255-272`): `cmpxchg` on `pirq_eoi_map_mfn` serializes setup; readers test `pirq_eoi_map`; teardown runs after domain pause (`arch/x86/domain.c:2560`).
- Checked `PHYSDEVOP_restore_msi[_ext]` (`:569`, `:585`): acquires global `pcidevs_lock()` prior to privilege check.
- Leads: `X44-0011-03`, `X44-0011-04`.

## e. Reference counts and resource lifetimes
- Checked `PHYSDEVOP_pirq_eoi_gmfn_v1/v2` (`:246-270`): `get_page_from_gfn` + `get_page_type` matched by `put_page` (`:251`) and `put_page_and_type` (`:258`, `:267`, and `domain.c:2563`).
- Checked `PHYSDEVOP_map_pirq` (`:347-354`) and `PHYSDEVOP_unmap_pirq` (`:370-377`): `rcu_lock_domain_by_any_id` paired with `rcu_unlock_domain` on all paths (`return -EINVAL` at `:334` is before lock).
- Checked `physdev_map_pirq` (`:126` -> `irq.c:3036,3064,3070` -> `irq.c:2209-2215`): when `map_domain_pirq()` returns `0` for an already-mapped target `pirq`, `allocate_and_map_msi_pirq()` skips `destroy_irq()` and permanently leaks the global host IRQ and x86 interrupt vector allocated by `create_irq()`.
- Leads: `X44-0011-02`.

## f. Error paths leaving state half-updated
- Checked `physdev_hvm_map_pirq` (`:78-80`): if `get_free_pirq()` returns `-ENOSPC`, `*pirq` holds `-ENOSPC` and `map_domain_emuirq_pirq` returns `-EINVAL` (errno mismatch only); `pirq_get_info` entries remain bounded by `d->nr_pirqs` and freed on teardown.
- Checked `physdev_unmap_pirq` (`:149-163`): for an HVM target with `has_pirq(d)`, `unmap_domain_pirq_emuirq()` runs and drops `event_lock` before `unmap_domain_pirq()` (which can fail for emuirq-only pirqs).
- Checked `PHYSDEVOP_pirq_eoi_gmfn_v1/v2` (`:264-270`): resets `pirq_eoi_map_mfn = 0` and drops page/type refs on `__map_domain_page_global` failure.
- Checked `PHYSDEVOP_get_free_pirq` (`:626-636`): if `__copy_to_guest` faults, `PIRQ_ALLOCATED` remains set only on caller's own domain and is freed on teardown.
- Checked `physdev_map_pirq` (`:126`): error-path omission of `destroy_irq()` on already-mapped pirq.
- Leads: `X44-0011-02`.

## g. Hypercall continuations and preemption
- Checked all loops and operations in `physdev.c`: no hypercall continuations; `physdev_hvm_map_pirq` iterates `hvm_irq_dpci->girq[*index]` (bounded by passthrough devices); `PHYSDEVOP_IRQ_UNMASK_NOTIFY` iterates `d->pirq_tree` (bounded by `d->nr_pirqs`, PV only); `PHYSDEVOP_get_free_pirq` scans `d->nr_pirqs`; `PHYSDEVOP_pci_mmcfg_reserved` iterates segment PCI devices (dom0 only).
- Leads: none.

## h. ASSERT-only checks and guest-reachable BUG/domain_crash/panic
- Checked `ASSERT(!is_hardware_domain(d))` (`:39`), `BUILD_BUG_ON` (`:61`), and `ASSERT(pdev->seg == info->segment)` (`:172`): none replace runtime bounds checks for untrusted callers.
- Checked callees (`unmap_domain_pirq` `BUG_ON` at `irq.c:2475-2476`, `destroy_irq` `BUG_ON` at `irq.c:323`, `send_guest_pirq` `BUG_ON(!is_hvm_domain(d))` at `event_channel.c:991`, `pirq_guest_force_unbind` `BUG_ON` at `irq.c:1892`): guarded by earlier checks in `physdev.c` and `irq.c`.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked every `__copy_to_guest` in `do_physdev_op` (`:313`, `:358`, `:391`, `:428`, `:636`): in every case, the stack struct (`irq_status_query`, `map`, `apic`, `irq_op`, `out`) is first fully populated by `copy_from_guest` from the guest's own memory before any fields are updated and copied back, preventing stack padding leaks.
- Checked `struct msi_info msi` (`:319`, `:325-345`): all fields of `sbdf`, `entry_nr`, `table_base` are initialized; `msi.irq` is written at `irq.c:3053` before use; `msi` is never copied directly to guests.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and cross-vCPU state
- Checked `xen/arch/x86/x86_64/physdev.c:1-94` (`COMPAT`, `CONFIG_COMPAT=y`, `CONFIG_PV32=n`): 32-bit HVM guests can reach `compat_physdev_op` via `hvm_physdev_op` (`hvm/hypercall.c:102`) for `PHYSDEVOP_map_pirq` and `PHYSDEVOP_unmap_pirq` (plus `eoi`/`irq_status_query`/`get_free_pirq` if `has_pirq`). Struct compatibility is compile-time checked via `CHECK_physdev_*` macros and `physdev_map_pirq_compat_t`.
- Checked PV vs HVM vs PVH dispatch (`hvm/hypercall.c:67-103`, `hypercall-defs.c:251,270`): HVM/PVH are restricted by `hvm_physdev_op`'s allowlist (blocking `set_iopl`, `set_iobitmap`, `pirq_eoi_gmfn`, `restore_msi[_ext]`, `apic_*`, `manage_pci_*`), whereas PV64 stub domains enter `do_physdev_op` directly without that allowlist.
- Checked `scope.tsv` reachability: `class G` is confirmed; PVH AppVMs reach only `map_pirq`/`unmap_pirq` (`!has_pirq`), HVM domains under Qubes defaults also have `!has_pirq` (`libxl_create.c:365`), and PV64 stub domains reach all `do_physdev_op` cases plus `XSM_DM_PRIV` paths on their target HVM domain.
- Leads: `X44-0011-01`, `X44-0011-02`, `X44-0011-03`, `X44-0011-04`.

## k. XSM checks for stub domains and driver domains
- Checked every `xsm_*` and `is_hardware_domain` gate in `physdev.c` and its callees (`dummy.h` with `CONFIG_XSM=n`):
  - `physdev_map_pirq` (`:112`) and `physdev_unmap_pirq` (`:145`): `XSM_DM_PRIV` permits a stub domain to invoke MSI/GSI map and unmap on its target HVM domain (`X44-0011-02`, `X44-0011-03`).
  - `PHYSDEVOP_restore_msi` (`:569-573`) and `PHYSDEVOP_restore_msi_ext` (`:585-588`): `pcidevs_lock()` and `pci_get_pdev(NULL, sbdf)` (`-ENODEV`) run before `pci_restore_msi_state()` checks `xsm_resource_setup_pci(XSM_PRIV)` (`-EPERM`), exposing a PCI topology oracle and global lock contention to PV64 stub domains (`X44-0011-04`).
  - `PHYSDEVOP_setup_gsi` (`:600-605`): bounds check `gsi >= nr_irqs_gsi` (`-EINVAL`) runs before `xsm_resource_setup_gsi(XSM_PRIV)` (`-EPERM`), exposing `nr_irqs_gsi` to PV64 stub domains (minor info check).
  - `PHYSDEVOP_apic_read/write`, `alloc_irq_vector`, `prepare/release_msix`, `pci_mmcfg_reserved`, `dbgp_op`, `manage_pci_*`, and `pci_physdev_op`: enforce `XSM_PRIV` or `is_hardware_domain` before privileged state access.
- Leads: `X44-0011-02`, `X44-0011-03`, `X44-0011-04`.

## l. Chunk XSA history re-check
- Checked `xsa-history.tsv` entries for `xen/arch/x86/physdev.c`:
  - `XSA-13` / `XSA-21`: historical PV/physdev privilege/validation fixes; verified `PHYSDEVOP_eoi`, `set_iopl`, `set_iobitmap`, `apic_*` gates remain intact.
  - `XSA-16` (`76ea16276c15`, `physdev_hvm_map_pirq` GSI range check at `:48`): architectural bounds check is present, but lacks `array_index_nospec()` at `:63` (`X44-0011-01`).
  - `XSA-46` (`545607eb3cfe`, guest IRQ handling): verified `map_domain_pirq` / `allocate_and_map_msi_pirq` still leak host IRQs on already-mapped pirqs (`X44-0011-02`).
  - `XSA-87` (`9c7e789a1b60`, `PHYSDEVOP_{prepare,release}_msix` XSM_PRIV): fixed at `:519`, but `PHYSDEVOP_restore_msi[_ext]` (`:561-590`) still defers `xsm_resource_setup_pci(XSM_PRIV)` until after `pcidevs_lock()` and `pci_get_pdev()` (`X44-0011-04`).
  - `XSA-237` (`db72faf69c94`, privilege on `(un)map_pirq`): HVM self-mapping/unmapping is restricted to `has_pirq` + `physdev_hvm_map_pirq` / `unmap_domain_pirq_emuirq`, while `XSM_DM_PRIV` stub-domain paths reach `X44-0011-02` and `X44-0011-03`.
- Leads: `X44-0011-01`, `X44-0011-02`, `X44-0011-03`, `X44-0011-04`.
