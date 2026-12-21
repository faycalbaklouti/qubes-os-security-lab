# XV-001C: second-family verification of the leads of XF44-0001 to XF44-0010

Reviewer lanes XF44-0001 to XF44-0010 (all on Gemini 4 Neon, from their transcripts) wrote 14 LEAD lines on chunks X44-0001 to X44-0010 of r44 (Xen 4.22.0 with the qubes-vmm-xen `main` queue). Lanes XF44-0001, XF44-0006 and XF44-0009 have none. I checked each lead from the code (r44 and r43 trees on aws2; upstream `staging` 4d908c5ec8, `stable-4.22` 59e7e39179 and `stable-4.19` f671f965a5 in the wave setup's clone on aws; dev-qubes 119f9b8f47), the XSM dummy policy and the hypervisor `.config`. I described each one in my own words. Reach is judged under Qubes defaults: PVH AppVMs, HVM qubes with a PV64 stub domain, XSM off, PV32 and shadow paging off.

VERDICT X44-0002-01: code-note
VERDICT X44-0002-02: duplicate XSA-548
VERDICT X44-0003-01: needs-lab
VERDICT X44-0003-02: needs-lab
VERDICT X44-0003-03: duplicate XSA-552
VERDICT X44-0004-01: code-note
VERDICT X44-0005-01: needs-lab
VERDICT X44-0005-02: duplicate XSA-509
VERDICT X44-0005-03: needs-lab
VERDICT X44-0005-04: needs-lab
VERDICT X44-0005-05: confirmed-source
VERDICT X44-0007-01: code-note
VERDICT X44-0008-01: code-note
VERDICT X44-0010-01: code-note

## X44-0002-01 | xen/arch/x86/domain.c:1091 (r44)

Verdict: code-note

What the code does. `arch_domain_soft_reset()` (r44 `xen/arch/x86/domain.c:1003-1103`) looks up the GFN of `d->shared_info`. When the page is not in the physmap (`gfn == INVALID_GFN`, line 1048) it jumps to `exit_put_page` and returns 0. Otherwise it takes the gfn lock with `get_gfn_query()` (line 1051; `gfn_lock()` is `p2m_lock()`, `xen/arch/x86/mm/mm-locks.h:331`), swaps in a new page, and only then runs the loop that clears `v->arch.time_info_guest` and calls `unmap_guest_area(v, &v->arch.time_guest_area)` (lines 1091-1095), before `put_gfn()` at line 1098. `unmap_guest_area()` takes `domain_lock(d)` (`xen/common/domain.c:1974`) and may call `unmap_domain_page_global()` and `put_page_and_type()`.

Two separate observations, both real in the source:

1. Lock order. The loop takes `domain_lock(d)` while the host p2m lock is held. Elsewhere the order is the reverse: `hvm_vcpu_reset_state()` takes `domain_lock(d)` (`xen/arch/x86/hvm/hvm.c:3966`) and then `paging_update_paging_modes()` (line 4030), whose HAP hook calls `get_gfn()` (`xen/arch/x86/mm/hap/hap.c:790`); `arch_initialise_vcpu()` also calls `arch_set_info_hvm_guest()` under `domain_lock(d)` (`xen/arch/x86/domain.c:1637-1639`). The mm lock-order checker (`mm-locks.h`) does not cover `domain_lock`, so a debug build would not flag it.
   Reach of a deadlock: `arch_domain_soft_reset()` runs only from `XEN_DOMCTL_soft_reset` (`xen/common/domctl.c:730-743`, under the domctl lock), and `domain_soft_reset()` refuses unless every vCPU has `paused_for_shutdown` set (`xen/common/domain.c:1781-1788`). libxl also pauses the domain right before the domctl (`tools/libs/light/libxl_domain.c:1641-1643`), and starts destroying the stub domain first, pausing it (`libxl_domain.c:1144-1149`, `1274`) before the target's soft reset runs in a forked child. So no vCPU of `d` and no stub-domain hypercall (`HVM_PARAM_ACPI_S_STATE` is refused to `d` itself, `hvm.c:4177-4181`) can run the opposite order at that time. The one guest-started opposite-order path that is not a vCPU is the vLAPIC INIT/SIPI tasklet (`xen/arch/x86/hvm/vlapic.c:509-517`, `313-334`), which `d` can only queue while it runs, i.e. before the shutdown; it runs at the next scheduler pass on the same pCPU, while the soft-reset domctl comes only after dom0 has seen `VIRQ_DOM_EXC`, libvirt and libxl have saved the device model and torn down devices. A guest cannot hold that tasklet back across that interval. The remaining overlap needs dom0 itself to set `HVM_PARAM_ACPI_S_STATE` (or another domain_lock-then-p2m path) on the same domain during its own soft reset. Latent defect, only dom0 can make it bite.
2. Skipped teardown. The `INVALID_GFN` early exit skips the time-area loop, so after a soft reset of a guest whose shared_info page is not in its physmap, `time_info_guest` and `time_guest_area` stay registered, unlike the vCPU info and runstate areas that `domain_soft_reset()` always clears (`xen/common/domain.c:1798-1803`). A guest reaches this by removing the shared_info GFN (`XENMEM_remove_from_physmap` keeps the page's allocation reference, so this path does not need the XSA-548 refcount bug), registering a secondary time area and asking for `SHUTDOWN_soft_reset`. Effect: Xen keeps writing time records into memory the old kernel registered, and keeps a page and type reference on that page until the domain is destroyed or the area is re-registered. Both the writes and the held page belong to the same guest; no other domain or Xen state is touched.

Effect summary: (1) is a lock-order inversion whose deadlock a guest cannot time; (2) corrupts only the calling guest's own memory after its own kexec. Hence code-note.

Newer code: unchanged in upstream `staging` 4d908c5ec8 (18 Dec 2026) and in dev-qubes 119f9b8f47: XSA-548 (`13bb384d4a`) turned the early exit into `return 0`, so the loop is still skipped for `INVALID_GFN` and still runs under the gfn lock. r43 (`xen/arch/x86/domain.c:972-1072`) has the same placement. Fix idea, for a Claude writer if this is ever reported: move the loop after `put_gfn()` and before every early `return 0`.

Earlier reports: none found. The tracker's `EXP-U67/covered-clean.md:48` marks `arch_domain_soft_reset` clean apart from XSA-548; no tracker record or XSA covers either point.

## X44-0002-02 | xen/arch/x86/domain.c:1038 (r44)

Verdict: duplicate XSA-548 (CVE-2026-142565, published 9 Dec 2026; staging 13bb384d4a and its root-cause companion 1c07278d90, stable-4.22 c12ce0d13f, stable-4.19 1d0012de0d; tracker patches/verified/xen-qemu `11327-04`)

What the code does. `page_get_owner_and_reference()` at r44 `xen/arch/x86/domain.c:1038` returns NULL without taking a reference when the shared_info page's count is already 0; the only check is `ASSERT(owner == d)` (line 1039), which the release build (`# CONFIG_DEBUG is not set`) drops, and line 1100 calls `put_page()` on every path that reaches `exit_put_page`. A guest gets the count to 0 by mapping shared_info with `XENMAPSPACE_shared_info` and then freeing that GFN with `XENMEM_decrease_reservation`: `guest_remove_page()` drops the allocation reference and its own temporary one (`xen/common/memory.c`). The soft reset then drops one more reference, underflowing `count_info`; the XSA says Xen then hits a `BUG()` when the page is freed at domain destruction.

Reach: any HVM or PVH qube can do the two memory operations and request `SHUTDOWN_soft_reset`; the soft reset itself is done by the toolstack. Effect: host crash (denial of service).

Newer code: the XSA-548 patch (tracker `work/E-lab-freshness/xsa/xsa548.patch`) replaces the ASSERT with a checked reference and `-EILSEQ`; it is in upstream staging, stable-4.22 and stable-4.19, but not in RELEASE-4.22.0 or RELEASE-4.19.6. Neither wave tree applies it (`meta/r44/patches.tsv` has only `0500-xsa515.patch`; `meta/r43/patches.tsv` stops at XSA-552), dev-qubes 119f9b8f47 (22 Nov) predates it, and the qubes-vmm-xen clone fetched 21 Dec 08:26Z (`main` 9b0525df4bcc, `release4.3` 60777e871b5a) carries no xsa548 patch. The Qubes XSA tracker (https://www.qubes-os.org/security/xsa/) lists XSA-548 as "No", because it is denial of service only, which the tracker does not count. Nothing new to report: the gap is a packaging matter that Qubes already knows about from the XSA.

## X44-0003-01 | xen/arch/x86/domain.c:1509 (r44)

Verdict: needs-lab

What the code does. In `arch_set_info_guest()` for a 64-bit PV vCPU that is not yet initialised, the kernel-mode table from `ctrlreg[3]` is looked up (r44 `xen/arch/x86/domain.c:1504-1505`). If it is the page held in `v->arch.old_guest_table`, lines 1509-1513 clear that field, drop the extra general reference and keep `rc = 0`, so the page is then installed as `v->arch.guest_table` (line 1543) and loaded by `update_cr3()` (line 1613) with no type operation. That branch is meant for one case only: the `-ERESTART` path of the `ctrlreg[1]` check (lines 1559-1569) parks the already validated kernel table there with `old_guest_table_partial = false`. But the same field is also left set by `put_old_guest_table(v)` (line 1517, `xen/arch/x86/mm.c:3178-3195`) when dropping its type reference was preempted half way: then `old_guest_table_partial` is true, the page has `PGT_partial` set and `PGT_validated` clear, and `demote_l4_table()` (`mm.c:1961-1999`) has already dropped the references held through some of its upper L4 slots, while leaving the entries in place. The reuse branch never looks at `old_guest_table_partial`.

Reach. A 64-bit PV guest kernel with an uninitialised second vCPU calls `VCPUOP_initialise` (`do_vcpu_op()` -> `common_vcpu_op()` -> `arch_initialise_vcpu()` -> `default_initialise_vcpu()`, which re-reads the whole context from guest memory on every continuation, `xen/common/domain.c:1991-2008`). Sequence: (1) `ctrlreg[3]` = P1, `ctrlreg[1]` = P2 whose validation is preempted, so P1 is parked with partial=false; (2) the continuation reads a different `ctrlreg[3]`, so `put_old_guest_table(v)` starts to devalidate P1 and is preempted (`demote_l2_table()`/`demote_l3_table()` check `hypercall_preempt_check()` after every entry, `mm.c:1885`, `1938`, and turn `-EINTR` into `-ERESTART` once one entry is done); (3) the next continuation reads `ctrlreg[3]` = P1 again and `ctrlreg[1]` = 0, and the reuse branch accepts P1. Both inputs are the guest's: `default_initialise_vcpu()` copies the context from guest memory again on every continuation (`xen/common/domain.c:2000`), and the preemption points follow from events pending for the vCPU (`hypercall_preempt_check()`). The stub domains Qubes creates are PV64 but have one vCPU (`tools/libs/light/libxl_dm.c:2085`), already initialised by the toolstack, so under Qubes defaults no domain can do this; a qube the user switched to `virt_mode=pv` (default `vcpus` 2) can. `CONFIG_PV=y`, `# CONFIG_PV32 is not set` (the branch is 64-bit only anyway), no XSM check on this path.

Effect (from the code, to be shown by a test). vCPU `v` then runs on a top-level table whose type is `PGT_partial` and not validated, and some of whose lower-level tables no longer carry the type references Xen relies on; the hardware still walks them. When the reference is later dropped as a full one (`vcpu_destroy_pagetables()` -> `put_page_and_type_preemptible()` at `mm.c:3256`, or a CR3 switch), `_put_page_type()` hits `BUG_ON((x & PGT_partial) || ...)` at `mm.c:2814-2815`, which crashes the host on domain destruction. Beyond that crash, the lower-level tables reached through the devalidated slots no longer carry the type references Xen relies on, while the hardware still walks them. The source comment at `mm.c:2803-2806` says that continuing with a page that is not fully validated "would almost certainly open up a security hole". What that would allow is not established from the code, and the test below should show only the decisive state and the crash.

Decisive observation for a lab test (PV64 test guest with 2 vCPUs, for example an XTF-style guest on a nested Xen; not a Qubes default): drive `VCPUOP_initialise` for vCPU 1 through the three steps above. Expected: the call finally returns 0 and vCPU 1 is initialised while P1's `type_info` still has `PGT_partial` set and `PGT_validated` clear (a debug build or an MMU audit debug key shows it); destroying the domain then stops Xen with `Xen BUG at mm.c:2814` in `_put_page_type()` called from `vcpu_destroy_pagetables()`. A fixed hypervisor (reuse only when `!v->arch.old_guest_table_partial`, otherwise fall through to `put_old_guest_table()` and a fresh `get_page_type_preemptible()`) should instead finish devalidating P1 and validate it again.

Newer code: the reuse branch is unchanged since `99d2b14991` ("x86: make arch_set_info_guest() preemptible", 2013) in upstream staging 4d908c5ec8 (line 1529), dev-qubes 119f9b8f47 (line 1514) and r43 (line 1414). XSA-299's `c40b33d726` added `old_guest_table_partial` without touching this branch; no later commit or XSA in `xsa-history.tsv` changes it.

Earlier reports: none in the tracker (`old_guest_table` and `arch_set_info_guest` appear only in coverage tables) or in earlier lane records.

## X44-0003-02 | xen/arch/x86/domain.c:1543 (r44)

Verdict: needs-lab

What the code does. For a 64-bit PV vCPU, once the `ctrlreg[3]` table P1 has its general and type reference, line 1543 stores it in `v->arch.guest_table`. If `ctrlreg[1]` is non-zero and then fails with anything but `-ERESTART` (`get_page_from_mfn()` returns NULL, lines 1549-1550, or the type check fails, the `default` case at lines 1571-1574), the error exit at lines 1594-1599 drops only the reference of the `ctrlreg[1]` page and returns, leaving P1 in `v->arch.guest_table` with both references and `v->is_initialised` still 0. Nothing on the `!v->is_initialised` path (lines 1345-1352 and 1430-1543) releases an existing `guest_table`, so the next `VCPUOP_initialise` for the same vCPU overwrites it at line 1543 and P1's two references are lost. `vcpu_destroy_pagetables()` (`mm.c:3217-3260`) releases only the table that is in `guest_table` at the end.

Reach: a 64-bit PV guest with an uninitialised vCPU, two plain hypercalls, no race or preemption. As for X44-0003-01, no Qubes default domain has an uninitialised PV vCPU (stub domains have one vCPU); a user-configured `virt_mode=pv` qube has.

Effect (from the code, to be shown by a test): each failed-then-repeated call leaks one general and one type reference on a guest page. At destruction `relinquish_memory()` devalidates the page but cannot drop the lost general reference, so the page is never freed, `d->tot_pages` never reaches 0 and the domain structure stays allocated as a dying domain until reboot. This is a host memory and domain-ID leak (denial of service), not an isolation break.

Decisive observation for a lab test (PV64 test guest with 2 vCPUs): `VCPUOP_initialise(1)` with a valid L4 in `ctrlreg[3]` and an MFN the guest does not own in `ctrlreg[1]` returns `-EINVAL`; a second call with another valid L4 and `ctrlreg[1] = 0` returns 0. After `xl destroy`, the domain should remain listed as dying (`xl list`, or the `q` debug key showing it with `tot_pages` 1). Repeating the first call with fresh L4 pages before the second should raise that page count by one per call.

Newer code: unchanged in upstream staging 4d908c5ec8, dev-qubes 119f9b8f47 and r43 (`domain.c:1447` and the same error exit). No XSA in `xsa-history.tsv` covers it.

Earlier reports: none found in the tracker or earlier lane records.

## X44-0003-03 | xen/arch/x86/domain.c:1705 (r44)

Verdict: duplicate XSA-552 (QSB-131, 15 Dec 2026; staging 0f55dac2b9 + 63ff34b475, stable-4.22 a00279bc19 + 59e7e39179; applied to r43 as `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`; the missing fix in the 4.22 package is already tracked in tracker `work/EXP-U67-ver/tracker-notes/EXP-U67-N01-r44-xsa552.md`)

What the code does. In r44, `VCPUOP_register_vcpu_time_memory_area` (`xen/arch/x86/domain.c:1691-1708`) accepts any vCPU of the caller's domain, stores the handle and calls `force_update_vcpu_system_time(v)` without pausing `v`, and `VCPUOP_register_vcpu_time_phys_area` (lines 1710-1731) maps a new area for any vCPU. One vCPU can therefore write a target vCPU's `time_guest_area.map` while another call replaces and unmaps it. The upstream fix limits the physical-area registration to `v == current` and pauses a remote vCPU before updating its time area (`update_vcpu_time_handle()`, present in r43 `domain.c:1585` and used at line 1640). Reach: any HVM or PVH qube with two vCPUs. r44 lacks both patches (`meta/r44/patches.tsv` has only XSA-515); dev-qubes 119f9b8f47 predates them; the qubes-vmm-xen `main` branch (9b0525df4bcc, fetched 21 Dec 08:26Z) still has no xsa552 patch.

## X44-0004-01 | xen/arch/x86/domain.c:2646 (r44)

Verdict: code-note

What the code does. A vCPU with id 32 or more starts with `vcpu_info_area.map` pointing at the one global `dummy_vcpu_info` (`xen/common/domain.c:137`, `314-322`) until the guest registers its own area. `vcpu_mark_events_pending()` (r44 `xen/arch/x86/domain.c:2644-2656`) sets `evtchn_upcall_pending` through that pointer without checking for the dummy, and the 2-level ABI also sets `evtchn_pending_sel` there (`xen/common/event_2l.c`). So any domain that has a vCPU 32 or higher can set a bit that every other domain's unregistered high vCPU then reads, for example in `hvm_vcpu_has_pending_irq()` when the callback type is `HVMIRQ_callback_vector` (`xen/arch/x86/hvm/irq.c:531-533`). Nothing ever clears the dummy's bit.

Reach. Binding an event to a vCPU only needs that vCPU to exist (`evtchn_bind_ipi()`, `xen/common/event_channel.c:568`), so the writer is any domain whose `max_vcpus` is above 32. Under Qubes defaults no domain has a vCPU id of 32 or more: qubes get 2 vCPUs, stub domains 1, and a guest cannot raise its own `max_vcpus`; dom0 would have to give two qubes more than 32 vCPUs each.

Effect. The bit only matters to a vCPU id 32 or higher that runs without a registered `vcpu_info` while it relies on per-vCPU event delivery (callback vector or upcall vector). Such a vCPU cannot see its own pending state anyway (the dummy is not guest-visible, and registration starts from a zeroed copy, `xen/common/domain.c:2120-2126`), and its own events set the same bit, so it already gets spurious or missed upcalls without any other domain. PV domains cannot run such a vCPU (`xen/common/domain.c:2160`). Linux registers `vcpu_info` for every vCPU before bringing it up, so normal guests are not affected. What remains is a one-bit signal between two cooperating domains with more than 32 vCPUs each, which the Qubes threat model does not cover. Real but harmless design defect: code-note.

Newer code: unchanged in upstream staging (`xen/arch/x86/domain.c:2699-2705`), in dev-qubes 119f9b8f47 and in r43 (`xen/arch/x86/domain.c:2578-2590`); `03e484a4f6` (2024) is what lets HVM and PVH vCPUs run on the dummy. The same writes in the 2-level event channel code and in the time-record writer are variants V-001C-01 and V-001C-02.

Earlier reports: the same shared-dummy class in the time-area writer is the tracker's `work/XF43-0058/FINDINGS.md` lead X43-0058-01 (`__update_vcpu_system_time()`); no XSA or tracker item covers `vcpu_mark_events_pending()`.

## X44-0005-01 | xen/arch/x86/domctl.c:255 (r44)

Verdict: needs-lab

What the code does. For an HVM domain, port I/O to a passed-through device's I/O BAR is served by the g2m handlers in `xen/arch/x86/hvm/io.c:168-249`: `g2m_portio_accept()` matches the port against `d->arch.hvm.g2m_ioport_list`, and `g2m_portio_read()` / `g2m_portio_write()` then run `inb`/`outb` on the machine port (io.c:200, 234). None of the three looks at `d->arch.ioport_caps`. Entries are added and removed only by `XEN_DOMCTL_ioport_mapping` (`xen/arch/x86/domctl.c:685-785`) and otherwise freed only when the domain is destroyed (`xen/arch/x86/hvm/hvm.c:792`). `XEN_DOMCTL_ioport_permission` with `allow_access = 0` (domctl.c:234-259, the deny at line 255) only removes the range from `ioport_caps`, so an entry that still covers the range keeps working after the revocation. libxl's PCI detach revokes the domain's ports (`tools/libs/light/libxl_pci.c:2099`), deassigns the device (2172) and then repeats the removal for the stub domain (2177-2190). It never removes the mapping itself; that is left to the device model during the unplug.

Three r44 details widen the gap:
- `ioport_mapping` with `add = 1` checks only the caller's permission (line 719) and then grants the target the range itself with `ioports_permit_access(d, ...)` (line 751). Between the domain's revocation (libxl_pci.c:2099) and the stub domain's (2190), the stub domain can therefore add both the mapping and the permission back.
- Entries are matched on `mport` alone (lines 729 and 768), so overlapping entries can coexist and a remove deletes only the entry that starts at `fmp`.
- When an existing entry is updated (lines 731-733) and `ioports_permit_access()` then fails, the update stays in place: line 752 rolls back only new entries.

Reach. The device model's stub domain chooses every argument of `ioport_mapping` (`xsm_ioport_mapping(XSM_DM_PRIV, ...)`, line 712), and whether it unmaps at unplug. Under Qubes defaults sys-net and sys-usb are HVM qubes with a PV64 stub domain; whether their devices have an I/O BAR depends on the hardware. The cross-domain case also needs the user to detach the device from the running qube and give it to dom0 or another qube while the first qube keeps running.

Effect (to be shown by a test). After the detach, the first qube still reaches the device's I/O ports through the stale entry until the qube is destroyed. Once the device belongs to another domain, that is access to another domain's device.

Decisive observation for a lab test: an HVM test qube with a passed-through device that has an I/O BAR, and a device model that keeps its `ioport_mapping` entry at unplug (or adds a second, overlapping entry). After `xl pci-detach`, `xl dmesg` shows `ioport_map:add` for the range with no matching `ioport_map:remove`, and the range is gone from the qube's I/O port permissions, yet an `in` from the qube to the old guest port returns the device's register value instead of all-ones. A fixed hypervisor (revocation trims the g2m entries, or the g2m handlers check `ioports_access_permitted(d, ...)`) should return all-ones.

Newer code. Upstream staging changed `ioport_mapping` after 4.22.0: `3845d3854d` ("x86/domctl: don't imply I/O port permissions from I/O port mapping") removes the first point above, and `fa61af950b` plus `d86a8d8276` reject overlapping ranges and require an exact match on remove. None of the three is in RELEASE-4.22.0, stable-4.22 or stable-4.19. Staging still leaves g2m entries in place on `ioport_permission(allow=0)`, and its `hvm/io.c` still has no `ioports_access_permitted()` call. XSA-491 (`7787f8e939`, in 4.22.0; Qubes XSA tracker: Yes, QSB-115) added only the `g2m_ioport_lock`. r43 has the same code.

Earlier reports: none. ENTRY-XEN-20261217 (`reviews.md`, item R6) and EXP-U56 (`covered-clean.md:37`) checked the bounds and that the sub-op keeps its XSM check, and marked it clean; neither looked at revocation. Wave leads X43-0014 and X44-0039-03 are about a different g2m defect (the lookup race of XSA-510).

## X44-0005-02 | xen/arch/x86/domctl.c:639 (r44)

Verdict: duplicate XSA-509 (CVE-2026-62437, published 8 Sep 2026; staging 328a146143, stable-4.22 cad43d95a2, stable-4.19 5dd29d6c94; Qubes XSA tracker: No)

What the code does. `XEN_DOMCTL_bind_pt_irq` (domctl.c:615-651) runs without the domctl lock (`xen/common/domctl.c:535-543`) and calls `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:220`), which never checks `d->is_dying`. If the device model calls it after `pci_release_devices()` has already run for a domain being destroyed, `pt_irq_create_bind()` allocates a new `hvm_irq_dpci` (hvm.c:245-254) and binds the pirq again, and nothing frees or unbinds them later. XSA-509 fixes exactly this: the fix returns `-ESRCH` for a dying domain under `d->event_lock` at the top of `pt_irq_create_bind()` (staging hvm.c:236).

Reach: the stub domain of an HVM qube with passthrough (`xsm_bind_pt_irq(XSM_DM_PRIV, ...)`, line 624) while dom0 destroys its target. The reviewer's further effects (a NULL dereference or use after free if the newly bound interrupt fires during the final teardown) need the same late bind and are closed by the same check, so they belong to this XSA and need no item of their own.

Newer code: neither r44 nor r43 has the check (no `is_dying` in either tree's `pt_irq_create_bind()`, and neither `meta/*/patches.tsv` lists an XSA-509 patch). The fix is in staging and both stable branches. The Qubes XSA tracker (https://www.qubes-os.org/security/xsa/) lists XSA-509 as "No", as it does for denial-of-service-only XSAs, so the missing patch is a packaging matter the Qubes maintainers already know about.

Earlier reports: none in the tracker. The same code is wave lead X44-0169-08.

## X44-0005-03 | xen/arch/x86/domctl.c:638 (r44)

Verdict: needs-lab

What the code does. `XEN_DOMCTL_bind_pt_irq` holds `currd->caps_lock` for reading and the global `pcidevs_lock` around `pt_irq_create_bind()` (domctl.c:632-649). `pt_irq_create_bind()` waits for an earlier dpci softirq of the same pirq with an unbounded loop: while `pt_pirq_softirq_active()` sees `STATE_SCHED` or `STATE_RUN` (`xen/drivers/passthrough/x86/hvm.c:96-107`), it drops `d->event_lock`, runs `cpu_relax()` and starts again (hvm.c:273-277). `STATE_SCHED` is set by `raise_softirq_for()` in the interrupt handler of the CPU that received the device's interrupt, which also queues the entry on that CPU's own `dpci_list` (hvm.c:73-86). Only `dpci_softirq()` on that CPU clears it (hvm.c:1072 onwards), or `pt_pirq_softirq_reset()` on the unbind and teardown paths, which need the `pcidevs_lock` the waiting CPU holds. An interrupt that arrives while Xen code runs returns through `ret_from_intr` straight to `restore_all_xen` without running softirqs (`xen/arch/x86/x86_64/entry.S:701-704`), and the loop itself never runs them. So if the device's interrupt lands on the CPU executing the bind, after that CPU last ran softirqs and before line 273, the CPU spins in Xen forever with `pcidevs_lock` held. Contrast `pci_clean_dpci_irq()`, which returns `-ERESTART` in the same situation (hvm.c:1035) and so lets softirqs run.

Reach. The device model's stub domain of an HVM qube with passthrough (sys-net and sys-usb under Qubes defaults) issues this domctl (`XSM_DM_PRIV`, line 624) for MSI updates, which the guest causes whenever it rewrites its MSI address or data. The physical interrupt follows the destination vCPU's current pCPU (`hvm_migrate_pirq()`, `xen/arch/x86/hvm/hvm.c:473`, called from hvm.c:381 of the passthrough code), and nothing keeps the stub domain's vCPU off that pCPU. A device model that is not misbehaving can also hit the window, only less often.

Effect (to be shown by a test). One pCPU stays in Xen with `pcidevs_lock` held. Every later PCI operation then blocks (device assignment, MSI setup, destruction of qubes with passthrough), and that CPU's scheduler and RCU softirqs never run again: a host-wide hang, not an isolation break.

Decisive observation for a lab test: an HVM test qube with a passed-through device whose interrupt is active, and a device model that rebinds the same MSI repeatedly from a vCPU that shares the interrupt's pCPU. Expected: the domctl never returns, the `d` debug key shows that pCPU inside `pt_irq_create_bind()`, and a following `xl pci-detach` or shutdown of any qube with passthrough hangs. A fixed hypervisor (the loop returns `-ERESTART`, or runs the pending softirq when it is queued on the current CPU) should complete the bind.

Newer code: the loop is unchanged since `f6dd295381` ("dpci: replace tasklet with softirq", 2014), apart from the rwlock change `9875c69c4b`. In staging, `d70db94288` (29 Oct 2026, not in any release branch) holds `read_lock(&d->pci_lock)` instead of `pcidevs_lock` around the call, but the loop is the same (staging hvm.c:281-285). r43 has the same loop under `pcidevs_lock` (r43 domctl.c:556). No XSA covers it.

Earlier reports: none in the tracker. The same code is wave lead X44-0169-02.

## X44-0005-04 | xen/arch/x86/domctl.c:302 (r44)

Verdict: needs-lab

What the code does. Since XSA-492 (`6b71151cd8`, in 4.22.0), `XEN_DOMCTL_gsi_permission` goes straight to `arch_do_domctl()` without the common XSM check (`xen/common/domctl.c:535-543`, before the check at 550). Its own check, `xsm_irq_permission(XSM_PRIV, ...)` at domctl.c:309, runs after `gsi_2_irq(gsi)` at line 302. `gsi_2_irq()` (`xen/arch/x86/io_apic.c:997-1014`) returns `-ERANGE` above `highest_gsi()`, `-EINVAL` when no IO-APIC covers the GSI or its pin has no IRQ, and the IRQ otherwise. Line 305 hands the two errors to the caller, while a mapped GSI goes on to the XSM check and gets `-EPERM`. For a GSI in a gap between IO-APIC ranges, `mp_find_ioapic()` (`xen/arch/x86/mpparse.c:851-865`) also prints `ERROR: Unable to locate IOAPIC for GSI %u` at `KERN_ERR`, which is the host-level `XENLOG_ERR` (`xen/include/xen/config.h:71`). Release builds print host-level ERR messages always, without rate limiting (`xen/drivers/char/console.c:153`).

Reach: any HVM or PVH qube. `domctl` is in the HVM hypercall table (`xen/include/hypercall-defs.c:278`), `hvm_hypercall()` doesn't filter it, and `do_domctl()` only needs `op->domain` to name an existing domain (the caller's own domid will do) before the dispatch at line 542. `flags = 0` passes line 299.

Effect. From the code alone: any qube can map the host's IO-APIC GSI layout from the three error codes. To be shown by a test: on a host whose IO-APIC GSI ranges have a gap below `highest_gsi()`, each call with a GSI in the gap adds one host-level log line, as fast as the qube can make hypercalls. That fills the console ring and, with a serial console, slows the host. Hosts without a gap print nothing.

Decisive observation for a lab test: from an unprivileged PVH qube, `XEN_DOMCTL_gsi_permission` on its own domid with `flags = 0` returns `-EPERM` for the GSIs that dom0's boot log shows as routed, and `-EINVAL` or `-ERANGE` for the others. On a host with a GSI gap, `xl dmesg` gains one `Unable to locate IOAPIC for GSI` line per call. A fixed hypervisor should return `-EPERM` for every GSI and log nothing.

Newer code: unchanged in staging (domctl.c:302 and 309, mpparse.c:858). r43 has no `XEN_DOMCTL_gsi_permission`, and runs the common XSM check before every arch sub-op (r43 `xen/common/domctl.c:568`).

Earlier reports: none in the tracker. The same code is wave lead X44-0337-01 (the printk) and part of X44-0018-01.

## X44-0005-05 | xen/arch/x86/domctl.c:696 (r44)

Verdict: confirmed-source

What the code does. Upstream decided that unprivileged callers shouldn't learn from domctl error codes whether a domain exists: `a89ca78901` (June 2026) makes a missing domain return `-EPERM` to non-control callers (`xen/common/domctl.c:370-372`). The sub-ops dispatched before the common XSM check (common/domctl.c:535-543) still check the target, or their arguments, before their own XSM hook:
- `ioport_mapping` returns `-EOPNOTSUPP` for a PV target (domctl.c:695-700), and `-EINVAL` for bad ranges such as `nr_ports = 0` (702-710), before `xsm_ioport_mapping()` at 712.
- `bind_pt_irq` and `unbind_pt_irq` return `-EINVAL` for a PV target (621-622 and 658-660) before their hooks at 624 and 662.
- `ioport_permission` (241), `irq_permission` (267) and `gsi_permission` (299) return `-EINVAL` from argument checks before theirs.
- `unbind_pt_irq` also looks up `domain_pirq_to_irq(d, ...)` in the target's pirq tree (656) before any check. The result is used only after the XSM hook, so that lookup discloses nothing by itself.

Reach: any HVM or PVH qube, naming any domid (hypercall-defs.c:278; dispatch at common/domctl.c:542).

Effect, from the code alone: an unprivileged qube can tell which domids exist (`-EPERM` against `-EINVAL` or `-EOPNOTSUPP`) and whether each one is PV (dom0 and the stub domains) or HVM/PVH, and by polling it can see qubes start and stop. Nothing changes state and no data of another domain is read. Existence alone is already visible to guests through `EVTCHNOP_bind_interdomain`, which returns `-ESRCH` for a missing remote domain (`xen/common/event_channel.c:395-396`). What this adds is each domain's type, and the domctl path contradicts `a89ca78901`. No test is needed: each return value follows from a check that runs before any privilege check, with no dependence on timing or hardware. Impact: low, domain metadata only.

Newer code: unchanged in staging (same lines). r43 runs the common XSM check first (r43 `xen/common/domctl.c:568`), so unprivileged callers never reach these checks there; r43 returns `-ESRCH` for a missing domain instead (r43 common/domctl.c:370-372), which is the oracle `a89ca78901` later removed.

Earlier reports: none in the tracker. EXP-U56 (`covered-clean.md:37`, "Domctls taken out of the domctl lock keep their own XSM checks") checked that each hook exists, not what runs before it. The same code is wave lead X44-0018-01.

## X44-0007-01 | xen/arch/x86/hvm/hypercall.c:26 (r44)

Verdict: code-note

What the code does. `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-38`) refuses only `XENMEM_machphys_mapping` for HVM and PVH callers and passes every other sub-op to `do_memory_op()`. `XENMEM_machphys_mfn_list` reaches `subarch_memory_op()` through `arch_memory_op()`'s default case (`xen/arch/x86/mm.c`, the `default: return subarch_memory_op(...)` of `arch_memory_op`) and is answered at `xen/arch/x86/x86_64/mm.c:949-987` with no privilege or domain-type check: one MFN per 2 MiB of Xen's read-write M2P table, up to `max_page`.

Reach: any 64-bit HVM or PVH qube, one hypercall. (32-bit callers get `-EOPNOTSUPP` from the compat path, because `CONFIG_PV32` is off.)

Effect: the caller learns the host frame numbers that hold Xen's M2P table, and from their count the host's top RAM page. `XENMEM_maximum_ram_page` already gives any guest `max_page` (`xen/common/memory.c:1641-1645`). The M2P frames can be mapped only by privileged guests, nothing changes state, and no data of another domain is exposed. That makes this a hardening note: translated guests have no use for the call, and the denylist should cover it the way it covers `XENMEM_machphys_mapping`.

Newer code: unchanged in staging (`hvm_memory_op()` last touched by unrelated 2024-2025 commits) and identical in r43 (`hvm/hypercall.c:28`, `x86_64/mm.c:945`).

Earlier reports: none. `ENTRY-XEN-20261217/INVENTORY.md:40` noted the `XENMEM_machphys_mapping` block without the MFN list.

## X44-0008-01 | xen/arch/x86/hypercall.c:41 (r44)

Verdict: code-note

What the code does. Inside a multicall, `hypercall_create_continuation()` (`xen/arch/x86/hypercall.c:41-49`) stores only the new arguments in `mcs->call.args` and ignores `op`, so the preempted multicall entry is later re-run as the hypercall it started as. Outside a multicall the op is honoured (line 54). Of all x86 and common callers, only one continues as a different hypercall: `XEN_DOMCTL_shadow_op` continues as `__HYPERVISOR_paging_domctl_cont` (`xen/arch/x86/domctl.c:229`). Inside a multicall, that continuation runs `do_domctl()` again instead. `paging_domctl()` then finds its preemption state still set while `resuming` is false, returns `-EBUSY` (`xen/arch/x86/mm/paging.c:679-687`). The state stays set, so later non-resuming paging domctls on that domain (all but `GET_ALLOCATION`) get `-EBUSY` too.

Reach: only dom0. `XEN_DOMCTL_shadow_op` passes the common `xsm_domctl(XSM_PRIV, ...)` check (`xen/common/domctl.c:550`) before `arch_do_domctl()`, and no toolstack issues domctls inside a multicall. Every other continuation keeps its op, so guests cannot reach the mismatch.

Effect: a log-dirty operation that dom0 started fails, and further paging domctls on that domain are refused while the stale state remains. Only dom0 can trigger it, hence code-note.

Newer code: the multicall branch is unchanged in staging (hypercall.c:41-49) and r43 (`xen/arch/x86/hypercall.c:41`).

Earlier reports: none found.

## X44-0010-01 | xen/arch/x86/lib/copy-guest.c:50 (r44)

Verdict: code-note

What the code does. The fault fixup of `copy_from_guest_ll()` (`xen/arch/x86/lib/copy-guest.c:48-56`) saves `%eax` with `xchg %%eax, %[aux]`, clears it for `rep stosb`, and swaps it back. `aux` is a 32-bit `"=&r"` output (lines 39 and 59), and `%rax` is neither an operand nor a clobber. If the compiler gave `aux` any register other than `%eax`, the two 32-bit swaps would clear bits 63:32 of `%rax` behind its back. The same text is compiled into `copy_from_unsafe_ll()` through `xen/arch/x86/lib/copy-unsafe.c`.

Reach: any PV64 guest (under Qubes defaults, the stub domains) can make the `rep movsb` fault and run the fixup.

Effect in the shipped code: none. In the r44 build objects (`work/build-r44/xen/arch/x86/lib/copy-guest.o` and `copy-unsafe.o` of the wave setup) and in r43 `usercopy.o`, every fixup uses `xchg %eax,%eax` (`87 c0`). The compiler gave `aux` the `%eax` register, so `%rax` is a declared output and nothing live can sit in it; the linked r44 `xen-syms` has only these `xchg %eax,%eax` fixups for this code. The defect would matter only for a build that picks another register for `aux` while keeping a live value in `%rax`, for example with LTO or a different compiler. Latent, hence code-note. A fix would constrain `aux` to `"=&a"` and drop both swaps.

Newer code: unchanged in staging (lines 50, 53 and 59) and in r43 (`xen/arch/x86/usercopy.c:37-65`).

Earlier reports: none. EXP-U56 (`covered-clean.md:115`) noted only the file move.
