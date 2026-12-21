VERDICT X44-0106-01: code-note
VERDICT X44-0108-01: duplicate X44-0038-01 (XF44-0038, tracker work/XF44-0038/FINDINGS.md; same remote unlocked walk through hvmop_get_mem_type, which no XV lane has verified yet; my own reading of the shared root cause is needs-lab, see below)
VERDICT X44-0108-02: code-note
VERDICT X44-0108-03: code-note
VERDICT X44-0109-01: code-note
VERDICT X44-0111-01: needs-lab
VERDICT X44-0112-01: needs-lab
VERDICT X44-0112-02: needs-lab
VERDICT X44-0112-03: code-note
VERDICT X44-0112-04: needs-lab
VERDICT X44-0113-01: duplicate tracker work/EXP-U68/covered-clean.md:89 and work/EXP-U26/notes/02-pv-mmu-physdev.md:52 (upstream fix f78ced6adb, absent from r43 and r44, present in dev-qubes)
VERDICT X44-0113-02: needs-lab
VERDICT X44-0113-03: code-note
VERDICT X44-0113-04: needs-lab
VERDICT X44-0114-01: code-note
VERDICT X44-0114-02: duplicate tracker C-02 (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:33,172; advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:131)

Lanes XF44-0105, XF44-0107 and XF44-0110 raised no leads (no `## LEAD` line in their FINDINGS.md).

# XV-012: second review of the leads from XF44-0105 to XF44-0114

All ten finder lanes ran on `ai-gateway/gemini/gemini-4-neon` for every assistant message (their `out.jsonl` on aws2: 56, 83, 55, 75, 109, 38, 56, 79, 66 and 58 messages). This lane ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5` and the same model through `ai-gateway-anthropic`), so the review is from another model family. It is a source review only. No tests were run and no test code was written.

Trees: `/srv/lanes/xenwave/trees/r44` (Xen 4.22.0 with the qubes-vmm-xen `main` queue) and `trees/r43` (Xen 4.19.6, `release4.3` rel 9) on aws2, and `QubesOS/xen` `dev-qubes` `119f9b8f47` on the lab host (`/srv/qubes-lab/repos/xen`). Line numbers are r44 unless stated. Every function named in a lead was compared between r44 and dev-qubes, and between r44 and r43; the results are given per lead.

Build facts used for reach (`trees/r44/xen/.config`): `CONFIG_PV=y`, `CONFIG_HVM=y`, `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_PV_LINEAR_PT is not set`, `# CONFIG_MEM_SHARING is not set`, `# CONFIG_MEM_PAGING is not set`, `# CONFIG_XSM is not set` (dummy policy, `xen/include/xsm/dummy.h`), `# CONFIG_DEBUG is not set` (ASSERTs compiled out, BUG_ON kept). PDX offset compression is the x86 default (`xen/common/Kconfig:62`). The stub domain is PV with one vCPU (`tools/libs/light/libxl_dm.c:2070,2082,2085`). libxl gives a stub domain I/O permissions for the passthrough device but does not assign the device to it (`libxl_pci.c:1438`, `if (!isstubdom)` around `xc_assign_device`), so a stub domain has no IOMMU context of its own.

---

## X44-0106-01 | xen/arch/x86/domain_page.c:72 | fast-path cutoff for the PV directmap computed with `__pa()` of an address that offset compression may not back

VERDICT X44-0106-01: code-note

