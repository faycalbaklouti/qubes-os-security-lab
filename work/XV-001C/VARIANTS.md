# XV-001C: variants of the 14 leads of XF44-0001 to XF44-0010

No lead was refuted, so each of the 14 got one `xenidx.py similar` run on the function holding it and two `query` runs describing its code pattern (42 runs, k = 10, one index load through `tmp/xenidx_batch.py` on aws2). The raw hits are in `xenidx-runs.tsv`. I read the plausible top hits, and the code the hits pointed to, in r44, then checked newer code in upstream staging (`4d908c5ec8`) and r43. Six new locations follow, each with its own verdict. After them, per lead, are the hits I checked that hold no new location.

## LEAD V-001C-01 | xen/common/event_2l.c:36 | evtchn_2l_set_pending() and evtchn_2l_unmask() set evtchn_pending_sel through vcpu_info, which for an unregistered vCPU id of 32 or more is the shared dummy_vcpu_info

VERDICT V-001C-01: code-note

Same defect class as X44-0004-01, in the 2-level event channel code. For a vCPU with id 32 or more that has not registered a `vcpu_info` area, `vcpu_info(v, ...)` resolves to the global `dummy_vcpu_info` (`xen/common/domain.c:314-322`). `evtchn_2l_set_pending()` (lines 36-37) and `evtchn_2l_unmask()` (lines 63-64) set a bit of `evtchn_pending_sel` there, a word every such vCPU of every domain shares, and then call `vcpu_mark_events_pending()`. Reach and effect are as for X44-0004-01: it needs domains with more than 32 vCPUs, which no Qubes default has, and it leads to spurious or missed upcalls for vCPUs that run without a registered area. Unchanged in staging (lines 37 and 64) and in r43.

## LEAD V-001C-02 | xen/arch/x86/time.c:1765 | __update_vcpu_system_time() writes the time record through vcpu_info, the shared dummy for an unregistered vCPU id of 32 or more

VERDICT V-001C-02: duplicate X43-0058-01

`u = &vcpu_info(v, time)` at r44 `time.c:1765` (staging 1834, r43 1637) writes the time record into `dummy_vcpu_info` for such vCPUs. The tracker already holds this as lead X43-0058-01 (`work/XF43-0058/FINDINGS.md`, on the r43 copy).

## LEAD V-001C-03 | xen/common/domctl.c:421 | XEN_DOMCTL_iomem_permission(allow=0) leaves the p2m MMIO mappings made by XEN_DOMCTL_memory_mapping in place, so an HVM guest keeps MMIO access to a detached device's BARs

VERDICT V-001C-03: needs-lab

The MMIO counterpart of X44-0005-01. `iomem_deny_access()` (`xen/include/xen/iocap.h:35-49`) only removes the range from `d->iomem_caps` (and may call `memory_type_changed()`). `XEN_DOMCTL_memory_mapping` checks the target's permission only when adding (`xen/common/domctl.c:473`). The entries it creates are `p2m_mmio_direct`, and the guest's accesses to them go through EPT/NPT with no check of `iomem_caps`. libxl's detach revokes the BARs (`tools/libs/light/libxl_pci.c:2107-2110`) and deassigns the device (2172), and `deassign_device()` (`xen/drivers/passthrough/pci.c:894`) only moves the IOMMU context. Removing the p2m mappings is left to the device model during the unplug. A device model that skips the removal cannot do it later either: `XEN_DOMCTL_memory_mapping` with `add = 0` needs the caller's own permission (common/domctl.c:459-467), which libxl revokes next.

Reach: the device model's stub domain of an HVM qube with passthrough (`xsm_iomem_mapping(XSM_DM_PRIV, ...)`, line 441). Every passed-through device has MMIO BARs, so unlike X44-0005-01 no I/O BAR is needed. The cross-domain case still needs the user to detach the device from the running qube and attach it to dom0 or another qube while the first qube keeps running.

