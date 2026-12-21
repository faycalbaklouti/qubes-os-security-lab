# XV-014: second review of the leads of XF44-0125 to XF44-0134

VERDICT X44-0125-01: duplicate XSA-535 (CVE-2026-119782; staging a644c78e97, stable-4.22 0a05320b0a, stable-4.19 bcdbbebaf7; fixed in r43 by 0508-xsa535-2.patch; missing in r44 and dev-qubes; tracker proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap)
VERDICT X44-0125-02: duplicate XSA-535 (CVE-2026-119783; staging 768deeb73e, stable-4.22 b08314b6c1, stable-4.19 b359f28d3d; fixed in r43 by 0509-xsa535-3.patch; missing in r44 and dev-qubes; same tracker record)
VERDICT X44-0125-03: duplicate upstream 4565af2182 "x86/mm: prevent replacing special p2m entries" (stable-4.22 8d8d8662dd, part of 4.22.1; not in stable-4.19; tracker verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md)
VERDICT X44-0125-04: duplicate XSA-540 (CVE-2026-142560; staging d2cb35d1b1, stable-4.22 2dcc2b95c1, stable-4.19 ec3a50438b; missing in r44, r43 and dev-qubes; not reachable under Qubes defaults, where grant tables v2 are off)
VERDICT X44-0125-05: duplicate X44-0108-03 (XV-012: code-note; my own reading is also code-note)
VERDICT X44-0126-01: code-note
VERDICT X44-0126-02: duplicate tracker advisories/02-outside-threat-model-worth-fixing/22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md (H10-02)
VERDICT X44-0129-01: duplicate X44-0007-01 (XV-001B: confirmed-source; I agree with the reach and the effect)
VERDICT X44-0130-01: duplicate XSA-550 (CVE-2026-142567; staging 5bbc5247c3, stable-4.22 ef846c1186, stable-4.19 272fc1e923; missing in r44, r43 and dev-qubes; tracker 11327-03)
VERDICT X44-0130-02: confirmed-source
VERDICT X44-0130-03: code-note
VERDICT X44-0130-04: duplicate X44-0133-01 (the compat entry of the same unchecked call)
VERDICT X44-0130-05: code-note
VERDICT X44-0130-06: code-note
VERDICT X44-0130-07: code-note
VERDICT X44-0130-08: code-note
VERDICT X44-0131-01: code-note
VERDICT X44-0131-02: code-note
VERDICT X44-0132-01: code-note
VERDICT X44-0132-02: duplicate EXP-U4-04 (tracker proofs/xenproject__xen__pod-order-and-chunk; RFC on xen-devel 13 Dec 2026)
VERDICT X44-0132-03: duplicate XSA-535 (CVE-2026-119781; staging 6019959aec, stable-4.22 0b46235b8e, stable-4.19 6132b015f0; fixed in r43 by 0507-xsa535-1.patch; missing in r44 and dev-qubes; tracker proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap)
VERDICT X44-0132-04: duplicate upstream 1c07278d90 "xen/mm: refuse to deal with special pages in guest_remove_page()" (staging only; tracker verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md)
VERDICT X44-0132-05: code-note
VERDICT X44-0132-06: code-note
VERDICT X44-0132-07: duplicate XSA-537 (CVE-2026-119786; staging 1de334a3ef, stable-4.22 c8c65e2019, stable-4.19 1d21dcd66b; fixed in r43 by 0511-xsa537.patch; missing in r44 and dev-qubes; tracker advisories/02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md)
VERDICT X44-0132-08: duplicate X44-0133-01 (the callback of the same unchecked call)
VERDICT X44-0132-09: code-note
VERDICT X44-0133-01: confirmed-source
VERDICT X44-0133-02: duplicate EXP-U4-04 (same defect as X44-0132-02)
VERDICT X44-0133-03: duplicate tracker 11327-09 (verification/xen-recheck-2026-12-12/11327-09-gnttab-eperm.md, JUDGE-QUEUE/items/XKe2e2-xen-03-gnttab-eperm.json)
VERDICT X44-0134-01: needs-lab
VERDICT X44-0134-02: duplicate XSA-511 (CVE-2026-79603; staging ed7e656e6c, stable-4.22 7c95e794d9, stable-4.19 6dd278418c; in dev-qubes; missing in r44 and r43)

Reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from `PI_MODEL` of this session), which is not the family of the Gemini 4 Neon finders. I read only the `## LEAD` header and the claim of each lead, then the code. No refusal happened in this session.