- Defect: `map_domain_page()` (`domain_page.c:71-74`), `mapcache_domain_init()` (`:233-236`) and `map_domain_page_global()` (`:304-307`) decide whether an MFN lies inside the part of the directmap that PV page tables map by comparing it with `PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))`. Under `CONFIG_PDX_OFFSET_COMPRESSION`, `__pa()` ends in `directmapoff_to_maddr_xlate()` (`xen/include/xen/pdx.h:239-243`), which adds the lookup-table offset of the PDX region that contains the address. The result is only meaningful when the directmap offset 5 TiB - 1 falls on RAM. `pfn_pdx_compression_setup()` (`xen/common/pdx.c:349-517`) sizes every region to the largest RAM range, so a region can end in an unbacked tail. If the 5 TiB offset lands in such a tail of region k, the cutoff overshoots into region k+1's MFNs. If it lands in an unused table slot, `pdx_pfn_lookup[]` is 0 there and the cutoff drops to the raw 5 TiB. I followed the finder's four-range layout through the setup code (shifts 29, region size 2 TiB, `pdx_pfn_lookup[2] = 1152 GiB`, gain test passes): the cutoff becomes 6272 GiB - 4 KiB while range 3 sits at directmap offsets 6144 to 6208 GiB, beyond the 16 Xen L4 slots a PV L4 carries.
- Reach: no domain chooses the value. The PDX layout comes from the firmware memory map at boot. A guest can only supply MFNs of its own pages after that.
- Effect: when the cutoff is too low (realistic sparse hosts with RAM above 5 TiB, such as the four-socket layout cited in `c5c45bcbd6`), PV vCPUs use the mapcache and `map_domain_page_global()` uses `vmap()` for frames that are in the directmap anyway. That costs performance and vmap space. When it is too high (contrived layouts), `mfn_to_virt()` returns addresses that PV page tables do not map. The same overshoot also reaches `setup.c:1775` (directmap limit for the boot allocator) and `setup.c:1908` (xenheap limit), so on such a host the PV dom0 that Qubes uses would most likely fail early at boot rather than leave a guest-usable gap. That is a hardware-dependent robustness defect, not something a guest can steer.
- Newer code and other tree: the three comparisons are identical in dev-qubes (`mapcache_domain_init()` now returns void and no longer calls `create_perdomain_mapping()`, with no change to the cutoff). `pdx.c` in dev-qubes only gains `c161c11875` (merge of a contained range). r43 is not affected: Xen 4.19 uses mask compression, where `__pa()` stays monotonic.
- Earlier reports: none. XF44-0013 and XF44-0122 cite this cutoff only as a precondition.
- Same pattern elsewhere: see V-012-01 to V-012-03.

## X44-0108-01 | xen/arch/x86/include/asm/p2m.h:541 | unlocked P2M lookup used on a domain whose P2M is being torn down

VERDICT X44-0108-01: duplicate X44-0038-01 (XF44-0038, tracker work/XF44-0038/FINDINGS.md; same remote unlocked walk through hvmop_get_mem_type, which no XV lane has verified yet; my own reading of the shared root cause is needs-lab, see below)

- The helper itself: `get_gfn_query_unlocked()` (`p2m.h:541-548`) walks the host P2M with `locked = 0` by design. Its callers on the current domain (`hvm/emulate.c:353,1855,1937,2016-2017,2157`, `hvm/mmio.c:16`, `hvm/vmx/vmx.c:3911,3941`, `hvm/mtrr.c:350`) use the result as a type hint for the guest's own emulation. The only caller that uses the returned MFN to touch memory, `common/memory.c:506`, sits under `p2m_is_shared()` and is dead with mem-sharing off. `hvm/mmio.c:16` needs a sub-page MMIO range, which Qubes does not set up. A stale or torn read therefore only misleads the calling domain's own emulation.
- Torn read on AMD: `p2m_pt_get_entry()` reads the live entry twice, flags at `p2m-pt.c:831`/`:873` and MFN at `:861`/`:900` (and `:901`), without `read_atomic()`. EPT reads each entry once (`p2m-ept.c:331-334`). The effect again stays with the calling domain (V-012-04).
- Cross-domain part: `hvmop_get_mem_type()` (`hvm/hvm.c:5026-5079`) locks the target with `rcu_lock_domain_by_any_id()` (`:5037`), which also returns dying domains. It passes `xsm_hvm_param(XSM_TARGET)` (`:5041`, the stub domain on its target) and walks the target's P2M with no lock (`:5054`). During `XEN_DOMCTL_destroydomain`, `p2m_teardown()` (`mm/p2m-basic.c:148-194`) clears the root (`:171`) and frees every other P2M page under `p2m_lock` only. For a dying domain, `hap_free()` (`mm/hap/hap.c:265-270`) hands those pages straight to `free_domheap_page()`, with no grace period for a walker that read an upper-level entry just before. libxl starts the stub domain's destroy chain and the target's in parallel (`libxl_domain.c:1139-1159`), and the stub domain is paused only after its own PCI teardown (`:1274`), so the order is not guaranteed. The fix belongs in the caller: refuse dying domains (for example `rcu_lock_live_remote_domain_by_id()`, `common/domain.c:1292`) or take the P2M lock. That is the same place as X44-0038-01.
- What a test should observe (shared root cause): while an HVM qube is destroyed, count `hvmop_get_mem_type()` calls from its stub domain that pass the XSM check with `d->is_dying != 0` and run during `p2m_teardown()` (instrumented build). Any non-zero count shows the window. Whether a walk then reads a freed page is the follow-up question.
- Newer code and other tree: `get_gfn_query_unlocked()`, `hvmop_get_mem_type()`, `p2m_teardown()` and `hap_free()` are identical in dev-qubes and r43.