Effect (to be shown by a test). After the detach, the first qube can still read and write the device's registers through its old BAR GFNs. Once the device belongs to another domain, that is access to another domain's device. (Inferred, not shown: work the qube starts through those registers, DMA included, would then run in the new owner's IOMMU context.)

Decisive observation for a lab test: an HVM test qube with a passed-through device, and a device model that skips the `memory_mapping` removal at unplug. After `xl pci-detach`, a read from the qube at the old BAR GFN returns the device's register value instead of all-ones. With `guest_loglvl=all`, `xl dmesg` shows `memory_map:add` for the BAR with no matching `memory_map:remove`. A fixed hypervisor (revocation, or deassignment, drops the `p2m_mmio_direct` entries covering the range) should return all-ones or fault.

Newer code: `iomem_deny_access()` is unchanged in staging, and staging's `deassign_device()` still touches no p2m entries. r43 has the same code. Earlier reports: none. XF44-0005 names this only in its own variant notes; wave leads X44-0041-04, X44-0179-02 and X44-0204-01 concern the `memory_type_changed()` call in the same helper, a different defect; ENTRY-XEN-20261217 (`reviews.md`, item R23) marked `memory_mapping` clean.

## LEAD V-001C-04 | xen/common/domain.c:2346 | VCPUOP_register_runstate_phys_area (native here, compat at xen/arch/x86/x86_64/domain.c:77) accepts another vCPU of the caller's domain

VERDICT V-001C-04: duplicate XSA-552

The common-code and compat siblings of X44-0003-03. The XSA-552 fix `0f55dac2b9` adds `if ( v != current )` returning `-EXDEV` to exactly these two cases and to the x86 time physical area. r44 lacks it. r43 has it (`0513-xsa552-4.19-1.patch`; r43 `common/domain.c:2052-2053`).

## LEAD V-001C-05 | xen/common/domctl.c:490 | XEN_DOMCTL_set_target tells any caller whether a second domain exists and whether it is HVM, before xsm_set_target()

VERDICT V-001C-05: duplicate X44-0018-01

`get_domain_by_id()` failing gives `-ESRCH` (lines 492-496), `d == e` gives `-EINVAL` (498), and a non-HVM target gives `-EOPNOTSUPP` (500-501), all before `xsm_set_target(XSM_PRIV, ...)` at 503. It is the same pattern as X44-0005-05, in common code, and wave lead X44-0018-01 already covers it.

## LEAD V-001C-06 | xen/drivers/passthrough/iommu.c:634 | XEN_DOMCTL_get_device_group returns -EOPNOTSUPP before its XSM check for a domain without IOMMU, telling any caller which domains have passthrough

VERDICT V-001C-06: duplicate X44-0018-01

`XEN_DOMCTL_get_device_group` is dispatched before the common XSM check (`xen/common/domctl.c:531-533`). `iommu_do_domctl()` returns `-EOPNOTSUPP` when `!is_iommu_enabled(d)` (iommu.c:634-635), before `xsm_get_device_group(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:1776`). Wave lead X44-0018-01 already covers it.

## Checked hits without a new location

