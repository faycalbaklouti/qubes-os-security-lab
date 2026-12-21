VERDICT X44-0096-01: code-note
VERDICT X44-0096-02: code-note
VERDICT X44-0096-03: duplicate XSA-517 (CVE-2026-79610, fix e0a0823ee0a9)
VERDICT X44-0096-04: duplicate tracker work/H3-xen-boundary/publish/11327-09-gnttab-eperm.md (kit work/XK-e2e2/kits/03-gnttab-eperm)
VERDICT X44-0140-01: duplicate tracker EXP-U19-ver-01 (work/XEN-KITS-PUBLIC/VERDICTS.md, proofs/xenproject__xen__ioreq-alloc-pages-free-gfn)
VERDICT X44-0140-02: duplicate QubesOS/qubes-issues#11325 (same missing s->enabled check; its prepared fix also closes this race)
VERDICT X44-0140-03: duplicate upstream fefe9682f9 (stable-4.22 00e7dfe520; tracker item 11327-07)
VERDICT X44-0140-04: duplicate upstream 383aa8f617
VERDICT X44-0140-05: duplicate tracker audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md UARCH-01

XF44-0085 (chunk X44-0085) raised no leads: its FINDINGS.md has no `## LEAD` line.

# XV-PILOT-C: second review of the leads of XF44-0096, XF44-0140 and XF44-0085

Reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`); the three reviewed lanes ran on Gemini 4 Neon. Source review only, no tests and no test code.

Code read: `/srv/lanes/xenwave/trees/r44` (Xen 4.22.0 with the qubes-vmm-xen `main` queue) and `trees/r43` (Xen 4.19.6, `release4.3` rel 9). Newer code: QubesOS/xen `dev-qubes` `119f9b8f47` (`/srv/qubes-lab/repos/xen`) and upstream `staging` `4d908c5ec8` (18 Dec 2026), `stable-4.22` `59e7e39179` in `XEN-WAVE-SETUP-20261219/work/xen.git`. Line numbers are r44 unless a line says otherwise.

## Qubes defaults that decide reach

- Grant tables are v1 only. Qubes patch 1015 sets `GNTTAB_MAX_VERSION 1` (`xen/common/grant_table.c:185-189`; r43 line 186). `grant_table_init()` refuses a per-domain maximum above `opt_gnttab_max_version` (`grant_table.c:2000-2005`), and `gnttab_set_version()` answers `-ENOSYS` to a request for v2 (`grant_table.c:3237-3239`). v2 needs `gnttab=max-ver:2` on the Xen command line.
- Release build: `# CONFIG_DEBUG is not set` (`xen/.config:140`, same in r43), so `ASSERT_UNREACHABLE()` is `do { } while (0)` (`xen/include/xen/bug.h:146`) and `_PAGE_GNTTAB` is 0 (`xen/arch/x86/include/asm/page.h:336-341`).
- XSM is off (`xen/.config:83`). The dummy policy lets a device model act on its target when `src->target == target` (`xen/include/xsm/dummy.h:93-95`). That covers `dm_op` (`xen/arch/x86/hvm/dm.c:363`) and `XENMEM_acquire_resource` (`xen/common/memory.c:1437`), so the stub domain of an HVM qube reaches every ioreq server operation of its own target.
- Stub domains have no IOMMU context. libxl builds the stub domain's config without PCI devices (`tools/libs/light/libxl_dm.c:2069-2110`), so passthrough is set to disabled (`libxl_create.c:1220-1231`), and the later PCI attach skips `xc_assign_device()` for stub domains (`libxl_pci.c:1439-1455`).
- `gnttab_need_iommu_mapping(d)` is `!paging_mode_translate(d) && need_iommu_pt_sync(d)` (`xen/arch/x86/include/asm/grant_table.h:66-67`). HVM and PVH domains never meet it, so under Qubes defaults only dom0 does.
- r43 and r44 have the same code at every lead location. `xen/common/ioreq.c` is byte-identical in both trees, `map_grant_ref()` and `get_paged_frame()` have identical bodies, and `r43-diff-functions.tsv` lists no function of `grant_table.c` or `common/ioreq.c`.

## X44-0096-01: wrong status entry after a v2 to v1 switch (`grant_table.c:1353-1366`)