## X44-0108-02 | xen/arch/x86/include/asm/p2m.h:1052 | `ioreq.entry_count` not decremented when a 2 MiB mapping replaces an L1 table that holds `p2m_ioreq_server` entries

VERDICT X44-0108-02: code-note

- Defect: `p2m_entry_modify()` counts `p2m_ioreq_server` entries only at level 1 (`p2m.h:1052,1057-1063` and `:1083-1088`). `p2m_add_page()` (`mm/p2m.c:623-812`) lets a 2 MiB mapping cover gfns of type `p2m_ioreq_server`: that type is not "special" (`p2m.h:151-153`) and counts as RAM (`p2m.h:81-88`), so the loop at `:656-717` only clears the M2P entries. `p2m_set_entry()` at order 9 then overwrites the L2 entry, and the old L1 table is freed by `ept_free_entry()` (`p2m-ept.c:229-245`) or `p2m_free_entry()` (`p2m-pt.c:188-206`) without visiting its leaf entries. The count stays above zero for good.
- Reach: the device model (the PV stub domain, `XSM_DM_PRIV` on its target) marks a gfn `HVMMEM_ioreq_server`, and the HVM guest then populates or exchanges a 2 MiB extent over it (`XENMEM_populate_physmap` or `XENMEM_exchange`, order 9 is within the domU limit).
- Effect: only that guest and its device model are affected. `p2m_set_ioreq_server()` (`p2m.c:209`) refuses new mappings with `-EBUSY`, and `hap_enable_log_dirty()` refuses log-dirty mode, which can stop VRAM dirty tracking for that guest. No Xen state outside the domain is involved.
- Newer code and other tree: identical in dev-qubes and r43. A PoD zero-check path reaches the same counter gap (V-012-05, duplicate of X44-0122-01).

## X44-0108-03 | xen/arch/x86/include/asm/p2m.h:1101 | removing a foreign mapping now requires an extra reference that `relinquish_p2m_mapping()` does not take

VERDICT X44-0108-03: code-note

- Defect: since `ac607edc2e` (19 Feb 2026, "No functional change intended"), the `p2m_map_foreign` removal branch (`p2m.h:1090-1110`) returns `-EILSEQ` unless the page's general count is above 2 with `PGC_allocated` (above 1 without it), that is, unless the caller holds an extra reference. `XENMEM_remove_from_physmap` holds one. `relinquish_p2m_mapping()` (`mm/p2m.c:2132-2190`) looks the entry up without a reference (`:2155`) and clears it (`:2163`). A foreign page whose only extra holder is this P2M entry has a count of exactly 2, so the clear fails, the loop stops (`:2165-2172`), and domain destruction returns `-EILSEQ` on every retry. The domain can never finish dying and keeps its memory. The missing rollback of the `switch (nt)` side before that return is latent, since no caller replaces a foreign entry with another foreign or ioreq entry.
- Reach: only a translated (HVM or PVH) domain can hold `p2m_map_foreign` entries. It gets them through `XENMAPSPACE_gmfn_foreign` or `XENMEM_acquire_resource`, which need `XSM_TARGET`/`XSM_DM_PRIV` over the other domain (`dummy.h:541-546,779-784`; `acquire_resource` also refuses self, `common/memory.c:1433`). Under Qubes defaults the device models are PV stub domains and dom0 is PV, so no domain is in that position. Even dom0 cannot put such an entry into an unprivileged HVM guest's P2M, because `xsm_map_gmfn_foreign()` checks the mapping domain's own rights over the foreign one. Non-default setups (PVH dom0, translated device-model or driver domains) would reach it.
- Effect where reachable: an unkillable translated domain and a pinned foreign page. That is a real upstream regression worth an upstream bug report, but nothing under Qubes defaults triggers it.
- Newer code and other tree: identical in dev-qubes (`p2m_entry_modify()` and `relinquish_p2m_mapping()`). r43 lacks `ac607edc2e` and is not affected.
- Earlier reports: none (EXP-U67-ver only archived the xen-devel index line for the patch).

