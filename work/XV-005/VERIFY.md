# XV-005: second review of the leads in X44-0038 to X44-0047

VERDICT X44-0038-01: duplicate X44-0108-01
VERDICT X44-0038-02: code-note
VERDICT X44-0038-03: code-note
VERDICT X44-0038-04: code-note
VERDICT X44-0038-05: code-note
VERDICT X44-0038-06: code-note
VERDICT X44-0038-07: refuted
VERDICT X44-0039-01: duplicate XSA-549 (CVE-2026-142566; tracker advisory 02/45; XV-006 X44-0050-01)
VERDICT X44-0039-02: needs-lab
VERDICT X44-0039-03: duplicate XSA-510 (CVE-2026-79602; XV-004 X44-0031-01)
VERDICT X44-0039-04: duplicate ENTRY-XEN-20261217 (tracker work/ENTRY-XEN-20261217/FINDINGS.md:99)
VERDICT X44-0040-01: duplicate tracker advisory 02/37 S1B-01 (XEN-RECHECK-20261221 item 4)
VERDICT X44-0040-02: needs-lab
VERDICT X44-0040-03: code-note
VERDICT X44-0040-04: code-note
VERDICT X44-0041-01: code-note
VERDICT X44-0041-02: duplicate X44-0037-02
VERDICT X44-0041-03: code-note
VERDICT X44-0041-04: code-note
VERDICT X44-0041-05: code-note
VERDICT X44-0041-06: duplicate XKe2e2-xen-xen-hvm-mtrr-save (JUDGE-QUEUE held)
VERDICT X44-0042-01: code-note
VERDICT X44-0044-01: duplicate X44-0048-02
VERDICT X44-0044-02: code-note
VERDICT X44-0044-03: code-note
VERDICT X44-0044-04: code-note
VERDICT X44-0044-05: code-note
VERDICT X44-0044-06: duplicate X44-0048-01
VERDICT X44-0044-07: code-note
VERDICT X44-0044-08: code-note
VERDICT X44-0044-09: code-note
VERDICT X44-0044-10: code-note
VERDICT X44-0044-11: code-note
VERDICT X44-0046-01: code-note
VERDICT X44-0046-02: code-note
VERDICT X44-0046-03: duplicate X44-0035-01
VERDICT X44-0047-01: duplicate X44-0048-01
VERDICT X44-0047-02: code-note

## What I checked against

Line numbers are r44 (Xen 4.22.0 with the qubes-vmm-xen `main` queue 9b0525df4bcc) unless another tree is named. r43 is Xen 4.19.6 with `release4.3` 60777e871b5a (4.19.6-9). Newer code is QubesOS/xen `dev-qubes` 119f9b8f47 (22 Nov 2026, `4.23-dev-636`). Every lead line is present in all three trees except 44-09 (changed in dev-qubes) and 41-04 (r43 has the older, correct condition).

These Qubes defaults decide reach:

- XSM is off, so the dummy policy applies (`xen/include/xsm/dummy.h`).
- CONFIG_DEBUG is off, so `ASSERT()` is compiled out. PV32 and shadow paging are off.
- AMD_SVM, INTEL_VMX, ALTP2M and VM_EVENT are built, because the package `.config` leaves them at their Kconfig defaults (`xen/arch/x86/hvm/Kconfig:18,27,66`, `xen/common/Kconfig:179`).
- AppVMs are PVH. sys-net and sys-usb are HVM, each with a PV64 Linux stub domain that has one vCPU (`tools/libs/light/libxl_dm.c:2085`).
- libxl creates domains with altp2m disabled and 0 views (`libxl_create.c:485-492`), with nested HVM off, and with HVM PIRQs off for new domains (`libxl_create.c:365`; they're on only for restored domains, `:2465`). No Qubes repository on the lab host sets altp2m, nested HVM or pirq.

I applied two rules, and the orchestrator can remap them if it reads the categories differently:

1. If the code is wrong but no untrusted domain can reach it under these defaults, because reaching it needs a setting only dom0 chooses (altp2m, nested HVM, HVM PIRQs, vm_event monitoring), I wrote code-note and named that setting. I kept `refuted` for code that isn't wrong and for values that can't get there in any configuration. Where a code-note would hit Xen or the host once someone enables the setting, the reasoning says so.
2. A missing `array_index_nospec()` behind an architecturally correct bounds check is a code-note when the speculatively loaded value only feeds a compare, a branch or a store, and no later load uses it as an address. XSA-289 describes a usable Spectre v1 gadget as a load followed by a second action that depends on the loaded content. A branch on one byte is at most a one-bit channel, so I treat these sites as hardening.

## X44-0038 (hvm.c 4457-5464: altp2m and memory-type hypercalls)

### X44-0038-01 | hvm.c:5054 | hvmop_get_mem_type()

`hvmop_get_mem_type()` takes an RCU reference on any domain (5037) and passes `XSM_TARGET` (5041), which allows the domain itself, its stub domain and dom0. It then reads the type with `get_gfn_query_unlocked()` (5054). That helper walks the host p2m without the p2m lock (`p2m.h:541-548`, `p2m.c:306`).

The unlocked query is the documented snapshot interface (comment at 5049-5053), and `ept_next_level()` reads each entry once for lockless callers. The `is_dying` check the lead asks for wouldn't close anything, because teardown can start right after it.

The only memory-safety question is a walk that runs during the target's teardown. `p2m_teardown()` clears the root first (`p2m-basic.c`, `clear_domain_page` on the root) and returns the other tables to the domain's paging pool. `hap_teardown()` gives the pool back to the heap only after every p2m of the domain is torn down (`hap.c:603-634`). So a walk would have to read the root before the clear and then stall between two level reads until a lower table reached the heap and was reused. The stub domain can still be running then: libxl starts the stub-domain and guest destroys at the same time (`libxl_domain.c:1115-1135`), and XSA-509 shows a device model acting on its dying target. So the window exists, but it belongs to every unlocked p2m query on a foreign domain, not to this function.

X44-0108-01 raises exactly this at its source (`p2m.h:541`, unlocked walk racing `p2m_teardown`). The code is the same in r43 (5061) and dev-qubes (5069).

### X44-0038-02 | hvm.c:4600 | do_altp2m_op() on a dying domain

`do_altp2m_op()` (4557-4924) has no `is_dying` check. `hap_teardown()` sets `altp2m_active` false and frees `altp2m_eptp` with `FREE_XENHEAP_PAGE()`, which leaves the pointer NULL (`hap.c:594-601`). `HVMOP_altp2m_set_domain_state` is allowed while altp2m is inactive (4611-4613). It calls `p2m_init_altp2m_by_id(d, 0)` (4663), which reads `d->arch.altp2m_eptp[idx]` (`altp2m.c:411-412`), so it would dereference NULL in Xen after teardown.

Reaching it needs a mode other than disabled and `nr_altp2m != 0` (4619-4631). Both come only from the createdomain configuration (`hvm.c:684-692`, `domain.c:900`). A guest can't set `HVM_PARAM_ALTP2M` (4155 returns `-EEXIST`, and 4287 needs `XSM_PRIV`), and SVM hosts don't support altp2m. In external or limited mode, the stub domain (`XSM_DM_PRIV`) could make this call on its dying target and crash Xen. That needs dom0 to create the domain with altp2m, so it's a code-note under rule 1. Same in r43 (4695) and dev-qubes (4678).

### X44-0038-03 | hvm.c:4658 | set_domain_state without a lock

`set_domain_state` (4643-4681) flips `altp2m_active` after `domain_pause_except_self()` without any lock. A caller that is a vCPU of the target is serialised with everyone else by the pause. A foreign `domain_pause()` waits for that vCPU to leave Xen, and a self caller takes `hypercall_deadlock_mutex` with a trylock.

Two callers can only be inside this section together if both are foreign. That needs two stub-domain vCPUs (libxl gives one) or dom0. Then the losing caller turns altp2m off again (4676-4677) while the winner initialises the vCPUs, and the target's altp2m bookkeeping becomes inconsistent. veinfo page references still have one owner each (`cmpxchg` and `xchg` at `altp2m.c:91,117`) and are dropped when the vCPU is destroyed (`hvm.c:1695`), so I found no reference leak. This is a code-note: dom0 has to be one of the racers, altp2m has to be on, and the effect stays in the target's altp2m state.

### X44-0038-04 | hvm.c:4700 | d->vcpu[] index without domain_vcpu()

`enable_notify` and `disable_notify` check `vcpu_id < max_vcpus` (4688, 4710) and then index `d->vcpu[]` directly (4700, 4722). `get_p2m_idx` uses `domain_vcpu()` instead (4886).

A NULL dereference is impossible: `XEN_DOMCTL_max_vcpus` creates every vCPU below `max_vcpus` (`domctl.c:713-720`) before the toolstack unpauses anything. What's missing is `array_index_nospec()`. The speculative path loads a vCPU pointer that `altp2m_vcpu_enable_ve()` then dereferences, which is a real gadget shape. But it's reachable only in limited or mixed altp2m mode on VMX with #VE, so it's a code-note under rule 1. `domain_vcpu()` is the one-line fix.

### X44-0038-05 | hvm.c:4828 | long continuation index stored in int rc

`rc` is an `int` (4563), but `p2m_set_mem_access_multi()` returns a `long` whose positive value is the next index (`mem_access.c:368,412`). For `nr` above 2^31, a large index turns negative, so `rc > 0` (4834) is false and the caller gets a meaningless negative error instead of a continuation. The work already done stays done. Restart points are multiples of 64 (`mem_access.c:410`), so the value can't become `-ERESTART` by accident, and `compat_altp2m_op()` passes it through unchanged (5001). Only the caller's own request is affected, and reach is as for 38-02. Code-note.

### X44-0038-06 | hvm.c:4757 | GFN clamped with a byte address

`max_phys_addr` is `(1 << maxphysaddr) - 1`, a byte address, but it clamps `last_gfn` (4757-4760). The correct bound would shift it right by `PAGE_SHIFT`. So a caller can make `p2m_set_suppress_ve_multi()` run over GFNs above the guest's address width. That loop is preemptible (`altp2m.c:714`), and for view 0 it writes entries in the target's own p2m (704-706). The cost lands on the caller's time and the target's p2m pool. Reach is as for 38-02. Code-note.

### X44-0038-07 | hvm.c:4991 | compat double read

`compat_altp2m_op()` reads the request (4968), and for every command except `set_mem_access_multi` it hands the guest pointer to `do_altp2m_op()`, which reads it again (4991, 4569). A 32-bit caller can change `cmd` between the two reads and have its request parsed in the native layout.

Nothing follows from that. The structure sizes match (`CHECK_SIZE_` at 4935), both reads come from the caller's own memory, and `copy_from_guest()` resolves the handles of the native layout in the caller's own address space. An HVM caller can send the native form anyway by running in 64-bit mode. PV32 is off, so only HVM callers take the compat path, and altp2m must be on as well. Refuted.

## X44-0039 (intercept.c, io.c)

### X44-0039-01 | intercept.c:35 | MMIO access past the handler range

`hvm_mmio_accept()` calls `domain_crash()` when the last byte of an access lies outside the handler, then still returns 1 (33-39). So `hvm_process_io_intercept()` calls the handler for every element, and `vioapic_read()` and `vioapic_write()` dereference the NULL that `addr_vioapic()` returns (`vioapic.c:146-147,359-360`; the `ASSERT` is compiled out). Any HVM guest reaches this with a rep MMIO access that starts in the vIO-APIC window and runs past its end.

This is XSA-549 (CVE-2026-142566, public 11 Dec 2026). The fix makes the accept function return false (`xsa549.patch`). r44, r43 and dev-qubes 119f9b8f47 still have the old code. Neither qubes-vmm-xen `main` (9b0525df4bcc, 8 Dec) nor `release4.3` (60777e871b5a, 15 Dec) carries `xsa549.patch`, and the Qubes XSA tracker marks XSA-549 "No". Earlier records: tracker advisory 02/45 (`45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`) and XV-006's verdict on X44-0050-01.

### X44-0039-02 | intercept.c:253 | handler published before it is filled

`hvm_next_io_handler()` increments `io_handler_count` before the caller fills the slot (253). `msixtbl_init()` writes `type` and `ops` only after it returns (`vmsi.c:735-740`). The array starts zeroed (`hvm.c:636`), so until those two stores land, the new slot reads as `IOREQ_TYPE_PIO` (0) with `ops` NULL. Meanwhile `hvm_find_io_handler()` on another vCPU walks up to the current count and calls `ops->accept` (223-233), with no lock or barrier between them.

`msixtbl_init()` runs from `assign_device()` (`pci.c:1620`, then `msi.c:15`) without pausing the domain, and only for the first MSI-X device of a domain (`vmsi.c:729`). Devices assigned when the domain is created arrive while it's still paused. A running HVM qube hits this path when dom0 hot-attaches its first MSI-X device (`qvm-pci attach`), and the guest only has to keep its vCPUs doing port I/O, or MMIO, that no earlier handler accepts. The result would be a call through a NULL `ops` pointer, which crashes the host.

The count overflow past `NR_IO_HANDLERS` in the same lead is unreachable for a domU, which registers 16 or 17 handlers (already recorded in ENTRY-XEN-20261217 `FINDINGS.md:100`). The publication-order race isn't recorded anywhere I found.

What a test should observe: run an HVM guest whose vCPUs loop on `IN` from an unemulated port, hot-attach an MSI-X device for the first time in that boot, and repeat over many guest boots. Some attaches should end in a Xen fatal page fault in `hvm_find_io_handler()` with a NULL call target. A debug build that delays between the increment and the two stores should make it happen every time. Same in r43 (262) and dev-qubes (253).

### X44-0039-03 | io.c:193 | X86EMUL_RETRY reaches BUG()

`g2m_portio_read()` and `g2m_portio_write()` return `X86EMUL_RETRY` when the port mapping disappears between accept and access (183-249). `hvm_process_io_intercept()` passes that up (`intercept.c:197-212`), and `hvmemul_do_io()`'s switch has no case for it, so it ends in `default: BUG()` (`emulate.c:308-453`).

This is XSA-510 (CVE-2026-79602, public 8 Sep 2026). Fix 62aff07326 adds `case X86EMUL_RETRY:`. r44 and r43 don't have it, neither queue carries `xsa510.patch`, and the Qubes XSA tracker marks XSA-510 "No". Earlier records: XV-004's verdict on X44-0031-01, and ENTRY-XEN-20261217 `FINDINGS.md:103`.

### X44-0039-04 | intercept.c:308 | assignment instead of comparison

`relocate_portio_handler()` assigns the size instead of comparing it (308). Both callers pass the size the handlers were registered with, 4 and 4 (`pmtimer.c:326-333`), so behaviour doesn't change. The race in the lead is between the guest's own vCPUs and its own `HVM_PARAM_ACPI_IOPORTS_LOCATION` change; see 41-05, where the effect stays inside the guest. ENTRY-XEN-20261217 already records the typo with no runtime effect (`FINDINGS.md:99`).

## X44-0040 (irq.c, mmio.c)

### X44-0040-01 | irq.c:96 | PCI device and INTx from bind_pt_irq used unchecked

The stub domain may use `XEN_DOMCTL_bind_pt_irq` on its target (`XSM_DM_PRIV`). `irq_access_permitted()` also passes, because libxl adds the device to the stub domain as well and grants it the IRQ (`libxl_pci.c:1405`, through `do_pci_add()` for the stub domain at 1652-1655). XSA-77 lists `bind_pt_irq` among the domctls written for semi-trusted callers.

`pt_irq_create_bind()` stores `u.pci.device` and `u.pci.intx` (both `uint8_t`) without checking them (`passthrough/x86/hvm.c:441-443`). `__hvm_pci_intx_assert()` and `__hvm_pci_intx_deassert()` only `ASSERT` the range (96, 131) and then set or clear bit `device*4+intx` in `pci_intx` (98, 133). That reaches bit 1275, which is byte 159 of a 116-byte `struct hvm_irq` (`hvm.c:639`). The range covers the `dpci` pointer at offset 56 and `nr_gsis` at 64, and it runs past the end of the allocation. The dm_op that drives the same wires checks `device > 0x1f || intx > 3` (`dm.c:72`). dev-qubes still copies the fields unchecked (451).

Earlier record: our tracker advisory 02/37 (`37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md`, item S1B-01), reported to the Xen security team on 10 Dec. XEN-RECHECK-20261221 item 4 lists it as unfixed upstream, in R4.3 and in R4.4.

### X44-0040-02 | irq.c:342 | dpci freed while the link route uses it

`hvm_set_pci_link_route()` holds only `irq_lock`. It tests `hvm_irq->dpci` and then clears and sets bits in `hvm_irq->dpci->isairq_map` (334-350). `arch_pci_clean_pirqs()` sets `dpci` to NULL and frees it while holding only `event_lock` (`passthrough/x86/hvm.c:1048-1063`), called from `pci_release_devices()` in `domain_relinquish_resources()` (`domain.c:2483`). The stub domain reaches the first function with `XEN_DMOP_set_pci_link_route` (`dm.c:483-490`), and dm_op doesn't refuse a dying domain (`dm.c:355`; only `track_dirty_vram` checks, at `dm.c:54`).

The attacker is the stub domain of an HVM qube with a PCI device (sys-net, sys-usb), acting during its target's teardown. XSA-509 covers the same situation, a device model acting on its dying target after PCI cleanup, but its fix (328a146143, "disallow pt_irq_create_bind() on dying domains") covers only `pt_irq_create_bind()`. r44 doesn't carry even that fix; dev-qubes does. libxl starts the stub-domain and guest destroys at the same time (`libxl_domain.c:1115-1135`) and pauses the stub domain only after its own PCI teardown (1250).

The effect would be a bit write into freed memory, or a NULL dereference when the pointer is read again after the free. `clear_bit()` and `set_bit()` clobber memory, so each later use reloads the field.

What a test should observe: a stub domain loops `XEN_DMOP_set_pci_link_route` on its target, alternating between two non-zero ISA IRQs on a link with a bound device, while dom0 destroys the target. On a debug build that should show either a fatal page fault in `hvm_set_pci_link_route()` or xmalloc pool corruption reported later. Same in r43 (344) and dev-qubes (346).

### X44-0040-03 | irq.c:458 | irq_lock taken twice on one CPU

`physdev_map_pirq()` lets an HVM guest map an emulated-IRQ pirq only while the guest uses vector callbacks. Its comment says why: otherwise the code deadlocks on `irq_lock`. But `hvm_set_callback_via()` (418-490) lets the guest switch away from vector callbacks later without unmapping those pirqs. After the switch, this chain spins the pCPU forever:

1. `hvm_isa_irq_assert()` takes `irq_lock` (214).
2. `assert_gsi()` calls `send_guest_pirq()` (33).
3. That leads to `vcpu_mark_events_pending()` and `hvm_assert_evtchn_irq()` (304-323), with local IRQs still on.
4. `hvm_set_callback_irq_level()` takes `irq_lock` again (253).

Reaching it needs `has_pirq(d)`. libxl turns HVM PIRQs off for new domains (`libxl_create.c:365`). Without them a guest has no way to map an emulated pirq: the self-map path in `physdev_map_pirq()` needs `has_pirq()`, and otherwise `XSM_DM_PRIV` refuses the guest. No Qubes repository sets pirq. With PIRQs on, any HVM guest could hang a pCPU, so that configuration would need a lab check. Code-note under rule 1. dev-qubes doesn't change these functions; only `hvm_domain_use_pirq()` gained a `has_pirq()` test.

### X44-0040-04 | irq.c:462 | gsi index without array_index_nospec()

`hvm_set_callback_via()` checks `gsi < nr_gsis` (462) and then increments `gsi_assert_count[gsi]` (465). `block_speculation()` runs earlier, before the call (`hvm.c:4222`). Speculatively, one byte up to 207 bytes past the array is read and decides a branch, and nothing uses it as an address. Code-note under rule 2, the same class as X44-0050-04, which XV-006 also made a code-note.

## X44-0041 (mtrr.c, nestedhvm.c, pmtimer.c)

### X44-0041-01 | mtrr.c:233 | partly covered superpage gets one type

For `order > 0`, `mtrr_get_type()` ANDs each variable MTRR's mask with the page mask (233). So an MTRR that covers only part of a superpage still matches, and with a single match the function returns that MTRR's type (255-256). It should return -1, which makes the caller split the page (comment at 176-177). The rest of the superpage gets the MTRR's type instead of its own. This only matters for domains whose memory types follow guest MTRRs, which needs an IOMMU or I/O capabilities (`p2m-ept.c:512-513`: sys-net, sys-usb), and the wrong type lands on the guest's own memory. Code-note. Same in r43 and dev-qubes.

### X44-0041-02 | mtrr.c:449 | MTRR MSR index without array_index_nospec()

The index comes from the MSR number (`hvm.c:3744`) and is bounded by the VCNT check (3745, and again at `mtrr.c:443`). Then `var_range_base[index]` is read and compared (449) without `array_index_nospec()`, and the speculative value only feeds that compare. The fixed-range `row` is set by each MSR case (`hvm.c:3720-3739`) and is always in bounds. X44-0037-02 is the same index flow at the caller, and XV-004 made it a code-note.

### X44-0041-03 | mtrr.c:221 | fixed-range index from the address

The fixed-range index is computed from `pa` under range branches (195-222). With a mispredicted branch, a larger index reads one byte past `fixed_ranges[]` and returns it as a type, which callers only compare (`p2m-ept.c:572-590`). There's no second load. Code-note under rule 2.

### X44-0041-04 | mtrr.c:791 | memory type changes skipped for IOMMU-only domains

The condition in `memory_type_changed()` now starts with `cache_flush_permitted(d)` (791), and that test also gates `p2m_memory_type_changed(d)` (792). `epte_get_entry_emt()` still follows guest MTRRs when `is_iommu_enabled(d) || cache_flush_permitted(d)` (`p2m-ept.c:512-513`). So for a domain with an IOMMU context but no I/O capabilities, MTRR writes, pinned cache attributes (`mtrr.c:691`) and capability changes no longer recompute the memory types. The deny paths call `memory_type_changed()` only when `cache_flush_permitted(d)` is already false (`iocap.h:43-46`, `asm/iocap.h:43-45`), so those calls never do anything.

Upstream commit 2d779cabdd ("x86/hvm: reduce the need to flush caches in memory_type_changed()", 15 May 2025) introduced this. It meant to narrow the cache flush, but by replacing the first test it also dropped the recalculation. r43's version gates on `is_iommu_enabled(d) || cache_flush_permitted(d)` and is correct. dev-qubes is the same as r44. The effect is stale memory types on the domain's own mappings, for example a qube after its last PCI device is detached. Code-note.

### X44-0041-05 | pmtimer.c:315 | port relocation without a lock

`pmtimer_change_ioport()` moves both handlers (323-334), and `hvm_set_param()` records the new location only afterwards (`hvm.c:4377`), with no lock. Meanwhile `handle_evt_io()` derives the register offset from the recorded location (154-157). The guest's own vCPUs can leave handlers and parameter disagreeing. Then `addr` is out of range: writes reach the default case, and `data >>= 8 * addr` (197) shifts by more than 31, which is undefined in C, though the result only goes back to the guest. The guest can repair it by setting the parameter again. Code-note, because the effect stays in the calling guest.

### X44-0041-06 | mtrr.c:723 | saved MTRR pairs all copy entry 0

`hvm_save_mtrr_msr()` copies `m->var_ranges->base` and `->mask`, which are entry 0, into every saved pair (721-725). Only dom0's `XEN_DOMCTL_gethvmcontext` path reaches it, and Qubes doesn't save or migrate qubes. Earlier records: held judge item XKe2e2-xen-xen-hvm-mtrr-save, with its proof under tracker `proofs/xen__staging-rfc-e2e-2026-12-12/xen-hvm-mtrr-save-1`, and ENTRY-XEN-20261217 `FINDINGS.md:106`. Same in r43 (713) and dev-qubes (723).

## X44-0042 (rtc.c, stdvga.c)

### X44-0042-01 | rtc.c:659 | CMOS index without array_index_nospec()

`cmos_index` is masked to 0..127 (482-483) and checked against `RTC_CMOS_SIZE` under `s->lock` before every use (488, 659), and the default cases read `cmos_data[cmos_index]` (494, 698). With a mispredicted check, one byte up to 113 bytes past the 14-byte array is read, inside the domain's own RTC state, and it's only returned or compared, with no second load. Code-note under rule 2. Same in r43; dev-qubes is the same code at other lines.

## X44-0044 (nestedsvm.c 1-1492)

Nested SVM runs only when the domain was created with nested virtualisation on an AMD host. Xen's SUPPORT.md calls x86 nested HVM "Experimental" (860-867), which puts it outside Xen's security support. libxl leaves it off and no Qubes repository turns it on. So every defect below is at most a code-note under rule 1. I marked the ones that would hit Xen or the host if someone enabled nested HVM.

### X44-0044-01 | nestedsvm.c:904 | BUG() on unknown exit codes

`nsvm_vmcb_guest_intercepts_exitcode()` calls `BUG()` on exit codes outside its ranges (902-905). Xen's own RDPRU intercept, merged into the L2 VMCB (396-397), produces such a code, and so does a #CP exception. dev-qubes replaces the `BUG()` with `domain_crash()`. X44-0048-02 reports the same `BUG()` with the same triggers; XV-006 made it a code-note.

### X44-0044-02 | nestedsvm.c:464 | EFER read twice from the L1 page

`nsvm_vmcb_prepare4vmrun()` reads `ns_vmcb->_efer` twice from the live L1 page (464-465). If another L1 vCPU clears SVME in between, `hvm_set_efer()` sees SVME cleared (r44 `hvm.c:2165-2167`) and calls `nestedhvm_vcpu_reset()`. That unmaps `nv_vvmcx` (`nestedhvm.c`), while `prepare4vmrun` keeps using its local `ns_vmcb` (472 onwards, 591-594), so it reads and writes through a released global mapping.

dev-qubes ignores SVME being cleared only in guest mode, but `prepare4vmrun` runs before guest mode is entered (682), so the race remains there. The lead's second path, L2 clearing SVME with WRMSR, is closed in dev-qubes. The same double read exists for `_cr4` and `_cr0` (472-481). With nested HVM on, this would be use of a stale Xen mapping: a host crash, or corruption of whatever page reuses the slot. It would need a lab check in that configuration.

### X44-0044-03 | nestedsvm.c:422 | L1 controls copied into the hardware VMCB

`prepare4vmrun` copies the L1 VMCB's `_vintr` whole (422-423) and ORs `virt_ext` into the L2 VMCB (438-439). `svm_vmcb_isvalid()` checks neither (`vmcb.c:323`). `_general3_intercepts` isn't merged at all (388-397), so Xen's bus-lock intercept is lost for L2. On hardware with AVIC, an AVIC enable bit from L1 would run L2 with AVIC table pointers that Xen never set, which are zero. That AVIC case would need a lab check if nested HVM were enabled. Same in dev-qubes.

### X44-0044-04 | nestedsvm.c:950 | VMSAVE into the L1 VMCB at the wrong time

`nsvm_vmcb_prepare4vmexit()` always VMSAVEs into the L1 VMCB (950). After a context switch, the CPU holds Xen's host VMSAVE state, and `vmcb_sync_state` stays `vmcb_needs_vmload` until `svm_vmenter_helper()`. A nested vmexit delivered in between, on the resume path where `nsvm_vcpu_switch()` runs before that VMLOAD, stores Xen's per-CPU TR, STAR, LSTAR and SYSENTER values in L1's VMCB. Xen doesn't randomise its addresses, so these aren't secrets, but L1 gets broken state. Code-note.

### X44-0044-05 | nestedsvm.c:692 | VMRUN error path

When `prepare4vmrun` fails late (`NSVM_ERROR_VMENTRY`, 587), `nsvm_vcpu_vmrun()` has already entered guest mode (682), injects #UD and returns 1 (692-699). `nsvm_vcpu_switch()` then delivers a nested vmexit with whatever `ns_vmexit.exitcode` still holds (1383, 1394-1395) and ignores a `FATALERROR` result. The effects stay in L1's nested state. Code-note.

### X44-0044-06 | nestedsvm.c:26 | old VMCB mapping dropped before the new one works

`nestedsvm_vmcb_map()` drops the current mapping before it knows the new one will work (26-46), so on failure `nv_vvmcx` is left NULL. It doesn't check alignment either (37). L2's VMLOAD and VMSAVE reach it through `nsvm_get_nvmcb_page()` (`svm.c:2144`) while the vCPU is in guest mode. X44-0048-01 reports the resulting NULL `nv_vvmcx`; XV-006 made it a code-note.

### X44-0044-07 | nestedsvm.c:339 | nested page table root written without clearing its clean bit

`nestedsvm_vmcb_set_nestedp2m()` writes `n2vmcb->_h_cr3` directly (339). The accessor `vmcb_set_h_cr3()` (`VMCB_ACCESSORS(h_cr3, np)`, `vmcb.h:610`) would also clear the NP clean bit. When the call comes from `nsvm_vcpu_switch()` after a nested p2m flush (1407-1408), `svm_vmexit_handler()` has already marked every field clean, so the hardware may keep using the old nested page table root. The old root belongs to the same L1 domain. Code-note.

### X44-0044-08 | nestedsvm.c:207 | CR values written before the set functions run

`hostrestore` and `prepare4vmrun` store `guest_cr[4]` and `guest_cr[0]` before calling `hvm_set_cr4()` and `hvm_set_cr0()` (207-221, 472-485), so those functions compare the new value with itself. CR4 is also restored before CR0, so the CR4.CET check runs against the old CR0.WP. Errors are logged and ignored. This is L1's own control-register state. Code-note.

### X44-0044-09 | nestedsvm.c:833 | multi-byte IOPM check stops early

`nsvm_vmcb_guest_intercepts_ioio()` stops at the first port whose bit is clear (832-834). So a 2- or 4-byte access is passed to L1 only when every byte is intercepted, while the IOPM intercepts it when any byte is. dev-qubes inverts the test: it sets `intercepted = !io_bitmap || test_bit()` and stops when a port is intercepted. Before that fix, L2 could reach ports L1 meant to intercept, inside L1's own domain. Code-note, fixed in dev-qubes.

### X44-0044-10 | nestedsvm.c:1472 | STGI without a CPL check

`svm_vmexit_do_stgi()` sets `ns_gif` without checking CPL (1472-1492), but STGI raises #GP at CPL above 0. Ring-3 code in L1 can therefore set L1's virtual GIF. Code-note.

### X44-0044-11 | nestedsvm.c:938 | event vector turned into an exit code

`nsvm_vmcb_guest_intercepts_event()` adds the event vector to `VMEXIT_EXCEPTION_DE` (938-939) for every event `hvm_inject_event()` delivers, software interrupts included. Vectors 20-31 and 78-255 reach the default `BUG()` at 904, which is `domain_crash()` in dev-qubes. Vectors 32-77 alias other exit codes (0x60-0x8d). This is another caller of the `BUG()` in 44-01, with the vector arithmetic as its own defect. Code-note.

## X44-0046 (svm.c 1-1463)

### X44-0046-01 | svm.c:241 | MSR masked before the monitor check

`svm_intercept_msr()` masks `msr` to 13 bits (241) before calling `monitored_msr()` (245, 250). `monitor_bitmap_for_msr()` keeps the range itself, so for MSRs in 0xc0000000-0xc0001fff the check asks about the wrong MSR. A vm_event MOV_TO_MSR monitor that dom0 set up can lose its write intercept, or Xen keeps an intercept it meant to drop. Only dom0 sets up monitoring, and Qubes doesn't use it. Unchanged in dev-qubes. Code-note.

### X44-0046-02 | svm.c:260 | BUG_ON for hypervisor-range MSRs

`svm_enable_msr_interception()` (255-261) passes any MSR that `monitor_bitmap_for_msr()` accepts to `svm_intercept_msr()`, including 0x40000000-0x40001fff (`monitor.c`). For that range `svm_msrbit()` returns NULL, so `BUG_ON(msr_bit == NULL)` (240) crashes the host. Only dom0's `XEN_DOMCTL_monitor_op` reaches it, and VM_EVENT is built by default. Code-note.

### X44-0046-03 | svm.c:1272 | injected event fields not checked

`XEN_DMOP_inject_event` checks only the pad fields (`dm.c:528-530`), and `inject_event()` stores type, vector, error code and cr2 as given. `svm_inject_event()` relies on `ASSERT`s, which are compiled out, and its default case turns every other type, NMI and external interrupt included, into a hardware exception (1335-1339). On a release build, an impossible combination makes VMRUN fail and Xen crashes the target domain. I found no effect outside the target. X44-0035-01 reports the same unchecked dm_op input; XV-004 made it needs-lab, and the SVM consumer adds nothing beyond that.

## X44-0047 (svm.c 1464-2498)

### X44-0047-01 | svm.c:2144 | L2 VMLOAD/VMSAVE replaces L1's VMCB pointer

This has the same root cause as 44-06. `nsvm_get_nvmcb_page()` calls `nestedsvm_vmcb_map()` for L2's VMLOAD or VMSAVE address (2126-2144), which replaces or clears L1's `nv_vvmcx` while the vCPU is in guest mode. X44-0048-01 already reports it; XV-006 made it a code-note.

### X44-0047-02 | svm.c:1831 | OSVW MSR index without array_index_nospec()

The two OSVW MSR cases index `osvw.raw[]` with `msr - MSR_AMD_OSVW_ID_LENGTH` (1827-1831). The switch keeps that at 0 or 1, but on a mispredicted case check the index is a 32-bit guest value. The loaded word only goes into `*msr_content`, with no second load, on an AMD host. Code-note under rule 2.