`map_grant_ref()` computes `shah = shared_entry_header(rgt, ref)` once under the read lock (1085) and drops the lock at 1142. Under v2, `shah` points at `shared_v2[ref].hdr`. On an error after that point, `undo_out` takes the lock again (1349). If the granting domain switched from v2 to v1 in the meantime, the check at 1353 sees a v1 table and a status pointer that isn't `&shah->flags`. For `ref < GNTTAB_NR_RESERVED_ENTRIES` it then sets `status = &shah->flags` (1362-1364). A version change is allowed while entries below 8 are pinned (`grant_table.c:3253-3264`), so only those refs get here.

That pointer still has the v2 layout. A v2 entry is 16 bytes and a v1 entry is 8 bytes, and both versions share the same frames through the union at `grant_table.c:87-91`. So `&shah->flags` is byte `16 * ref` of frame 0, which is `shared_v1[2 * ref].flags`. `reduce_status_for_pin()` (934-948) then clears `GTF_reading` and `GTF_writing` on entry `2 * ref` instead of entry `ref`, for ref 1 to 7 (ref 0 maps to itself). The right value is `&shared_entry_v1(rgt, ref).flags`, which is what `unmap_common_complete()` and `release_grant_for_copy()` use since XSA-501 (`96dfeb41774a`).

- Reach: none under Qubes defaults, because the granting domain can't reach v2 (see above). With `gnttab=max-ver:2`, the window opens only when the granting domain switches versions while another domain's map of a reserved ref fails after it took the pin.
- Effect: wrong `GTF_reading`/`GTF_writing` bits in the granting domain's own shared grant table, which is memory that domain writes itself. Xen's own tracking (`act->pin`) is not affected.
- Newer code: still present. Upstream `staging` `4d908c5ec8` and `dev-qubes` `119f9b8f47` keep `? &shah->flags` in the recalculation. XSA-517 (`e0a0823ee0a9`) and XSA-540 (`d2cb35d1b1cc`) changed only the condition and the comments. r43 is the same.
- Earlier reports: none for this pointer. EXP-U24-ver and EXP-U60-ver treat the v2-only XSAs as not applicable for the same reason (patch 1015).
- Why code-note: a real defect whose effect stays in the granting domain's own table and needs that domain's own version change; not reachable under Qubes defaults.

## X44-0096-02: the undo path ignores a failed host-mapping removal (`grant_table.c:1338-1348`)

`undo_out` calls `replace_grant_host_mapping(op->host_addr, mfn, 0, op->flags)` and ignores its result (1341), then drops the `typecnt` type references and the `refcnt` general references (1345-1348). If the removal failed, one of two things is true:

- The PTE that `create_grant_pv_mapping()` wrote still exists. This happens when another vCPU of the mapping domain re-pointed an upper-level entry so that the linear address now resolves to a different L1, and the lookup or the frame check in `replace_grant_pv_mapping()` fails (`xen/arch/x86/pv/grant_table.c:257-288`).
- The PTE was already removed implicitly. In a release build `_PAGE_GNTTAB` is 0, so `put_page_from_l1e()` drops the same references as for any other PTE (`xen/arch/x86/mm.c:1220-1239`).

Either way the page's references end up lower than its mappings. `unmap_common()` handles the same failure by keeping the references (`grant_table.c:1526-1529`, `goto act_release_out`).

- Reach: `host_map_created` is true at `undo_out` only when the IOMMU block fails (1248-1336). That block runs only for `ld != rd && gnttab_need_iommu_mapping(ld)`. Under Qubes defaults, dom0 is the only domain that meets this (see above), and even then the block must fail: `radix_tree_insert()` out of memory or a failing `iommu_legacy_map()`, because the 31-bit counters can't overflow within the maptrack limits. On top of that, dom0's own page tables must change at the same moment. HVM and PVH domains never reach it.
- Effect if reached: the page reference count goes below what is mapped, so the page can be freed while a PTE still maps it.
- Newer code: unchanged in `dev-qubes` and `staging`. r43 is the same.
- Earlier reports: none found. EXP-U67 lists `map_grant_ref()` as clean.
- Why code-note: a real defect that only dom0 reaches under Qubes defaults.

## X44-0096-03: v2 to v1 to v2 status-frame reuse (`grant_table.c:1353`)

Before XSA-517, the check `(gt_version == 1) != (status == &shah->flags)` misses a v2 to v1 to v2 change. After such a change, `status` still points into a status frame that `gnttab_unpopulate_status_frames()` freed. This is XSA-517 (CVE-2026-79610), fixed by `e0a0823ee0a9` (29 Sep 2026). Both trees lack the fix: the old check is at r44 1353 and r43 1351.