## X44-0109-01 | xen/arch/x86/include/asm/shadow.h:208 | `pv_l1tf_check_pte()` crashes the page-table owner and still returns true without shadow paging

VERDICT X44-0109-01: code-note

- Defect: without `CONFIG_SHADOW_PAGING`, an L1TF-unsafe non-present PTE makes `pv_l1tf_check_pte()` call `domain_crash(d)` and return true (`shadow.h:204-210`). Callers turn that into `-ERESTART`/`-EINTR` (for example `mm.c:2247`, `:1330`) and the hypercall continues.
- Reach: when the page-table owner is the calling domain, the crash pauses its vCPUs and the continuation never runs again, which is the intended behaviour of this build. A foreign page-table owner is only possible through `do_mmu_update`'s upper `foreigndom` bits (`mm.c:4037-4050`). That path needs `xsm_mmu_update` rights over the owner (`dummy.h:646-657`) and refuses owners with refcounting paging modes (`mm.c:4088`). A stub domain's target is HVM, so only dom0 can update another PV domain's page tables.
- Effect: dom0 can loop on its own continuation until the crashed domain is destroyed. Nothing an untrusted domain can start.
- Newer code and other tree: identical in dev-qubes and r43.

## X44-0111-01 | xen/arch/x86/mm.c:1027 | `set_bit(_PGT_non_coherent)` for a foreign WC mapping races with the non-atomic `|= PGT_validated`

VERDICT X44-0111-01: needs-lab

- Defect: for a writable mapping of a page that belongs to an external-paging (HVM) domain, `get_page_from_l1e()` takes no type reference (`mm.c:1002-1007`), yet it still sets `_PGT_non_coherent` in `type_info` for a WC writable PTE (`:1025-1027`). `_get_page_type()` gives the first `PGT_writable_page` reference on a page whose type changes, and then sets `PGT_validated` with a plain read-modify-write (`mm.c:3122`; the comment relies on "validate locked" exclusivity, which only holds against other type-reference takers). If the locked `set_bit` from another CPU lands between that load and store, the store drops `PGT_non_coherent`.
- Reach: on CPUs without `X86_FEATURE_XEN_SELFSNOOP` (never set on AMD; on Intel only cleared for the pre-Ivy Bridge models in `cpu/intel.c:84-105`). A PV stub domain with I/O permissions, which libxl gives it for a passthrough device (sys-net, sys-usb), may use WC (`l1_disallow_mask`). Through `mmu_update` with `foreigndom` set to its target it maps any target RAM page WC and writable. The other side is any first writable type reference on a fresh page of that HVM guest, for example the guest's own `GNTTABOP_copy` into it, `VCPUOP_register_runstate_memory_area`, or `EVTCHNOP_init_control`. Both sides can be repeated at will.
- Effect: the bit is the only record that the page needs the cache flush that `cleanup_page_mappings()` does before the page goes back to the heap (`mm.c:2506`). That flush was added for XSA-402. Losing it skips that flush for a page that had a WC writable alias. Whether a stale cache line can then matter to the page's next owner depends on the CPU and cannot be settled from source.
- What a test should observe: on an AMD host, with a counter or printk added in `get_page_from_l1e()` (WC writable foreign mapping made) and in `cleanup_page_mappings()` (flush taken or skipped), race the two operations on fresh HVM pages and look for pages freed without the flush although a WC writable mapping was recorded for them. Expected: none.
- Newer code and other tree: identical in dev-qubes (`get_page_from_l1e()`, `_get_page_type()` lines 3122 and 1027 unchanged) and r43.
- Earlier reports: none (work/EXP-U26 mentions `get_page_from_l1e()` only in general).

## X44-0112-01 | xen/arch/x86/mm.c:2772 | interrupted devalidation of a partially validated L3/L4 table marks it `PGT_validated`

VERDICT X44-0112-01: needs-lab