Code read:
- r44: `/srv/lanes/xenwave/trees/r44` (Xen `RELEASE-4.22.0` plus the 64 patches of qubes-vmm-xen `main` `9b0525df4bcc`; the only XSA patch in it is `0500-xsa515.patch`).
- r43: `/srv/lanes/xenwave/trees/r43` (Xen `RELEASE-4.19.6` plus the 84 patches of `release4.3` `60777e871b5a`, including `0507`-`0509` XSA-535, `0511` XSA-537, `0512` XSA-538, `0513`/`0514` XSA-552).
- dev-qubes: `/srv/qubes-lab/repos/xen` `origin/dev-qubes` `119f9b8f47` (22 Nov 2026).
- Upstream: `XEN-WAVE-SETUP-20261219/work/xen.git` `staging` `4d908c5ec8` (18 Dec 2026), `stable-4.22` `59e7e39179`, `stable-4.19` `f671f965a5`.

Line numbers are r44 unless stated. Every "missing" or "present" in the newer-code notes comes from a grep for the fix's own code on each branch, not from commit dates.

## Qubes defaults used for reach

- `xen/.config`: `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_HAS_PASSTHROUGH=y`; `CONFIG_PV32`, `CONFIG_XSM`, `CONFIG_DEBUG`, `CONFIG_MEM_SHARING` and `CONFIG_MEM_PAGING` are off. So the dummy XSM policy decides, and `ASSERT()`/`ASSERT_UNREACHABLE()` are compiled out.
- AppVMs are PVH. HVM qubes, `sys-net` and `sys-usb` among them, have a PV64 stub domain with one vCPU. dom0 is PV64. No translated domain has device-model or control rights over another domain.
- An HVM or PVH vCPU at CPL 0 in 32-bit or 16-bit mode reaches the compat handlers: `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:115-126,174`) and `hvm_memory_op()` (`:32-35`). A compromised qube kernel can enter such a code segment, so the compat paths count as reachable from any HVM or PVH qube.
- Grant tables v2 are off: `GNTTAB_MAX_VERSION` is 1 (`xen/common/grant_table.c:185-189`, Qubes patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` in both trees).

---

## X44-0125-01 (`xen/arch/x86/mm/p2m.c:2083`)

- Code: `xenmem_add_to_physmap_one()` takes the P2M lock through `get_gfn()` (`:2062`) and, if the target GFN holds ordinary RAM, frees that page with `guest_remove_page()` (`:2083`). It holds no reference of its own on the old page, and `guest_remove_page()` drops the last one (`memory.c:550-552`) while the EPT/NPT flush is still deferred until the `put_gfn()` at `:2095`.
- Reach: any HVM or PVH qube with `XENMEM_add_to_physmap` or `_batch` on itself (`xsm_add_to_physmap(XSM_TARGET)`), or a stub domain on its target.
- Effect: the page goes back to the heap while other vCPUs of the qube may still hold a stale P2M TLB entry to it.
- Newer code: XSA-535 part 2 (`a644c78e97` takes `get_page(prev_page, d)` before the removal and puts it after `put_gfn()`). Present in staging and r43 (`r43 p2m.c:2085-2088`), absent in r44 and dev-qubes.
- Earlier reports: the tracker record of the R4.4 4.22.0 XSA gap lists XSA-535 as missing from the R4.4 development package.

## X44-0125-02 (`xen/arch/x86/mm/p2m.c:1959`)

- Code: `p2m_add_foreign()` has the same order: `get_gfn(tdom)` (`:1951`), `guest_remove_page(tdom)` (`:1959`), `put_gfn()` only at `:1980`, with no reference on the old page.
- Reach: only a translated domain with `XSM_TARGET` over the foreign domain (`:1928`), that is PVH dom0 or a translated device model. Qubes has none of these.
- Newer code: XSA-535 part 3 (`768deeb73e`). Present in staging and r43 (`r43 p2m.c:1940-1943,1972-1973`), absent in r44 and dev-qubes.

## X44-0125-03 (`xen/arch/x86/mm/p2m.c:2074`)

- Code: `xenmem_add_to_physmap_one()` refuses only `p2m_mmio_direct` at the target GFN (`:2074`), and `p2m_add_foreign()` checks no type at all, so grant and foreign P2M entries can be replaced through the generic removal paths. `p2m_add_page()` refuses every `p2m_is_special()` type.
- Reach and effect: a qube can overwrite its own grant-mapped slot, which only breaks its own later grant unmap. The foreign-entry case (removing an ioreq page that lost its other references) needs a translated device model, which Qubes doesn't use.
- Newer code: `4565af2182` refuses `p2m_is_special()` slots in both functions; in staging and stable-4.22 (4.22.1), absent in r44, r43 and dev-qubes.

## X44-0125-04 (`xen/arch/x86/mm/p2m.c:2022`)

- Code: the `XENMAPSPACE_gmfn` move takes no grant-table lock, so a v2 status frame that is mapped in the P2M can be moved while `gnttab_unpopulate_status_frames()` reads its M2P entry and frees it.
- Reach: only with grant tables v2, which need `gnttab=max-ver:2` on the Xen command line under Qubes (patch 1015).
- Newer code: XSA-540 (`d2cb35d1b1`), whose commit message lists this exact race, keeps status frames for the domain's lifetime. Present in staging, stable-4.22 and stable-4.19; absent in r44, r43 and dev-qubes.

## X44-0125-05 (`xen/arch/x86/mm/p2m.c:2163`)

- Code: `relinquish_p2m_mapping()` clears each `p2m_map_foreign` entry (`:2163`) without holding a page reference. Since `ac607edc2e` (in 4.22.0, not in 4.19.6), `p2m_entry_modify()` refuses such a removal unless the caller holds one (`asm/p2m.h:1095-1106`). An allocated page with only its allocation reference and the P2M's reference has a count of 2 and is refused. The loop stops, and destruction returns `-EILSEQ` on every retry.
- Reach: only a translated domain can hold foreign entries (`XSM_TARGET`/`XSM_DM_PRIV` over another domain; `acquire_resource()` refuses self at `memory.c:1433`). No such domain exists under Qubes defaults.
- Effect where reachable: a domain that never finishes dying, holding pinned foreign pages. On debug builds, the `ASSERT_UNREACHABLE()` fires.
- Newer code: unchanged in staging and dev-qubes. r43 lacks `ac607edc2e` and isn't affected.
- Earlier reports: XV-012 judged the same defect, X44-0108-03, as code-note, and I agree.

## X44-0126-01 (`xen/arch/x86/mm/paging.c:742`)

- Code: `do_paging_domctl_cont()` (hypercall 49, in the PV and HVM tables, `hypercall-defs.c:296`) returns `-ESRCH` for a missing domain ID before `xsm_domctl()` refuses an unprivileged caller with `-EPERM` (`:742-746`). Since `a89ca78901` (in 4.22.0), `do_domctl()` answers unprivileged callers `-EPERM` in that case (`domctl.c:370-372`). This continuation entry was not changed with it.
- Reach: any domain, both trees (r43 `paging.c:762-766`).
- Effect: tells a qube whether a domain ID exists. The same answer already comes from many unprivileged calls that look the domain up before their XSM check: `EVTCHNOP_status` and `EVTCHNOP_alloc_unbound` (`event_channel.c:326-328,1132-1134`), `XENMEM_current_reservation`, `XENMEM_add_to_physmap` and `XENMEM_exchange` (`memory.c:744-747,1660-1662,1707-1709`), and the grant-table queries. So this entry discloses nothing new.
- Why code-note: a real inconsistency with upstream's own intent in `a89ca78901`, with no effect beyond information already available. It belongs to the same class as X44-0016-01/02 (XV-002: code-note) and V-001B-01/02.
- Newer code: unchanged in dev-qubes and staging.

## X44-0126-02 (`xen/arch/x86/mm/physmap.c:47`)

- Code: for a PV domain, `guest_physmap_add_page()` writes the M2P entry (`:47`) without holding a reference on the page. A page that another vCPU frees in between can get the old owner's GFN written into its M2P slot after it has gone to a new owner.
- Reach: a multi-vCPU PV domain (`populate_physmap`, `memory_exchange`), or two cooperating PV domains with `GNTTABOP_transfer`. Qubes PV stub domains have one vCPU.
- Newer code: unchanged in r43, dev-qubes and staging.
- Earlier reports: tracker advisory 22 describes the same race. Its 12 December re-check found no path from the stale M2P value to memory corruption or a leak. Nothing in this review changes that.

## X44-0129-01 (`xen/arch/x86/x86_64/mm.c:949`)

- Code: `XENMEM_machphys_mfn_list` walks the M2P mapping and copies its host MFNs and extent count to the caller (`:949-987`). `hvm_memory_op()` blocks only `XENMEM_machphys_mapping` (`hvm/hypercall.c:26-30`), so 64-bit HVM and PVH callers reach it. There is no domain-type or XSM check.
- Effect: host physical addresses of the M2P table, and the host's `max_page`. It gives no access to that memory.
- Newer code: unchanged in r43, dev-qubes and staging.
- Earlier reports: X44-0007-01 is the same defect seen from `hvm_memory_op()`, judged confirmed-source by XV-001B. That lane ran mostly on Gemini 4 Neon after a Claude refusal, so this is the first cross-family reading of it. I agree with its reach and effect, and its weight is low.

## X44-0130-01 (`xen/common/compat/memory.c:516`)

- Code: for `XENMEM_increase_reservation`, compat never fills the xlat slots (`:122`), and for translated callers the native call doesn't write them either. The copy-out loop then reads stale xlat data, and `BUG_ON(pfn != ...)` at `:516` fires on a value above 32 bits.
- Reach: any HVM or PVH qube in 32-bit mode.
- Newer code: XSA-550 (`5bbc5247c3`) skips the copy-out for translated callers. It is in staging, stable-4.22 and stable-4.19, and missing from r44, r43 and dev-qubes. The Qubes XSA tracker does not rate XSA-550 as affecting Qubes, and it is a host crash (DoS), which the Qubes threat model doesn't cover.
- Earlier reports: tracker 11327-03 and the XSA-542 to 551 mapping.

## X44-0130-02 (`xen/common/compat/memory.c:193`)

- Code: `XENMEM_exchange` with an order difference of 10 or more (for example `in.extent_order = 0`, `out.extent_order = 10`, and zero extents) passes every check before `:191` and reaches a plain `printk()`. A level-less `printk()` gets `XENLOG_DEFAULT` 2 (INFO), and the release-build host lower threshold is 3 (`drivers/char/console.c:152-166`). So every call prints one line, with no rate limit, before any domain or privilege check.
- Reach: any HVM or PVH qube in 32-bit mode, no privilege, no memory needed.
- Effect: a qube can fill the hypervisor console ring (`xl dmesg`) and push out other messages at the rate it can make hypercalls. It also spends `console_lock` time, which matters only if a serial console is configured. There's no crash and no memory effect.
- Why no test is needed: the level, the threshold and the path are all fixed in the source, and nothing on the path depends on timing or hardware. The weight is low (log noise). `gprintk(XENLOG_WARNING, ...)` or `gdprintk()` would rate-limit or drop it.
- Newer code: unchanged in r43, dev-qubes and staging. Earlier reports: none found.

## X44-0130-03 (`xen/common/compat/memory.c:36`)

- Code: since `2209c36007` (2021), the AMD IOMMU code first calls the callback with `nr == 0` to ask whether a device matches (`drivers/passthrough/amd/iommu_map.c:725,733`). The native callback answers that probe with `if ( !nr ) return 1;` (`memory.c:1237-1238`). The compat copy lacks the line, so it stores a `{0, 0}` entry for every probe and counts it.
- Reach: a 32-bit HVM or PVH caller on an AMD host. The call itself has no privilege check (see X44-0133-01).
- Effect: wrong output for the caller only. It gets extra `{0, 0}` entries, may get `-ENOBUFS`, and a `-EFAULT` from a probe is taken as a match. With `XENMEM_RDM_ALL`, the number of extra entries also tells the caller how many host BDFs the IVRS table covers, which adds little to what X44-0133-01 already exposes.
- Newer code: unchanged in dev-qubes and staging. Earlier reports: none for the compat copy.

## X44-0130-04 (`xen/common/compat/memory.c:382`)

The compat entry of `XENMEM_reserved_device_memory_map` (`:382-407`) has no privilege check, like the native one. It is the same defect as X44-0133-01, and the verdict and reasoning are there.

## X44-0130-05 (`xen/common/compat/memory.c:733`)

- Code: when a compat `XENMEM_exchange` needs more than one xlat batch, `:733` puts the progress into `cmd`, and the next pass hands that `cmd` unchanged to `do_memory_op()` (`:481`), which refuses `XENMEM_exchange` with a non-zero start extent (`memory.c:1634-1636`). `XENMEM_acquire_resource` masks `cmd` for this reason (`:444`), and the exchange case doesn't.
- Reach: a 32-bit HVM or PVH qube (and 32-bit PV, which is off) exchanging more extents than one batch holds (more than about 500 at equal orders).
- Effect: the second batch fails with `-EINVAL` after the first batch's `nr_exchanged` was written back. Only the caller is affected.
- Newer code: unchanged in dev-qubes and staging.

## X44-0130-06 (`xen/common/compat/memory.c:199`)

- Code: `end_extent += start_extent` (`:199`) wraps in 32 bits when the guest passes `nr_exchanged` within one batch of `UINT_MAX`. The short native request then fails its own `nr_exchanged > in.nr_extents` check (`memory.c:687`).
- Effect: `-EINVAL` for a request no real qube can make (four billion order-0 extents). There's no memory access with the wrapped value.
- Related: V-002-01 (XV-002: needs-lab) uses the same input range for a different defect, the compat handle arithmetic past 4 GiB for 32-bit PAE guests. This lead adds nothing to it.

## X44-0130-07 (`xen/common/compat/memory.c:531`)

- Code: when the native call has set up a continuation (`split < 0`) and the copy-out to the guest fails, `:531` stores `(start_extent << MEMOP_EXTENT_SHIFT) | op` in `rc`. The HVM entry writes the handler's return value into EAX (the 32-bit `call_handlers_hvm32()`), and because `hcall_preempted` is still set the guest re-executes VMCALL (`hvm/hypercall.c:195`). The hypercall number is therefore this value (0, 6 or 64 and above) instead of `__HYPERVISOR_memory_op`, and the retried call fails with `-ENOSYS`. The comment's "force it to restart here" doesn't happen.
- Reach: a 32-bit HVM or PVH qube that makes its own result buffer read-only between copy-in and copy-out of a preempted call.
- Effect: the caller's own call fails, and the pages it already populated are never reported to it. No other domain or Xen state is touched.
- Newer code: unchanged since 2007, in dev-qubes and staging.

## X44-0130-08 (`xen/common/compat/memory.c:606`)

- Code: `mem_access_memop()` writes the result of `XENMEM_access_op_get_access` into the native struct (`mem_access.c:106-107`), which for compat callers is the xlat copy, and compat copies nothing back (`:606-607`). So a 32-bit caller never gets the access value.
- Reach: only a caller with `XSM_DM_PRIV` over a remote domain that has a VM-event monitor ring (`mem_access.c:42-56`). Under Qubes that is dom0, which is PV64 and uses the native path.

## X44-0131-01 (`xen/common/mem_access.c:47`)

- Code: `mem_access_memop()` looks up the remote live domain (`:42`) and checks `p2m_mem_access_sanity_check(d)` (`:47`) before `xsm_mem_access()` (`:50`). An unprivileged caller can therefore tell missing, dying, PV and HVM domain IDs apart by error code.
- Effect: domain existence is already exposed as described under X44-0126-01. The extra bits are whether a domain is dying and whether it is PV, which Qubes doesn't treat as secret. The verdict follows XV-002 on the helper leads X44-0016-01/02.
- Newer code: unchanged in dev-qubes and staging.

## X44-0131-02 (`xen/common/mem_access.c:55`)

- Code: `mem_access_memop()` holds only the domain's RCU lock while it reads `d->vm_event_monitor` and its `ring_page` (`:55`). `vm_event_disable()` frees that structure and only then clears the pointer (`vm_event.c`), under `domctl_lock`, which this path doesn't take.
- Reach: a monitor ring exists only after dom0 enables one with `XEN_DOMCTL_vm_event_op` (`XSM_PRIV`), and Qubes never does. Past line 55, `mem_access_memop()` doesn't use the ring structure again.
- Effect where reachable: an 8-byte read of freed heap memory, which stays mapped. The worst outcome is a wrong `-ENODEV` decision.
- Newer code: unchanged in dev-qubes and staging.

## X44-0132-01 (`xen/common/memory.c:354`)

- Code: during domain creation, `populate_physmap()` allocates with `MEMF_no_scrub | MEMF_keep_scrub` and scrubs and assigns the pages itself (`:345-397`). When preempted mid-scrub, it stashes the unassigned block (`stash_allocation()`, `:170-189`), and the continuation takes it back (`:354`). `domain_unpause_by_systemcontroller()` checks `d->pending_scrub` and sets `creation_finished` without `page_alloc_lock` (`domain.c:1721-1734`), and `stash_allocation()` doesn't re-check the flag. So a stash made just after the flag flips is fetched by a continuation that now computes `memflags` without `MEMF_no_scrub`. That continuation skips both the scrub loop and `assign_page()`, and maps the partly unscrubbed, ownerless block into the P2M (`:369-409`).
- Reach: the window exists only while the target domain has never run. The callers that can be there are dom0's single-threaded domain builder and a stub domain that still runs only its trusted image, because its HVM target hasn't executed a single instruction yet. QEMU's own populate calls during startup use order 0, which never stashes (`:382`). No attacker-controlled domain is in that window, and once `creation_finished` is set it stays set.
- Effect where reachable: stale data of earlier page owners mapped into the new domain, and pages that no domain owns.
- Why code-note: a real missing re-check that only the toolstack's own concurrency could trigger. Taking `page_alloc_lock` around the flip, or refusing a stash once `creation_finished` is set, would close it. Unchanged in dev-qubes and staging. r43 doesn't have the deferred-scrub code. Earlier reports: none.

## X44-0132-02 (`xen/common/memory.c:242`)

- Code: a `XENMEMF_populate_on_demand` request may use `MAX_ORDER` (`:242-244`) for any caller with `XSM_TARGET` over another domain (`:283-289`). A stub domain can therefore mark one 1 GiB range of its target as PoD in a single extent, which runs without preemption.
- Newer code: unchanged in dev-qubes and staging.
- Earlier reports: EXP-U4-04 measured about 51-59 ms per extent on release builds and rated it `bug:low`. The RFC is on xen-devel (13 Dec 2026).

## X44-0132-03 (`xen/common/memory.c:552`)

- Code: `guest_remove_page()` drops the allocation reference and its own reference (`:550-552`) before `put_gfn()` (`:556`) releases the P2M lock and runs the deferred EPT/NPT flush.
- Reach: any HVM or PVH qube with `XENMEM_decrease_reservation` on itself, with two or more vCPUs to use a stale entry.
- Newer code: XSA-535 part 1 (`6019959aec`, "Do the final put page after the p2m flush"). In staging and r43 (`r43 memory.c:444-448`), missing in r44 and dev-qubes.
- Earlier reports: the tracker record of the R4.4 4.22.0 XSA gap.

## X44-0132-04 (`xen/common/memory.c:513`)

- Code: `guest_remove_page()` accepts any page the domain owns (`:513`), including Xen-heap pages shared with it (`shared_info`, grant frames), and drops their allocation reference (`:550`).
- Effect: the qube breaks its own special pages. The cross-domain consequence (the reference imbalance on soft reset) is XSA-548, which the tracker already maps.
- Newer code: `1c07278d90` refuses special pages. In staging only, absent in r44, r43 and dev-qubes.

## X44-0132-05 (`xen/common/memory.c:939`)

- Code: on the `fail:` path, `memory_exchange()` hands stolen input pages back with `assign_pages(..., MEMF_no_refcount)` and frees them if that fails because the domain is dying (`:938-943`). `steal_page()` with `MEMF_no_refcount` left `tot_pages` unchanged (`mm.c:4448`), and freeing an ownerless page doesn't lower it either. So `tot_pages` stays too high, unlike the success-path dying branch, which corrects it (`:883-893`). The domain's reference for owning pages is then never dropped.
- Reach: `steal_page()` refuses HVM and PVH domains (`mm.c:4391`), so only PV domains are affected. `domain_kill()` pauses the domain before it sets `is_dying` (`domain.c:1319-1320`), and `domain_pause()` waits until every vCPU has left Xen. A domain's own exchange therefore never sees itself become dying mid-call. Only a remote caller with `XSM_TARGET` over a PV domain, that is dom0, can be in that state.
- Effect where reachable: a dead PV domain that never goes away (a zombie holding its `struct domain`).
- Why code-note: a real accounting gap on the error path, which only dom0's own concurrency can trigger. Unchanged in dev-qubes and staging.

## X44-0132-06 (`xen/common/memory.c:704`)

- Code: `memory_exchange()` checks the input list from `nr_exchanged` (`:704-709`) but starts the first chunk at `nr_exchanged` rounded down to a chunk boundary (`:763,781-782`). The native path doesn't require `nr_exchanged` to be aligned, while compat does (`compat/memory.c:172`). With an unaligned value, up to 511 entries below the checked range are read with the unchecked copy, and on failure `nr_exchanged` is written back smaller than the guest passed (`:951`).
- Reach: any PV domain. HVM and PVH callers get `-EOPNOTSUPP` from `steal_page()` at the first page.
- Effect: the extra reads stay inside the caller's own address space. For PV, `guest_access_mask_ptr` (with `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`) turns any pointer below `HYPERVISOR_VIRT_END` into a non-canonical one, so Xen's range faults instead of being read. The values read are the caller's own entries, and `steal_page()` only takes pages the caller owns. The result is a re-exchange of the caller's own extents and a confusing progress count.
- Newer code: unchanged in dev-qubes and staging.

## X44-0132-07 (`xen/common/memory.c:1063`)

- Code: `xenmem_add_to_physmap()` suppresses IOTLB flushes during the batch and then flushes only the range it touched, or nothing when no page was done.
- Reach: a qube with a PCI device (`sys-net`, `sys-usb`) or its stub domain.
- Newer code: XSA-537 (`1de334a3ef`) forces a full IOTLB flush. In staging and r43 (`r43 memory.c:939`), missing in r44 and dev-qubes.
- Earlier reports: tracker advisory 80 (R4.4 builds affected), and the 15 December XSA record in `proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/`.

## X44-0132-08 (`xen/common/memory.c:1227`)

The native callback that fills the `XENMEM_reserved_device_memory_map` buffer is correct itself. The lead is the missing privilege check of its caller, X44-0133-01.

## X44-0132-09 (`xen/common/memory.c:1379`)

- Code: `_acquire_resource()` returns MFNs without holding page references (`acquire_ioreq_server()`, `:1331-1340`). For a translated caller, `acquire_resource()` passes them to `set_foreign_p2m_entry()` (`:1505-1511`), whose x86 version ignores its `fd` argument (`p2m.c:1175-1182`). `p2m_entry_modify()` then takes a reference for whichever domain owns the page at that moment (`asm/p2m.h:1072`). A page freed and reallocated in between (for example by destroying the ioreq server concurrently) would be mapped into the caller whoever owns it.
- Reach: the translated branch needs `paging_mode_translate(currd)` and `XSM_DM_PRIV` over the target (`:1437,1495`). Under Qubes defaults, device models are PV stub domains, which get the MFN list back and map it through `mmu_update`, where ownership is checked. dom0 is PV too. No Qubes domain reaches the translated branch.
- Why code-note: a plausible race for PVH device-model domains or PVH dom0, which Qubes doesn't use. Upstream Arm checks `get_page(page, fd)` and x86 doesn't. Unchanged in dev-qubes and staging.

## X44-0133-01 (`xen/common/memory.c:1995`)

- Code: `do_memory_op()` answers `XENMEM_reserved_device_memory_map` (`:1995-2020`) with no XSM or domain-type check, and so does the compat entry (`compat/memory.c:382-407`). The public header calls it a toolstack call (`public/memory.h:579-583`, inside `__XEN__ || __XEN_TOOLS__`). Its only callers in the tree are libxc and libxl in dom0 (`tools/libs/ctrl/xc_domain.c:797`, `tools/libs/light/libxl_dm.c:393,405`). The other toolstack-only memory ops check privilege (for example `XENMEM_set_pod_target` and `XENMEM_claim_pages` with `XSM_PRIV`).
- Reach: any domain, PVH, HVM or PV, on every Qubes host (IOMMU is mandatory).
- Effect: with `XENMEM_RDM_ALL` the caller gets the host's firmware-reserved ranges (RMRR on Intel, IVMD and exclusion ranges on AMD) as host frame numbers. With a chosen `seg:bus:devfn`, it gets the ranges of one host device. On AMD, each call walks up to `ivrs_bdf_entries` BDFs without preemption and takes `pcidevs_lock` for each BDF without an IOMMU (`iommu_map.c:702-723`).
- Why no test is needed: the missing gate and what it returns are fixed in the source. Its weight is low: the ranges are static firmware data, not a secret of another qube and not Xen addresses (as EXP-U19 also noted), and the AMD walk is bounded and only costs time, which is a DoS question outside the Qubes threat model. So no lab test is proposed.
- Related leads in other chunks, not yet verified by any XV lane: X44-0157-02 (the AMD walk), X44-0159-02 (`iommu_get_reserved_device_memory()`), X44-0162-02 (VT-d), and X44-0162-01, which claims an out-of-bounds read in the VT-d RMRR scope walk behind this same call. If X44-0162-01 holds, this missing check exposes it to every qube, and the weight here goes up.
- Newer code: unchanged in r43, dev-qubes and staging. Earlier reports: `work/EXP-U19/covered-clean.md:73` and `work/XF44-0007/CHECKLIST.md:79` noted the missing check and judged the data non-secret.

## X44-0133-02 (`xen/common/memory.c:1588`)

The same PoD `MAX_ORDER` path as X44-0132-02, seen from the `do_memory_op()` side (`:1588-1596`). Duplicate of EXP-U4-04.

## X44-0133-03 (`xen/common/memory.c:2112`)

- Code: `check_get_page_from_gfn()` returns `-EPERM` for `p2m_mmio_direct` (`:2106-2113`, added by XSA-378). Two callers (`get_paged_frame()` in the grant code and `hvmemul_acquire_page()`) send unknown errors to `ASSERT_UNREACHABLE()` and then fall through to their `-EINVAL` handling.
- Effect: a crash only on a debug hypervisor. Qubes ships release builds, where the caller gets `GNTST_bad_page` or the equivalent error.
- Earlier reports: tracker 11327-09 and the queue item `XKe2e2-xen-03-gnttab-eperm`.

## X44-0134-01 (`xen/common/page_alloc.c:1106`)

- Code: while a domain is being built, `populate_physmap()` passes `MEMF_no_tlbflush` (`memory.c:246-256`). The plan is that `alloc_heap_pages()` skips the flush and `populate_physmap()` flushes once at the end, from `accumulate_tlbflush()` on each page (`memory.c:399-404,420-421`). But `alloc_heap_pages()` calls `init_free_page_fields()` on every page (`page_alloc.c:1106`), which writes `u.inuse.type_info = 0` (`:966-970`; x86 uses the default `PGT_TYPE_INFO_INITIALIZER` 0, `:175-176`). That field shares storage with `u.free.need_tlbflush` (`asm/mm.h:176-197`). When `populate_physmap()` later calls `accumulate_tlbflush()` (`include/xen/mm.h:602-614`), the flag is always 0, so the deferred flush never runs. The same order is in r43 (`page_alloc.c:1041-1045`, `memory.c:185,285`) and in the 2016 commit that added the deferral (`bbb17f6f12`). So pages given to a domain under construction have never had the safety flush that `mark_page_free()` requests for pages freed by an owner (`page_alloc.c:1526-1527`).
- Reach: a PV domain can keep a writable TLB entry for one of its own pages after removing the mapping with `mmu_update`, and then free the page with `XENMEM_decrease_reservation`. Xen relies on the flush at reallocation for exactly this case, as the comment at `memory.c:248-253` and the `bbb17f6f12` commit message say. Under Qubes defaults, the PV domains are the stub domains of HVM qubes (`sys-net-dm`, `sys-usb-dm` and others), which a compromised HVM qube can take over through QEMU. Every qube start, disposables and preloaded disposables included, runs `populate_physmap()` with the flag in dom0. The stale entry lives only while that pCPU doesn't flush (no switch to another domain, no full flush), and the freed page has to be among those given to the new domain.
- Effect, if a stale entry survives: the stub domain can read and write memory of the qube being built, that is its kernel image and anything it later keeps in those pages. That would be a cross-qube confidentiality and integrity break, which only a test can settle.
- What a test should observe: on a lab hypervisor built from r43 or r44 with one added counter or printk (no exploit code), log `pg->u.free.need_tlbflush` and `tlbflush_timestamp` for each page `alloc_heap_pages()` hands to `populate_physmap()` while `!d->creation_finished`. Log it once before `init_free_page_fields()` and once at `memory.c:401-403`, and count the `filtered_flush_tlb_mask()` calls at `memory.c:420-421`. Then free pages from a PV test domain and start an ordinary domain with `xl create`. Expected before a fix: pages with the flag set before the reset, always 0 at the deferred check, and zero deferred flushes. Expected with the XSA-511 patch applied: `alloc_heap_pages()` itself calls `filtered_flush_tlb_mask()` for those pages. A stronger check, without exploit code, could show that a PV test domain's stale TLB entry still reads a marker that dom0 writes into the new domain's page. The lab lane should decide whether that step is needed.
- Newer code: the XSA-511 patch (`ed7e656e6c`) removes `MEMF_no_tlbflush` and always flushes in the allocator before scrubbing. It is in staging, dev-qubes, stable-4.22 (`7c95e794d9`) and stable-4.19 (`6dd278418c`), and missing from r44 and r43. The XSA-511 text describes only the scrub-before-flush order under `xsm=silo scrub-domheap`, not this dead deferral. The Qubes XSA tracker rates XSA-511 as not affecting Qubes (tracker stable-4.22 comparison; `work/EXP-U24-ver` and `work/EXP-U68/covered-clean.md` also treat it as inapplicable), so R4.3's 4.19.6-9 doesn't carry the patch, although stable-4.19 does.
- Earlier reports: X44-0137-02 (chunk X44-0137, lane XF44-0137) is the same defect seen from `accumulate_tlbflush()` and has no XV verdict yet. The lab lane should treat the two as one.

## X44-0134-02 (`xen/common/page_alloc.c:1402`)

- Code: `scrub_free_pages()` scrubs dirty free pages without flushing first (`:1400-1409`), and `alloc_heap_pages()` scrubs or checks pages (`:1111-1144`) before its own flush at `:1146`. A PV domain with a stale TLB entry can therefore write into a page after it was scrubbed and before the flush.
- Effect: a page handed out with contents the old owner wrote after scrubbing. That is a channel between colluding domains and a wrong "scrubbed" guarantee under `scrub-domheap`. The new owner's later data isn't exposed, because the allocator flushes before returning the page. Qubes builds with `CONFIG_SCRUB_DEBUG=y`. `scrub_debug` is set only on the `bootscrub=on` path (`page_alloc.c:2410`), and then a write after the scrub can make `check_one_page()` hit its `BUG_ON` (`:825-839`). Under the default `bootscrub=idle` (`:209`) that check returns at once.
- Newer code and reports: exactly XSA-511 (same fix and branch state as under X44-0134-01). The stronger default-configuration case is the dead deferral of X44-0134-01, not this lead.