- Reach: v2 only, so not reachable under Qubes defaults (patch 1015). The tracker already records that Qubes OS lists XSA-517 as not affecting it (`proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md:59`), and so do `work/EXP-U24-ver/SUMMARY.md:19`, `work/EXP-U60-ver/SUMMARY.md:33` and `ops/memory/notes/facts/2026-12.md:270`.
- Newer code: fixed in `staging` and `dev-qubes` (`e0a0823ee0a9` is an ancestor of `dev-qubes`). XSA-540 also stops freeing status frames for the lifetime of the domain.

## X44-0096-04: `get_paged_frame()` and `-EPERM` (`grant_table.c:505-519`)

`check_get_page_from_gfn()` returns `-EPERM` for a `p2m_mmio_direct` frame (`memory.c:2106-2114`). The switch in `get_paged_frame()` has no case for it, so it reaches `ASSERT_UNREACHABLE()` (515) and falls through to `GNTST_bad_page`. The frame number comes from the granting domain's grant entry (1116-1121) or from a guest's own `GNTTABOP_copy`. An HVM or PVH guest on VMX has such a frame at gfn 0xfee00 (the APIC access page: `xen/arch/x86/hvm/vmx/vmx.c:607-618` and `set_mmio_p2m_entry()`, `xen/arch/x86/mm/p2m.c:1184-1194`).

- Effect: an assertion failure in a debug build. The Qubes release build returns the correct `GNTST_bad_page` and nothing else happens.
- The `p2m_ram_ro`/`p2m_ioreq_server` part of the lead is not a defect beyond the granting domain. Only the device model sets `p2m_ram_ro`, through `HVMMEM_ram_ro` (`dm.c:229`), and a writable grant of such a page touches only the granting domain's own memory, with its consent.
- Duplicate: `work/H3-xen-boundary/publish/11327-09-gnttab-eperm.md` (debug build only, release not affected), the held kit `work/XK-e2e2/kits/03-gnttab-eperm`, row XKe2e2-xen-03 of `work/XEN-KITS-PUBLIC/VERDICTS.md`, and Bug 9 of `advisories/02-outside-threat-model-worth-fixing/31-...` (the advisory the reviewer cites).
- Newer code: the code is the same in `dev-qubes` and `staging`, and in r43.

## X44-0140-01: `ioreq_server_alloc_pages()` frees a page mapped from a guest frame (`ioreq.c:467-480`)

When the legacy path has already mapped the ioreq page from a guest frame, `ioreq_server_alloc_mfn()` returns `-EPERM` (274). That mapping comes from `hvm_map_ioreq_gfn()`, which sets `iorp->page` and `iorp->gfn` (`xen/arch/x86/hvm/ioreq.c:138-172`). `ioreq_server_alloc_pages()` still calls `ioreq_server_free_mfn(s, false)` (477). That function drops the page's allocation reference and the ring reference (`put_page_alloc_ref()` and `put_page_and_type()`, 321-323), clears `page` and `va`, and leaves `iorp->gfn` set.