- Defect: `demote_l3_table()` and `demote_l4_table()` turn `-EINTR` into `-ERESTART` only when `i < 511` (`mm.c:1952`, `:1983`). For a table that entered partial with `nr_validated_ptes == 511` and `PTF_partial_set` (slot 511's child was left partial by this table, for example after a validation failure at slot 511, `promote_l3_table()` `:1604-1632`, `promote_l4_table()` `:1795-1827`), the first entry handled is 511. If the child's `_put_page_type()` returns `-EINTR`, that `-EINTR` comes back unchanged. `_put_final_page_type()` then sets `PGT_validated` (`:2767-2773`), although the table was never fully validated. For an L4 the Xen slots were also never written by `init_xen_l4_slots()` (`:1836-1841`).
- How `-EINTR` arises: `_put_page_type()` returns `-EINTR` after a failed cmpxchg when a preemption check is pending (`:2836-2839`, `:2889-2890`). A guest can keep the preemption check true with its own `evtchn_upcall_pending`. A failed cmpxchg needs another CPU changing the child's `type_info` at the same moment, for example a second vCPU taking the child's validation lock with `MMUEXT_PIN_L2_TABLE`. On one vCPU I found no way to get there (the only other writers of `type_info` are refused before they modify it).
- Reach: not from any default Qubes domain. Stub domains have one vCPU and all qubes default to PVH or HVM. It is reachable from a PV guest with two or more vCPUs, which Xen security-supports and Qubes allows as `virt_mode=pv` (2 vCPUs by default).
- Effect: a page table whose last slot was never type-referenced by it is treated as validated. `put_old_guest_table()` then records a full reference (`:3193`), so the next devalidation drops a type reference on the child that belongs to someone else. Depending on timing, this either hits `BUG_ON` at `:2813-2815` (host crash) or lets the child's type count reach zero while it is still pinned or in use. While marked validated, the L3/L4 can also be taken by another vCPU on the fast path.
- What a test should observe: in a 2-vCPU PV test guest, leave an L3 partial at slot 511 with `old_guest_table_partial` true, keep an upcall pending on vCPU0, and let vCPU1 pin the slot-511 child at the same time. Look for either "Xen BUG at mm.c:2814" on vCPU0's continuation, or the L3 reported validated (a later pin of it succeeding at once) while its slot-511 child has no type reference from it. Expected: vCPU0 retries without changing the parent's state.
- Newer code and other tree: identical in dev-qubes and r43 (`demote_l3_table()`, `demote_l4_table()`, `_put_final_page_type()`, `_put_page_type()` apart from the IOMMU recovery flag).
- Earlier reports: none for this path. X44-0003-01 (XV-001B: needs-lab) is a different `old_guest_table` misuse in `arch_set_info_guest()`. This lead and X44-0113-02 can share one lab setup.

## X44-0112-02 | xen/arch/x86/mm.c:1604 | validation error at slot 0 drops the parent's record of a reference it holds on the slot-0 child

VERDICT X44-0112-02: needs-lab

- Defect: when L3 or L4 validation resumes at slot 0 with `PTF_partial_set`, slot 0 holds a general reference on its child (the `nr_validated_ptes`/`partial_flags` contract, `asm/mm.h:232-271`). `get_page_and_type_from_mfn()` keeps that reference on any error when `partial_set` is set (`mm.c:1105-1111`). Its comment assumes that after `-EINVAL` `old_guest_table` will carry the cleanup. On failure, `promote_l3_table()` and `promote_l4_table()` only record `partial_flags` and set `old_guest_table` when `i != 0` (`:1604`, `:1795`). At `i == 0` nothing is recorded, `validate_page()` resets `type_info` to 0 because the page is not `old_guest_table` (`:2665-2670`), and the next type change clears `partial_flags` (`_get_page_type()` `:3128`). Nothing will ever drop the child's reference.
- Reach: deterministic from one vCPU, so from a default PV stub domain. (1) Pin an L3 whose slot 0 points to an L2 that is preempted during validation (pending upcall). The L3 is left partial at slot 0 with `PTF_partial_set`. (2) Before resuming, pin and unpin the L2 (this takes over and finishes its partial state), then map it writable. (3) Resume the L3 pin: the L2 is now a writable page, `_get_page_type()` fails with `-EINVAL`, and the error lands at `i == 0`. The guest can repeat this on other pages.
- Effect: one leaked general reference per round. When the domain is destroyed, the leaked pages never reach count 0, so their memory and the domain structure stay allocated (a dying domain that never goes away). That is a host-level memory leak caused by a stub domain.
- What a test should observe: run the sequence above in a 1-vCPU PV test domain, then destroy it. Look for a leftover dying domain (`xl list` shows `(null)`) and the L2 page with a count that no mapping explains (`xl debug-keys q`). Expected: the domain fully released.
- Newer code and other tree: identical in dev-qubes and r43. The L2 variant needs linear page tables, which are off in this build (V-012-08).
- Earlier reports: none.

## X44-0112-03 | xen/arch/x86/mm.c:1994 | `nr_l4_pages` decremented when a never-completed L4 is demoted

VERDICT X44-0112-03: code-note

- Defect: `promote_l4_table()` increments `d->arch.pv.nr_l4_pages` only after full success (`mm.c:1836-1841`). `demote_l4_table()` decrements it whenever demotion ends without error (`:1992-1996`), including for a table that failed or stopped partway through promotion. Any PV domain can drive the counter below zero.
- Effect: the only reader is the restore path in `arch_set_info_guest()` (`domain.c:1428-1475`). It runs for vCPU0 before the guest has started, on behalf of the toolstack, on a fresh domain whose counter the guest has not touched. The wrong count has no effect outside the domain's own bookkeeping.
- Newer code and other tree: identical in dev-qubes and r43.

## X44-0112-04 | xen/arch/x86/mm.c:2255 | dropping a foreign writable PV mapping leaves the mapping domain's TLB unflushed before the owner retypes the page

VERDICT X44-0112-04: needs-lab

- Defect: when a PV domain overwrites a PTE that maps another PV domain's page writable (`mod_l1_entry()`, `mm.c:2255`), or tears down an L1 table that holds one (`demote_l1_table()`, `:1856`), `put_page_from_l1e()` drops the writable type reference with no TLB flush (`:1190-1240`). When the owner later gives the page another type, `_get_page_type()` flushes only the owner's `dirty_cpumask` (`:3050`), so CPUs where the mapping domain last ran keep a writable translation. Release builds do not mark grant PTEs (`_PAGE_GNTTAB` is 0), so a grant mapping can be cleared this way too. Its type reference is then dropped through `put_page_from_l1e()`.
- Reach: two PV domains on different CPUs, one granting a page writable to the other (grant table operations are open to all domains under the dummy policy). Under Qubes defaults these are two stub domains. The finder's two-stub-domain scenario fits the code.
- Effect: if the stale translation survives until the owner validates the page as a page table, the mapping domain can still write that page table. Whether it survives depends on XPTI/PCID behaviour and on what else flushes; a test must show it.
- What a test should observe: domain A grants page P to domain B. B maps it writable, touches it, clears the PTE with `update_va_mapping(..., UVMF_NONE)`, and A pins P as an L1 table. Look for whether B can still store a harmless value through the old address after the pin succeeds. Expected: the store faults.
- Same root cause as X44-0094-01 (XF44-0094: grant-table paths in `pv/grant_table.c`), which no XV lane has verified yet. This lead covers different code sites with the same missing flush, so one lab test covers both. `ptwr_emulated_update()` is a third site (V-012-10).
- Newer code and other tree: `mod_l1_entry()` in dev-qubes only changes how update flags are passed (still no flush). `put_page_from_l1e()` and `demote_l1_table()` are identical, and r43 has the same code.

## X44-0113-01 | xen/arch/x86/mm.c:3093 | IOMMU (un)map failure in `_get_page_type()` drops the type reference through the `BUG_ON` in `_put_page_type()`

VERDICT X44-0113-01: duplicate tracker work/EXP-U68/covered-clean.md:89 and work/EXP-U26/notes/02-pv-mmu-physdev.md:52 (upstream fix f78ced6adb, absent from r43 and r44, present in dev-qubes)

- The defect is real: on an IOMMU failure during a writable-to-other type change, `_put_page_type(page, 0, NULL)` runs on a page that is not `PGT_validated` and hits `BUG_ON` at `mm.c:2813-2815` unless the owner is dying. dev-qubes adds `PTF_recovery` for this call (`f78ced6adb`).
- Reach: only PV domains with IOMMU page-table sync, which under Qubes defaults means dom0 (stub domains get no assigned device, `libxl_pci.c:1438`). The failure comes from IOMMU page-table allocation or flush errors, which no guest chooses. For any other domain, `iommu_map()`/`iommu_unmap()` crash that domain as well (`drivers/passthrough/iommu.c:367-368,438-440`). Both tracker entries already record this as an absent upstream fix with the same reach.

## X44-0113-02 | xen/arch/x86/mm.c:3193 | `put_old_guest_table()` forgets that it only held a partial reference when `_put_page_type()` returns `-EINTR`

VERDICT X44-0113-02: needs-lab

- Defect: with `old_guest_table_partial` true, `put_old_guest_table()` calls `_put_page_type(..., PTF_partial_set)` (`mm.c:3185-3189`). If that call returns `-EINTR`, the flag becomes `(rc == -ERESTART)`, which is false (`:3191-3195`), and the next continuation drops the page as if it held a full, validated type reference. `-EINTR` here can mean "nothing done": the first cmpxchg failed because another CPU changed `type_info`, and a preemption check was pending (`:2836-2839`, `:2889-2890`). The other CPU may have just taken over the partial state to validate the table for itself (`_get_page_type()` takes the lock from a partial page with `nx = x & ~PGT_partial`).
- Reach: same as X44-0112-01. The guest keeps the preemption check true through its own upcall flag, but the failed cmpxchg needs a second vCPU of the same PV domain. Not reachable from default Qubes domains (one-vCPU stub domains). Reachable from PV guests with two or more vCPUs (Xen-supported; Qubes `virt_mode=pv`).
- Effect: on the continuation, if the other vCPU is still validating or was preempted again, `_put_page_type()` hits `BUG_ON` at `:2813-2815` (host crash). If it finished, the continuation drops the other vCPU's type reference, so a pinned or loaded page table can reach type count 0.
- What a test should observe: in a 2-vCPU PV test guest, have vCPU0 leave an L4 in `old_guest_table` with the partial flag set (an `MMUEXT_UNPIN_TABLE` preempted during demotion), keep an upcall pending on vCPU0, and have vCPU1 pin the same L4 at the same time. Look for "Xen BUG at mm.c:2814", or the L4 ending with type count 0 while `PGT_pinned` is set. Expected: vCPU0's continuation returns 0 and leaves vCPU1's reference alone.
- Newer code and other tree: identical in dev-qubes and r43.
- Earlier reports: none for this function (tracker mentions are incidental). Related but different: X44-0003-01 (`arch_set_info_guest()`, XV-001B needs-lab).

## X44-0113-03 | xen/arch/x86/mm.c:3441 | `vcpumask_to_pcpumask()` indexes `d->vcpu[]` after a plain bounds check

VERDICT X44-0113-03: code-note

- Defect: the guest's vCPU mask bit position is checked against `d->max_vcpus` (`mm.c:3439`) and then used for `d->vcpu[vcpu_id]` (`:3441`) with no `array_index_nospec()`. The dependent load of `v->dirty_cpu` follows. Xen's own helper `domain_vcpu()` (`xen/include/xen/sched.h:1091-1097`) applies the barrier.
- Reach: any PV domain through `MMUEXT_TLB_FLUSH_MULTI`/`MMUEXT_INVLPG_MULTI` (`mm.c:3770-3780`), so a default stub domain (one vCPU, out-of-range index up to 63 in the first word).
- Effect: architecturally correct. Under bounds-check bypass the CPU can load a pointer from up to 504 bytes past the one-entry array and dereference it. That is a hardening gap of the kind Xen fixes by converting the site to `domain_vcpu()`. I did not plan a lab test, because showing the leak would mean building a cache side-channel demonstration.
- Newer code and other tree: identical in dev-qubes. r43 has the same check with `ffsl()`.
- Same pattern: `hvm/dm.c:307` (V-012-11, already V-003-05) and `cpu/vpmu.c:572,620` (V-012-12).

## X44-0113-04 | xen/arch/x86/mm.c:4236 | `MMU_MACHPHYS_UPDATE` with `foreigndom = DOMID_IO` writes M2P entries without any privilege check

VERDICT X44-0113-04: needs-lab

- Defect: `get_pg_owner(DOMID_IO)` returns `dom_io` to any caller (`common/page_alloc.c:2916-2944`). The dummy `xsm_mmu_update()` skips the check on the page owner when it is `dom_io`, and for `MMU_MACHPHYS_UPDATE` no page-table owner is passed (`dummy.h:646-657`, called at `mm.c:4236`). That exemption is meant for `MMU_NORMAL_PT_UPDATE`, where `get_page_from_l1e()` checks I/O permissions later (`mm.c:880-909`). The M2P path has no later check. `get_page_from_mfn(mfn, dom_io)` succeeds for every frame `arch_init_memory()` gave to `dom_io` (low 1 MiB and the non-RAM holes below `max_page`, `mm.c:265-275,295,330`). Then `set_gpfn_from_mfn()` stores the caller's 64-bit value in the global `machine_to_phys_mapping[]` (`x86_64/mm.c:1344-1364`, `mm.c:4251`).
- Reach: any PV domain, so every default stub domain, with no I/O permission needed.
- Effect: an unprivileged domain changes a host-global table that every PV domain maps read-only. I found no Xen consumer that trusts M2P entries of `dom_io` frames (log-dirty is off for `dom_io`; the P2M paths skip frames not owned by the domain). Linux PV kernels cross-check `mfn_to_pfn()` against their own P2M and fall back to identity for I/O frames. What the code shows is therefore (a) an integrity break of Xen's M2P for I/O frames and (b) a data path between PV domains that no grant or event channel controls. Whether some reader goes wrong needs a test.
- What a test should observe: from an unprivileged PV test domain without I/O permissions, one `mmu_update` with `foreigndom = DOMID_IO` and one `MMU_MACHPHYS_UPDATE` request for a `dom_io` frame (for example MFN 0x10) with a marker value. Expected correct result: an error. Defect: the call returns 0 and a second PV domain (and dom0) reads the marker at that M2P slot. Also record what dom0's kernel does when that frame is mapped in dom0 (expected: Linux's cross-check ignores the entry).
- Newer code and other tree: identical in dev-qubes (only the `cf_check` attribute differs) and r43. `do_mmuext_op()` and `update_va_mapping_otherdomain` refuse `dom_io` through their XSM hooks, so this is the only path.
- Earlier reports: none. `docs/audits/dom0-core-and-xen-notes-2026-12-13.md:83` assumed this case was refused. EXP-U26 tested `MMU_MACHPHYS_UPDATE` only with a regular foreign domain.