- X44-0002-01: `domain_soft_reset()`, `vcpu_reset()`, `arch_vcpu_reset()`, `unmap_guest_area()`, `map_guest_area()` and the p2m lock helpers. None of them takes `domain_lock` under a gfn lock, and the soft reset skips teardown only for the x86 time area.
- X44-0002-02: every caller of `page_get_owner_and_reference()` in r44 (`p2m.c:366`, `mm.c:873`, `2565` and `4396`, `hvm/emulate.c:193`, `p2m.h:1072`, `pv/ro-page-fault.c:398`, `grant_table.c:1149`, `2870` and `3622`, `page_alloc.c:1770`) handles a NULL result. Only `arch_domain_soft_reset()` relies on an `ASSERT`.
- X44-0003-01 and X44-0003-02: `put_old_guest_table()`, `vcpu_destroy_pagetables()`, `devalidate_page()`, `put_pt_page()`, and all `old_guest_table` users in `mm.c` (the comparisons at 1107, 1621, 1816, 2665 and 3589 belong to the partial-validation code and hand the references over explicitly). `MMUEXT_NEW_USER_BASEPTR` sets `old_guest_table_partial` from the result when it parks a table (mm.c:3736-3744). Only `arch_set_info_guest()` reuses a parked table without the flag, and only it stores a table into `guest_table` on a path that can fail and be retried.
- X44-0003-03: `compat_vcpu_op()` and `common_vcpu_op()`; their siblings are V-001C-04.
- X44-0004-01: `vcpu_info_reset()`, `vcpu_info_populate()`, and the remaining `vcpu_info()` writers. `common/domain.c:1941` and `vcpu_info_populate()` (2116-2126) write the newly mapped area, not the dummy. Of the `evtchn_upcall_mask` writers, the PV ones (`pv/iret.c`, `pv/emul-priv-op.c`) never see the dummy, because a PV vCPU cannot start on it (`common/domain.c:2160`). The one HVM vCPUs reach, `local_event_delivery_enable()` through `vcpu_block_enable_events()` (`common/sched/core.c:1443-1445`, from `SCHEDOP_block` and HLT at `hvm/hvm.c:1749`), only ever writes 0, the value the dummy always holds, since `local_event_delivery_disable()` has no caller.
- X44-0005-01: `g2m_portio_accept()`/`write()`, PV `guest_io_okay()` and `admin_io_okay()` (these check `ioports_access_permitted()` on every access, so PV is not affected), and `vpci_mmcfg_deny_access()` (hardware domain build only). The MMIO counterpart is V-001C-03.
- X44-0005-02: `pt_irq_destroy_bind()`, `pirq_guest_bind()`, `physdev_map_pirq()`, `map_domain_pirq()` and `evtchn_bind_pirq()`. State they create for a dying domain is released by `free_domain_pirqs()` and the pirq tree teardown at destruction. Only `hvm_irq_dpci` is left behind, which is XSA-509 itself.
- X44-0005-03: `pci_clean_dpci_irq()` returns `-ERESTART` (hvm.c:1035), the correct pattern. The `pirq_guest_bind()` retry loop (`xen/arch/x86/irq.c:1719-1729`) re-enables interrupts on every pass and waits for a release that IPIs and other CPUs complete, so it cannot wait on its own CPU. `vcpu_sleep_sync()` waits for another CPU's scheduler.
- X44-0005-04: `mp_register_gsi()`, `gsi_vioapic()`, `io_apic_gsi_base()`, `apic_pin_2_gsi_irq()` and the printk helpers. The other pre-XSM log lines in `arch_do_domctl()` (domctl.c:698 and 706) use `XENLOG_G_ERR`, which release builds rate-limit (`xen/drivers/char/console.c:155`).
- X44-0005-05: the common-code siblings are V-001C-05 and V-001C-06. The argument checks of `XEN_DOMCTL_iomem_permission` and `XEN_DOMCTL_memory_mapping` before their hooks (common/domctl.c:405-441) give the existence answer that `EVTCHNOP_bind_interdomain` already gives, plus, for `memory_mapping`, the host's `paddr_bits`; both are part of X44-0018-01.
- X44-0007-01: `compat_arch_memory_op()` refuses both MFN lists (`!opt_pv32`). In `arch_memory_op()`, `XENMEM_machine_memory_map` and the PoD target calls check `XSM_PRIV`, and `XENMEM_get_mfn_from_pfn` (Qubes patch 1200) checks `is_hardware_domain()` (mm.c:4712-4713). The lock leaks on that function's error exits (no `put_gfn()` on the `INVALID_MFN` exit at 4739-4741, no `rcu_unlock_domain()` on the returns at 4723-4724 and 4727-4728) are already wave lead X44-0114-02 and tracker item C-02; its only user is the Intel GVT-g support, which is off by default.
- X44-0008-01: `hypercall_xlat_continuation()`, `do_multicall()` and the PV and HVM multicall entries. No other continuation changes the hypercall number.
- X44-0010-01: `copy_to_guest_ll()`, `clear_guest_pv()` (operands fully declared), the `get_unsafe_asm`/`put_unsafe_asm` fixups, and the `.fixup` blocks of `i387.c:65-100`, which save and restore the full `rax`. `copy_from_unsafe_ll()` is the same source text compiled through `lib/copy-unsafe.c` and is covered by the lead itself.