- Reach: the stub domain (the device model), with `XEN_DMOP_get_ioreq_server_info` followed by `XENMEM_acquire_resource` (`ioreq_server_get_frame()`, 791-840).
- Effect: the target's page goes back to the heap while the target's p2m still maps it, as recorded in the earlier item.
- Further effects of the same root cause (from the code, for the item's owner). If the server was enabled before the acquire call, the page is already out of the p2m, but a later disable, destroy or domain teardown runs `hvm_add_ioreq_gfn()`, whose `clear_page(iorp->va)` (`hvm/ioreq.c:196`) then writes through a NULL pointer. Also, a vCPU with a request pending resumes through `vcpu_ioreq_handle_completion()`, `get_ioreq()` and `wait_for_io()` (`ioreq.c:220`, `96-104`, `154-158`) with `s->ioreq.va` NULL. The earlier evidence note already names the NULL-pointer use for the enable-after-free order (`work/XEN-KITS-PUBLIC/council/evidence-ioreq.md:47-53`).
- Duplicate: EXP-U19-ver-01 (`work/XEN-KITS-PUBLIC/VERDICTS.md` section "EXP-U19-ver-01-ioreq-alloc-pages-rfc", proof `proofs/xenproject__xen__ioreq-alloc-pages-free-gfn/`). The reviewer found the same record.
- Newer code: unchanged in `dev-qubes` and `staging` (read directly). r43 is the same.

## X44-0140-02: `ioreq_server_get_info()` maps legacy pages on an enabled, running server (`ioreq.c:744-789`, `hvm/ioreq.c:205-218`)

`ioreq_server_get_info()` calls `arch_ioreq_server_map_pages()` (766) without checking `s->enabled` and without pausing the target. Suppose the ioreq page maps and the buffered page then fails: the gfn pool is empty (`hvm_alloc_ioreq_gfn()`, `hvm/ioreq.c:160`) or `prepare_ring_for_helper()` fails (165). The rollback `hvm_unmap_ioreq_gfn(s, false)` (215) then sets `s->ioreq.va` back to NULL. Between the two steps, a target vCPU can pick the enabled server and fill the page, because `ioreq_server_select()` and `ioreq_send()` take neither `d->ioreq_server.lock` nor `s->lock` (1100-1154, 1249-1311). It then sets `sv->pending`, and on resume it reads `s->ioreq.va` again (220).

Upstream `fefe9682f9` adds one `if ( !s->ioreq.va )` check at the start of `ioreq_send()`. `get_ioreq()` reads the pointer again after that check, and the resume path has no check at all. So even with that fix, a device model that wins the race, with its target cooperating, makes Xen dereference a NULL pointer.

- Duplicate: QubesOS/qubes-issues#11325 (tracker advisory `advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md`) has the same root cause. `work/XEN-11325-RECHECK/ANSWER.md:85` and `work/XEN-11325-RFC/NOTES.md:23` record that `ioreq_server_get_info()` maps without checking `s->enabled`. The fix prepared for it (patch 0520, `work/XEN-11325-CHECK/ANSWER.md:18`) refuses that mapping on an enabled server, which also closes this race. Together with `fefe9682f9`, which makes the p2m_ioreq_server path require an enabled server, no window is left.
- New information for the owner of #11325: the rollback NULL dereference is not in those records. If it should be shown, a test with `fefe9682f9` applied would look for a "FATAL PAGE FAULT" in `get_ioreq()` or `wait_for_io()` after the rollback.
- Newer code: unchanged in `dev-qubes` and `staging`. r43 is the same.

## X44-0140-03: `ioreq_send()` uses a server that has no page (`ioreq.c:1275`, `96-104`)

`ioreq_server_enable()` (539-559) does not require pages, and `ioreq_server_select()` checks only `s->enabled` (1115). `ioreq_send()` then calls `get_ioreq()`, whose only guard is `ASSERT(p != NULL)` (101), which a release build compiles out, so Xen dereferences NULL plus an offset. The p2m_ioreq_server path (`xen/arch/x86/hvm/emulate.c:359-361`) doesn't check `s->enabled` either.

- Reach: the device model (stub domain).
- Effect: a page fault in the hypervisor, which crashes the host.
- Duplicate: upstream `fefe9682f9` "ioreq: avoid insufficiently set up servers" (10 Dec 2026), backported to `stable-4.22` as `00e7dfe520`. Neither commit is in r43, r44 or `dev-qubes` `119f9b8f47`. The tracker has it as item 11327-07 (`work/EXP-U56-ver/SUMMARY.md:19`, which cites `verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md:29`). The reviewer found the same records.

## X44-0140-04: `ioreq_server_init()` keeps the emulator reference on one error path (`ioreq.c:586-598`)

`get_knownalive_domain(currd)` at 586 takes a reference. If `ioreq_server_alloc_rangesets()` fails, the `return rc` after it (596-598) skips `put_domain(s->emulator)` (617).

- Reach: the device model, and only on an allocation failure in `xasprintf()` or `rangeset_new()`.
- Effect: the emulator domain can never be fully freed.
- Duplicate: upstream `383aa8f617` (1 Oct 2026), which is in `dev-qubes` and not in r43 or r44.

## X44-0140-05: no `array_index_nospec()` for the server id and the range type (`ioreq.c:73-80`, `870`, `922`)

`get_ioreq_server()` checks `id` against `MAX_NR_IOREQ_SERVERS` and then indexes the array without `array_index_nospec()`. `ioreq_server_map_io_range()` and `ioreq_server_unmap_io_range()` index `s->range[type]` after a switch. Both bounds checks are correct, so the gap is speculative hardening only, reachable by the device model. DMOP dispatch itself masks `op.op` (`dm.c:382`).

- Duplicate: tracker `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md` UARCH-01 (line 26, section at line 68). The reviewer found the same record.
- Newer code: unchanged in `staging`, which has no `array_index_nospec()` in `ioreq.c`. r43 is the same.