## X44-0114-01 | xen/arch/x86/mm.c:4445 | `steal_page()` unlinks from `d->page_list` although `relinquish_memory()` may have moved the page to `d->arch.relmem_list`

VERDICT X44-0114-01: code-note

- Defect: `steal_page()` drops the page's count to 0 before taking `page_alloc_lock` (`mm.c:4408-4439`). In that window, `relinquish_memory()` fails `get_page()` and moves the page to `relmem_list` (`domain.c:2299-2307`). `steal_page()` then calls `page_list_del(page, &d->page_list)` (`:4445`). If the page is the head or tail of `relmem_list`, that writes through the `PAGE_LIST_NULL` link and leaves `relmem_list`'s head stale. `free_domheap_pages()` avoids this with `arch_free_heap_page()` (`asm/mm.h:646`, `page_alloc.c:2755,2782`).
- Reach: `steal_page()` refuses external-paging domains, so `d` must be PV. The race needs `steal_page()` on a dying PV domain. The domain itself is paused before relinquish (`domain_kill()`), stub domains only target HVM domains, and `xsm_memory_exchange(XSM_TARGET)` leaves only dom0 (`memory_exchange()`, `common/memory.c:744-815`). `gnttab_transfer` only steals the caller's own pages.
- Effect: a dom0-only race. Worth an upstream robustness fix.
- Newer code and other tree: identical in dev-qubes and r43.

## X44-0114-02 | xen/arch/x86/mm.c:4724 | `get_mfn_from_pfn()` (Qubes patch 1200) returns without `put_gfn()` or `rcu_unlock_domain()` on error paths

VERDICT X44-0114-02: duplicate tracker C-02 (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:33,172; advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:131)

- I confirmed the code (`mm.c:4702-4755`, identical in r43; not in dev-qubes because it is a qubes-vmm-xen patch): early `-ENOMEM` returns skip `rcu_unlock_domain()`, and the `INVALID_MFN` exit skips `put_gfn()`. The hypercall is gated by `is_hardware_domain(current->domain)`. Tracker item C-02 describes the same defect and reach.
