VERDICT X44-0094-01: duplicate X44-0112-04
VERDICT X44-0094-02: duplicate X44-0112-04
VERDICT X44-0094-03: code-note
VERDICT X44-0095-01: code-note
VERDICT X44-0095-02: duplicate X44-0020-01
VERDICT X44-0097-01: code-note
VERDICT X44-0097-02: refuted
VERDICT X44-0097-03: needs-lab
VERDICT X44-0098-01: duplicate EXP-U67-02
VERDICT X44-0099-01: needs-lab
VERDICT X44-0099-02: duplicate XSA-540
VERDICT X44-0101-01: duplicate X44-0004-01
VERDICT X44-0101-02: duplicate X44-0037-03
VERDICT X44-0101-03: refuted
VERDICT X44-0102-01: code-note
VERDICT X44-0102-02: code-note
VERDICT X44-0102-03: code-note
VERDICT X44-0103-01: needs-lab
VERDICT X44-0104-01: duplicate upstream 3a6cb6aae4
VERDICT X44-0104-02: code-note

# XV-011B: second-family verification of XF44-0094, -0095 and -0097 to -0104

The reviewer lanes ran on Gemini 4 Neon; this review ran on Claude Opus 5.5. For each `## LEAD` header I read the code in r44 (the Qubes 4.3 Xen source with the Qubes patches applied, `/srv/lanes/xenwave/trees/r44`), its callers and the checks before it, the same code in r43, in dev-qubes (119f9b8f47) and in upstream staging (4d908c5ec8), and, where a compiler question decided the verdict, the shipped r44 and r43 `xen-syms`. Line numbers are r44 unless marked. XF44-0100 noted no leads. No test was run.

Facts used for reach throughout, each checked in the r44 tree or build:
- The shipped build has CONFIG_DEBUG off, so ASSERTs are compiled out and `_PAGE_GNTTAB` is 0 (asm/page.h:336-340). It also has CONFIG_PV32 off, CONFIG_XSM off (the dummy policy applies) and CONFIG_PDX_OFFSET_COMPRESSION on (build-r44/xen/.config:75).
- Device-model stub domains are PV domains with one vCPU (tools/libs/light/libxl_dm.c:2070, 2082, 2085), so PV-only paths are reachable from a compromised stub domain, not only from dom0.
- Qubes patch 1015 sets `GNTTAB_MAX_VERSION` to 1 (common/grant_table.c:185-189), so no domain uses grant v2 or has status frames.

# XF44-0094 (chunk X44-0094)

Reach for all three: `create_grant_host_mapping()` and `replace_grant_host_mapping()` send every `paging_mode_external()` caller to the p2m functions (asm/grant_table.h:17-33), so only PV domains reach `pv/grant_table.c`. Under Qubes defaults those are dom0 and the device-model stub domains: libxl creates every stub domain as PV (tools/libs/light/libxl_dm.c:2070), and a stub domain counts as guest-controlled once its device model is compromised.

## X44-0094-01 | xen/arch/x86/pv/grant_table.c:122
- Code: `create_grant_pv_mapping()` writes the new grant PTE over the L1 entry the caller names (100-101) and then drops the old entry's references with `put_page_from_l1e(ol1e)` (121-122). Nothing flushes the caller's TLB, and the caller can keep using its cached translation of the old entry.
- Defect: real when the old entry was a writable mapping of a page owned by another PV domain. `put_page_from_l1e()` then drops that page's writable type reference (mm.c:1235-1237; `gnttab_host_mapping_get_page_type()` took one for a writable PV-to-PV grant mapping, asm/grant_table.h:60-61). Release builds don't mark grant PTEs (`_PAGE_GNTTAB` is 0 under NDEBUG, page.h:336-340), so an old grant mapping is dropped silently, with no #GP. When the owner then gives the page a new type, `_get_page_type()` flushes only the owner's dirty CPUs (mm.c:3043-3053), not the CPUs where the caller still holds the writable translation.
- Reach: two PV domains under the attacker's control, one granting a page writable to the other. Under Qubes defaults that means two compromised stub domains. Pages of HVM and PVH guests are not affected: a foreign writable mapping of them holds no type reference (mm.c:1231-1239), and freed pages are flushed from every CPU before reuse (page_alloc.c:1526-1528, 1146-1147).
- Effect: if the stale translation survives until the owner pins the page as a page table, the mapping domain can write a validated page table, which defeats PV page-table checking. Whether it survives depends on PCID and XPTI behaviour and other flushes; only a test can show it.
- Same root cause as X44-0112-04 (R/XV-012/VERIFY.md:121-130, needs-lab): the missing flush is in the shared drop path (`put_page_from_l1e()` with `_get_page_type()`), and this is one more caller of it, beside `mod_l1_entry()`, `demote_l1_table()` and `ptwr_emulated_update()` (V-012-10). A lab test for X44-0112-04 covers this site if it also replaces the old entry with GNTTABOP_map_grant_ref instead of `update_va_mapping`.
- Newer code: dev-qubes and staging only drop UPDATE_ENTRY's return value (5ec86c22b4). XSA-402 (c1c9cae3a9) is the only XSA on this file, and r44 has it. r43 has the same code.

## X44-0094-02 | xen/arch/x86/pv/grant_table.c:320
- Code: with `new_addr != 0`, `replace_grant_pv_mapping()` first clears the PTE at `new_addr` (`steal_linear_address()`, 138-182, called at 254) and keeps its old value in `nl1e`. If a later check fails, for example because the PTE at `addr` doesn't match the grant (279-288), the exit path drops the stolen entry's references (318-320) while the caller's TLB still holds the translation for `new_addr`.
- Reach: a non-zero `new_addr` comes only from GNTTABOP_unmap_and_replace. HVM and PVH callers can't use it (`hvm_grant_table_op()` returns -ENOSYS, hvm/hypercall.c:41-58; `replace_grant_p2m_mapping()` rejects it, hvm/grant_table.c:45-46). A PV stub domain can, and it can make the later check fail on purpose.
- Defect and effect: the same drop of a foreign writable type reference without a flush as in X44-0094-01, when the stolen entry mapped another PV domain's page writable. Same root cause and same test as X44-0112-04.
- Newer code: unchanged apart from 5ec86c22b4; r43 is the same.

## X44-0094-03 | xen/arch/x86/pv/grant_table.c:227
- Code: when the maptrack flags hold GNTMAP_contains_pte, `replace_grant_pv_mapping()` treats `addr` as the machine address of a PTE and reaches `ASSERT_UNREACHABLE()` if it isn't 8-byte aligned (224-229). The comment at 210-212 says `addr` comes from Xen's tracking, but on GNTTABOP_unmap_grant_ref it is the caller's `op->host_addr` (grant_table.c:1684, passed at 1524-1527). Only the flags come from the maptrack entry (1502).
- Reach: any PV caller with a GNTMAP_contains_pte mapping, under Qubes defaults a stub domain or dom0. `replace_grant_p2m_mapping()` rejects GNTMAP_contains_pte (hvm/grant_table.c:45). The 32-bit check at 243-247 is dead code with CONFIG_PV32 off.
- Defect: small. The assertion guards a value the caller chooses, and the comment is wrong.
- Effect: in the shipped release build (CONFIG_DEBUG off) the assertion compiles to nothing. The function returns GNTST_general_error and `unmap_common()` leaves the mapping in place (1526-1529), so the only effect is a failed unmap for the caller. In a debug build the same call would stop the host.
- Newer code: unchanged in dev-qubes and staging (staging pv/grant_table.c:224 and 242).
- Earlier reports for this file: no other LEAD in R or the tracker. XV-012 links X44-0094-01 to X44-0112-04.

# XF44-0095 (chunk X44-0095)

## X44-0095-01 | xen/common/compat/grant_table.c:198
- Code: for a compat GNTTABOP_setup_table, `gnttab_setup_table()` fills the native struct in the XLAT area, then `XLAT_gnttab_setup_table(&cmp.setup, nat.setup)` (210) copies it back. The generated macro copies `status` before it runs the frame_list hook (build-r44 include/compat/xlat.h:490-495). The hook (188-209) narrows each frame number to 32 bits and writes it to the guest. On a frame number that doesn't fit (198) or a failed write (204) it sets `(_s_)->status`, the native copy, which was already copied. `cmp.setup.status`, which goes to the guest at 212, keeps GNTST_okay.
- Reach: any 32-bit HVM or PVH caller: `hvm_grant_table_op()` allows GNTTABOP_setup_table and sends `hcall_compat` calls to `compat_grant_table_op()` (hvm/hypercall.c:41-62).
- Defect: real. The error status is lost, so the caller sees GNTST_okay with a frame list that stops at the first bad entry (the loop breaks there).
- Effect: stays in the calling domain: a wrong status and a partly written frame list in its own memory. No Xen state changes.
- Newer code: unchanged in staging (compat/grant_table.c:198 and 204). XSA-24 and XSA-226 touched this file but not this hook.
- Earlier reports: no other LEAD on this file in R or the tracker.

## X44-0095-02 | xen/common/compat/grant_table.c:87
- Code: `compat_grant_table_op()` steps through the guest's op array with `__copy_from_guest_offset(..., uop, i, 1)` (222, 256) and writes frame numbers with `__copy_to_compat_offset(..., i, ...)` (201). Both add the offset to the zero-extended 32-bit pointer in 64-bit arithmetic. `guest_handle_okay()` at 87 is always true for HVM and PVH callers (asm/guest_access.h:41-43), and `copy_from_user_hvm()` passes the address on unchanged (hvm.c:3482-3494). An array that ends near 4 GiB therefore makes Xen walk linear addresses above 4 GiB. For a vCPU in PAE mode the walk indexes the 4-entry PDPT with `guest_l3_table_offset(va)`, which is `l3_table_offset()` masked with 511 instead of 3 (guest_pt.h:86-90 against 174; guest_walk.c:220-225; `top_map` points at `cr3 & 0xfe0` inside the page, hap/guest_walk.c:78). Index 4 or more reads past the PDPT, and past the page when the PDPT sits at its end.
- Reach: any HVM or PVH guest kernel that runs a vCPU in 32-bit PAE mode; GNTTABOP_copy and GNTTABOP_setup_table are allowed for HVM (hvm/hypercall.c:41-62).
- Defect and effect: real, and it is one more entry into the root cause recorded as X44-0020-01 (the over-wide PAE L3 mask plus no 32-bit wrap of compat linear addresses). XL-003 showed that root cause live on the shipped release build through SCHEDOP_poll and compat memory_op, and the triage lists `compat_grant_table_op` among its source-checked sibling triggers (R/XEN-WAVE-TRIAGE-B2-20261221/FACTS-X44-0020-01.md and TRIAGE.md:72). The continuation part of the lead (the handle is restarted from a 32-bit register, 343-344) wraps the pointer the way the guest's own CPU would and stays inside the caller.
- Newer code: staging still aliases `guest_l3_table_offset()` to `l3_table_offset()` (guest_pt.h:174, guest_walk.c:229). No XSA (XSA-173 and XSA-176 touched the walker, not this mask).
- Earlier reports: X44-0020-01 (fix belongs there, in guest_pt.h and the 32-bit address handling, not in this file).

# XF44-0097 (chunk X44-0097)

## X44-0097-01 | xen/common/grant_table.c:1469
- Code: `unmap_common()` reads the maptrack field `map->ref` twice with plain loads: once into `op->ref` (1469) and once into the local `ref` (1470). Only `ref` is bounds-checked (1480) and compared with `map->ref` under the active-entry lock (1502-1505). `unmap_common_complete()` later indexes the active and shared entries with `op->ref` (1628, 1631-1633).
- Reach: the maptrack entry belongs to the caller. Another vCPU of the same domain can rewrite `map->ref` by unmapping the handle and mapping a new grant into the freed slot, so any domain that maps grants controls the race (under Qubes defaults, backend qubes such as sys-net and sys-firewall, stub domains, and any guest that maps grants from a cooperating domain).
- Defect: in the source, yes: a double read of shared data, where only the second value is checked. In the shipped binaries, no: GCC merged the two reads into one load and stores that register to `op->ref` (r44 xen-syms: one `mov (%rbx),%edx` at grant_table.c:1469, then `mov %edx,0x30(%rbp)`, with no load for 1470; r43: one load at its line 1467). So `op->ref` always equals the checked `ref`.
- Effect: none in the shipped builds. A build that emitted two loads would let a racing vCPU pass an unchecked index to `unmap_common_complete()`. Setting `op->ref = ref` after the read removes the dependence on the compiler.
- Newer code: the same double read is in dev-qubes and staging (staging grant_table.c:1481-1482) and in r43 (1467-1468).
- Earlier reports: XF43-0034 noted the r43 copy as X43-0034-01, and XV-030 judged it code-note (R/XV-030/VERIFY.md:16).

## X44-0097-02 | xen/common/grant_table.c:1880
- Code: `gnttab_unpopulate_status_frames()` (1846-1914), called when a domain switches from grant v2 back to v1, clears each status frame's owner (1903) as it goes. If a later frame still has an extra reference, a translated domain is crashed and the function returns -EBUSY (1883-1900) with `nr_status_frames` unchanged, so frames already done have no owner. A second call, for example from another vCPU that was waiting on the grant write lock, would reach `BUG_ON(page_get_owner(pg) != d)` (1880) on the first frame.
- Reach: none under Qubes defaults. Qubes patch 1015 sets `GNTTAB_MAX_VERSION` to 1 (grant_table.c:185-189). `grant_table_init()` refuses a higher version (2000-2004), and `gnttab_set_version(2)` returns -ENOSYS when the domain's maximum is 1 (3237-3239). So no domain ever has status frames, and the loop at 1853 runs zero times. Only a non-default `gnttab=max-ver:2` on the Xen command line (parse at 207-213) would open the path.
- Defect: on an upstream build with v2 enabled the sequence looks real. XSA-540 (d2cb35d1b1, 2 Dec 2026, "do not free v2 status frames for the lifetime of the domain") removed it: staging's function no longer changes the owner or frees frames (staging grant_table.c:1858-1896). r44 and r43 lack XSA-540.
- Effect for Qubes: none. If an administrator enabled v2, the XSA-540 backport would matter.
- Earlier reports: XSA-540 upstream. XV-030 marked the r43 twin of the v2 status-frame resource lead a duplicate of XSA-540 as well (X43-0036-01).

## X44-0097-03 | xen/common/grant_table.c:1450
- Code: when `rcu_lock_domain_by_id(map->domid)` fails, `unmap_common()` crashes the calling domain and returns without setting `op->status` (1445-1452). `unmap_grant_ref()` sets several fields of the per-batch `common[]` entry but not `status` (1684-1692), copies `common->status` into the guest's op (1695), and `gnttab_unmap_grant_ref()` writes it to guest memory (1718). `common[]` is an uninitialised stack array (1705), and Xen is not built with automatic variable initialisation, so the two bytes are left over from earlier use of that stack.
- Reach: the lookup fails only when the maptrack entry names a domain that no longer exists. While a grant mapping holds a page reference, the granting domain stays in the domain hash: its first assigned page took a domain reference (page_alloc.c:2649) that only the last freed page drops (2790-2822). An HVM or PVH mapper can't drop the mapping behind the grant code's back: the p2m code refuses to replace a grant entry and crashes the domain that tries (p2m.c:687-699), and `guest_remove_page()` fails on a page another domain owns (memory.c:513-522). A PV mapper can: overwriting its grant PTE drops the reference, because release builds don't mark grant PTEs (`_PAGE_GNTTAB` is 0 under NDEBUG, page.h:336-340). Under Qubes defaults a PV mapper other than dom0 is a stub domain (libxl_dm.c:2070). So: a compromised stub domain maps a grant from a second attacker domain, overwrites that PTE, waits until the granting domain has shut down and been destroyed, and then unmaps the handle.
- Defect: real: an uninitialised 16-bit field copied to guest memory.
- Effect: two bytes of old hypervisor stack go into the op buffer of the stub domain that this call crashes. A third domain that already maps that buffer page can read them. The leak is small, costs one crashed stub domain per two bytes and needs three cooperating domains, so its priority is low; but the data comes from Xen, so it is not contained in the calling domain.
- What a test should observe: preset the status field of the unmap op to a sentinel such as 0x7fff, unmap a handle whose granting domain is already destroyed, and read the field from the third domain. Xen logs "Could not find domain", the stub domain is crashed, and the field holds a value that is neither the sentinel nor a GNTST_* code.
- Newer code: unchanged in staging (domain_crash at 1462 with no status set) and in r43.
- Earlier reports: XV-030 judged the r43 copy X43-0034-02 needs-lab with the same three-domain chain (R/XV-030/VERIFY.md:170-180); one test on either tree covers both. XF43-0034 noted X43-0034-01 and -02 for r43.

# XF44-0098 (chunk X44-0098)

## X44-0098-01 | xen/common/grant_table.c:3887
- Code: `domain_kill()` runs `domain_teardown()` first (common/domain.c:1327), and its gnttab_mappings step calls `gnttab_release_mappings()` (711-712). That drops the dying domain's references to frames it mapped from other domains: device mappings, and host mappings of HVM and PVH mappers (grant_table.c:3958-3995, `gnttab_release_host_mappings()` at asm/grant_table.h:64). `pci_release_devices()` and `iommu_free_pgtables()` run later, in `domain_relinquish_resources()` (common/domain.c:1333; x86 domain.c:2483-2489). So Xen itself does not stop a device that is still assigned to the dying domain from reaching a granted frame through that domain's IOMMU tables after the reference that kept the frame allocated is gone.
- Reach: needs a dying domain that still has a passthrough device and grant-mapped frames in its IOMMU tables, which describes driver domains such as sys-net and sys-usb. The order is set by the toolstack, and the dying domain can't change it: libxl removes and deassigns every PCI device (libxl_domain.c:1247), then removes the other devices (1339-1341), and only then calls `xc_domain_destroy()` (1639). Under Qubes defaults no device uses the dying domain's IOMMU tables when the references drop.
- Defect: an ordering weakness inside Xen that depends on the toolstack's order. It is not a defect that a guest-supplied value reaches under Qubes defaults.
- Effect: none with the Qubes toolstack.
- Newer code: same order in staging (common/domain.c:1328, 1331, 1334; x86 domain.c:2538, 2544) and in r43.
- Earlier reports: tracker EXP-U67-02 (work/EXP-U67/finding-02/report.md), downgraded by its verification to a tracker note (work/EXP-U67-ver/tracker-notes/EXP-U67-02-teardown-order.md). XF44-0165 and XF44-0170 cite the same record.

# XF44-0099 (chunk X44-0099)

## X44-0099-01 | xen/common/grant_table.c:4306
- Code: `gnttab_acquire_resource()` checks only the last frame of the request (`gnttab_get_shared_frame_mfn(d, final_frame, ...)`, 4267-4275, which clamps its own read with `array_index_nospec()` at 4226-4227) and then reads `vaddrs[frame + i]` in a loop with no clamp (4305-4306). If the CPU mispredicts the `if ( rc ) goto out` branch (4302), the loop runs speculatively with any `frame` below 2^32 (memory.c:1429-1431 only keeps `frame + nr_frames` within 32 bits), so it can load an 8-byte value from up to 32 GiB past `gt->shared_raw`.
- Reach: XENMEM_acquire_resource needs XSM_DM_PRIV over the target (memory.c:1437): dom0 or the target's device-model stub domain. Under Qubes defaults that is a stub domain whose device model is compromised.
- Defect: a missing speculation clamp on an index the caller chooses. In r44 it is followed by a dependent load: the shipped build uses CONFIG_PDX_OFFSET_COMPRESSION (build-r44/xen/.config:75, the x86 Kconfig default), so `virt_to_mfn()` of the loaded value (page.h:240, x86_64/page.h:41) reads `pdx_pfn_lookup[]` at an index taken from that value (pdx.h:239-243; the table is in the binary at `pdx_pfn_lookup`). That is the load-then-dependent-load shape of a speculative read gadget.
- Effect: possibly a small speculative leak of bits of Xen memory to the stub domain, through which lookup-table line gets cached. Only a test can show whether it is measurable.
- What a test should observe: from a stub domain, train the error check with valid frames, then make calls with an out-of-range `frame`, and measure whether the cache state of `pdx_pfn_lookup` afterwards depends on the 8 bytes at the out-of-range slot. No dependence means hardening only.
- Other tree and newer code: r43 (4.19) has no PDX offset compression, so `virt_to_mfn()` is plain arithmetic there and nothing loads from the value; XV-030 judged that copy (X43-0036-02) code-note for that reason (R/XV-030/VERIFY.md:208-216). dev-qubes and staging still have the unclamped loop (staging 4318-4319). Adding `array_index_nospec()` on `frame + i` in the loop is the obvious fix.
- Earlier reports: XF43-0036 noted the r43 copy. The same class (an unclamped index chosen by a stub domain, then a dependent load) is tracker UARCH-01 for `get_ioreq_server()` (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:26, 67; lead X44-0140-05), which does not cover this site.

## X44-0099-02 | xen/common/grant_table.c:4312
- Code: for the status-frame resource, `gnttab_acquire_resource()` collects frame numbers from `gt->status` and drops the grant lock (4278-4312) without taking page references. The caller maps them afterwards, so a concurrent switch from grant v2 to v1 could free the frames first.
- Reach: none under Qubes defaults. With patch 1015 `GNTTAB_MAX_VERSION` is 1, so `gnttab_resource_max_frames()` returns 0 for the status resource at compile time (4243-4245), and `acquire_resource()` rejects the request before it gets here (memory.c:1441-1445), even with `gnttab=max-ver:2`. `gt_version` can't become 2 either (3237-3239).
- Defect upstream: the race is the one XSA-540 fixed (d2cb35d1b1, 2 Dec 2026, "do not free v2 status frames for the lifetime of the domain"), which r44 and r43 lack. The staging function is unchanged, but the frames it returns are no longer freed.
- Effect for Qubes: none. The XSA-540 backport matters only for a build with v2 enabled.
- Earlier reports: XSA-540. XV-030 marked the r43 copy X43-0036-01 a duplicate of XSA-540 as well (R/XV-030/VERIFY.md:21, 202-206).

# XF44-0101 (chunk X44-0101)

## X44-0101-01 | xen/common/event_2l.c:36
- Code: `evtchn_2l_set_pending()` (35-40) and `evtchn_2l_unmask()` (61-67) set a bit of `evtchn_pending_sel` through `vcpu_info(v, ...)` and then call `vcpu_mark_events_pending()`. For a vCPU with id 32 or more that has not registered a vcpu_info area, `vcpu_info_reset()` points the area at the one global `dummy_vcpu_info` (common/domain.c:137, 314-322), so every such vCPU of every domain shares that word and the upcall flag that `vcpu_mark_events_pending()` sets.
- Reach: any HVM or PVH domain configured with 33 or more vCPUs. It binds a port to vCPU 32 without registering a vcpu_info area there and sends an event to it. Qubes qubes default to 2 vCPUs, so this needs a non-default configuration.
- Defect: real. Xen writes per-vCPU state into memory shared by all domains, and no guest can clear it again, since `dummy_vcpu_info` isn't mapped into any guest.
- Effect: as for X44-0004-01. Once set, every other domain's unregistered vCPU 32 or higher sees a pending upcall: `hvm_vcpu_has_pending_irq()` keeps offering the callback vector (hvm/irq.c:531-533), and `vcpu_mark_events_pending()` can skip the kick for such a vCPU. That is cross-domain interference limited to domains with more than 32 vCPUs.
- Newer code: unchanged in dev-qubes, staging and r43.
- Earlier reports: this exact site is V-001B-04 (R/XV-001B/VARIANTS.md:43-49, needs-lab) and V-001C-01 (R/XV-001C/VARIANTS.md:5-9, code-note). The root cause is X44-0004-01, which XV-001B judged needs-lab (R/XV-001B/VERIFY.md:107-117) and XV-027 agreed with for the r43 copy. I agree with needs-lab for the root cause: the effect lands in another domain and a test with two domains of 33 vCPUs is needed to show it. One fix (no writes through `dummy_vcpu_info`) covers this site too.

## X44-0101-02 | xen/common/event_2l.c:76
- Code: an HVM or PVH guest sets its own shared-info width: `hvm_latch_shinfo_size()` samples the calling vCPU's mode on HVM_PARAM_CALLBACK_IRQ and on hypercall-page setup (hvm/hvm.c:3927-3956, 4226-4228). In 32-bit layout `BITS_PER_EVTCHN_WORD(d)` is 32 (sched.h:66), so the 2-level limit drops from 4096 to 1024 ports, while ports allocated earlier stay. `evtchn_2l_is_pending()` and `evtchn_2l_is_masked()` assert `port < max_ports` (76, 87); `set_pending`, `clear_pending` and `unmask` have no check (32-37, 48, 61-64).
- Reach: any HVM or PVH guest kernel, on its own domain.
- Defect: real. The bit operations for ports from 1024 up run past the compat `evtchn_pending` and `evtchn_mask` arrays (at most 512 bytes past their start), and the selector bit past the 32-bit compat field.
- Effect: stays in the calling domain. The writes land in the guest's own shared_info page (the compat arrays start at byte 2048 of the 4 KiB page, so bit 4095 is at byte 2687 at most) or in its own vcpu_info. The assertions stop the host only in debug builds; the shipped release build skips them and just returns not pending or masked.
- Newer code: unchanged in dev-qubes, staging and r43.
- Earlier reports: X44-0037-03, which XV-004 judged code-note (R/XV-004/VERIFY.md:33; XV-004 SUMMARY.md:28 records "X44-0037-03 matches X44-0101-02"). I agree.

## X44-0101-03 | xen/common/event_2l.c:77
- Code: `evtchn_2l_is_pending()` and `evtchn_2l_is_masked()` test `port < max_ports` without `array_index_nospec()` before `guest_test_bit()` on the shared_info arrays (77-78, 88-89).
- Reach: `port` is not a guest-supplied index here. It is the `port` field of an allocated channel that the caller already looked up with speculation-safe helpers (`group_from_port()` uses `array_access_nospec()`, event.h:116-119), and it is below the 2-level allocation limit of 4096.
- Defect: none that matters. If the CPU runs past the check speculatively, the bit read is still inside the guest's own shared_info page (at most byte 2687, as in X44-0101-02), so it can only touch data the guest can read anyway, and the boolean result feeds no further load.
- Effect: none.
- Newer code: unchanged in dev-qubes, staging and r43.
- Earlier reports: none for the speculation part. The architectural part is X44-0101-02.

# XF44-0102 (chunk X44-0102)

Reach for all three: EVTCHNOP_alloc_unbound, bind_interdomain and status are open to every domain and take any domain ID. Under Qubes defaults XSM is off, so the dummy policy applies: `XSM_TARGET` lets only the domain itself, its device model and the control domain through, and `XSM_HOOK` lets everyone through.

## X44-0102-01 | xen/common/event_channel.c:330
- Code: `evtchn_alloc_unbound()` looks up the named domain (326-328), takes its `event_lock` for writing (330) and allocates a port in it (332, `get_free_port()` 251-269) before `xsm_evtchn_unbound()` (341). On denial, `check_free_port()` takes back the active-channel count (275-280, 357), so the port stays free.
- Defect: real ordering weakness. An unprivileged caller gets Xen to do work in another domain before the permission check.
- Effect: (1) the error code tells the caller whether a domain ID exists (-ESRCH against -EPERM); (2) the caller holds the other domain's event lock for writing during a scan of that domain's ports, which only slows that domain's own channel set-up and teardown; (3) if all of that domain's valid ports are in use, one new bucket is added to it (`evtchn_allocate_port()`, 212-243). The next call finds the free port in that bucket, so there is at most one extra bucket, within the domain's own limit. No channel state changes.
- Newer code: the same order in dev-qubes and staging (staging event_channel.c:378 lock, 389 XSM) and in r43.
- Earlier reports: the pre-permission existence oracle class is code-note (XV-002, X44-0016-01 and -02). The calibration lane XFC-0002 seeded the same code as C-0002-02.

## X44-0102-02 | xen/common/event_channel.c:399
- Code: `evtchn_bind_interdomain()` takes both domains' event locks for writing (399-409) and allocates the caller's local port (411) before it checks that `rport` is an unbound port offered to the caller (422-436). The permission check is `XSM_HOOK` (438).
- Defect: minor. The remote lock has to be held to check the remote port, but the local allocation could come after that check.
- Effect: the caller holds another domain's event lock for writing while it scans its own ports and maybe allocates one bucket for itself. The hold time is bounded by the caller's own port limit, and nothing changes in the remote domain when `rport` is wrong. The only cost to the other domain is brief lock contention on its channel set-up and teardown; event delivery uses the per-channel locks.
- Newer code: same order in staging (459 then 470) and in r43.
- Earlier reports: none for this site.

## X44-0102-03 | xen/common/event_channel.c:1136
- Code: `evtchn_status()` returns -ESRCH for a missing domain (1132-1134) and -EINVAL for a port at or past that domain's `valid_evtchns` (1136-1141), before `xsm_evtchn_status()` (1145). It also takes the domain's event lock for reading first (1143).
- Defect: real ordering weakness, same class as X44-0102-01.
- Effect: an unprivileged caller can tell whether a domain ID exists and roughly how many event channels that domain has allocated (`valid_evtchns` grows a bucket at a time), which gives a coarse view of another qube's device and backend connections. Nothing else leaks: the channel details come only after the check.
- Newer code: same order in staging (1187, 1194, 1196) and in r43.
- Earlier reports: the same oracle class at other sites is code-note (XV-002, X44-0016-01/02; XV-SW01 NOTES.md:232 lists this site with them).

# XF44-0103 (chunk X44-0103)

## X44-0103-01 | xen/common/event_channel.c:1688
- Code: `evtchn_destroy()`, called from `domain_kill()` (common/domain.c:1330), closes every channel and then calls `evtchn_fifo_destroy(d)` without `d->event_lock` (1658-1690). `evtchn_reset()` calls the same function under `write_lock(&d->event_lock)` (1319-1332) once no guest channels remain. `evtchn_fifo_destroy()` runs `cleanup_control_block()` for each vCPU and `cleanup_event_array()` (event_fifo.c:705-712). Each of those checks a pointer, then unmaps the guest page (dropping its page and type reference), frees the structure and clears the pointer (511-519, 533-544), so two callers running at once can both pass the check.
- Reach: EVTCHNOP_reset on another domain needs `XSM_TARGET` (event_channel.c:1466-1472), which the dummy policy grants to the domain's device model, and `evtchn_reset()` accepts a foreign caller only while the toolstack holds the target paused (`controller_pause_count`, 1286-1287), which libxl does during destruction. The target's own vCPUs can't race: `domain_kill()` pauses them first. So the race needs a compromised stub domain whose HVM guest uses the FIFO ABI (Linux does by default) and is being destroyed, and the stub domain must still run when the guest reaches `evtchn_destroy()`. libxl runs the stub domain and guest destroy flows at the same time, and nothing in Xen serialises EVTCHNOP_reset against XEN_DOMCTL_destroydomain (`domain_lock` isn't taken by the reset path).
- Defect: real: the destroy path calls a teardown routine that its other caller runs under the event lock, without that lock, and `evtchn_reset()` doesn't refuse a dying domain.
- Effect: if the two calls overlap, the control-block and event-array pages get their references dropped twice and the FIFO structures are freed twice, which corrupts the Xen heap or a guest page's reference count. That would affect the host, not only the guest.
- What a test should observe: with an HVM guest on FIFO event channels, let its stub domain call EVTCHNOP_reset on the guest in a loop while the toolstack destroys the guest. A debug build shows any overlap as an assertion in `put_page()`/`put_page_type()` or an xmalloc double-free report; a release build may show heap corruption later. Also record whether the stub domain is still running when the guest's `evtchn_destroy()` runs. If libxl always pauses it first, the overlap can't happen with the Qubes toolstack and the lead becomes a code-note.
- Newer code: unchanged in dev-qubes and staging (staging `evtchn_destroy()` 1710-1743 still calls `evtchn_fifo_destroy()` unlocked, and `evtchn_reset()` 1332-1340 has no dying check). XSA-505 (0e9d647aca, in r44) fixed only FIFO expand against reset. r43 has the same code.
- Earlier reports: none. EXP-U19, EXP-U67, XF44-0017, XF44-0105 and XF44-0187 checked FIFO teardown against the locked reset path only.
- Fix direction (words only): take `write_lock(&d->event_lock)` around `evtchn_fifo_destroy()` in `evtchn_destroy()`, or make `evtchn_reset()` return an error for a dying domain.

# XF44-0104 (chunk X44-0104)

## X44-0104-01 | xen/common/event_fifo.c:74
- Code: `evtchn_fifo_word_from_port()` rejects `port >= num_evtchns` (65-66) and then clamps the page index with `array_index_nospec(port / EVTCHN_FIFO_EVENT_WORDS_PER_PAGE, num_evtchns)` (74-75). The bound is the channel count, not the number of event-array pages, so the clamp is far too loose.
- Reach: the port is Xen's own value (the `port` of an allocated channel, or a queue tail), and every port is below `max_evtchns()`, which for FIFO is `EVTCHN_FIFO_NR_CHANNELS` = 2^17 (event_channel.h:8-11; enforced at event_channel.c:202). So `port / 1024` is at most 127, inside `event_array[EVTCHN_FIFO_MAX_EVENT_ARRAY_PAGES]`, which has 128 entries (event_fifo.c:36-41).
- Defect: real, but the wrong bound can't move the index outside `event_array[]`. On a mispredicted path the read hits the entry of a page the guest hasn't added yet (NULL) or one of the guest's own event pages.
- Effect: none beyond the missing hardening.
- Newer code: fixed upstream by 3a6cb6aae4 (2026-08-03, "xen/evtchn: fix wrong usage of array_index_nospec()", not an XSA), which clamps `port` itself against `num_evtchns`. r44, r43 and dev-qubes lack it. The backport is hardening only, not a security fix.
- Earlier reports: the upstream commit.

## X44-0104-02 | xen/common/event_fifo.c:685
- Code: `add_page_to_event_array()` (651-690) re-raises every port in the new page range whose `evtchn->pending` flag is set, by calling `evtchn_fifo_set_pending()` directly (684-686). The usual entry, `evtchn_port_set_pending()`, first checks `evtchn_usable()` (event.h:248-254), which refuses free, reserved and Xen-consumer channels (event.h:173-185). The flag is set when an event arrives before its page exists (event_fifo.c:180-184) or when the domain switches from 2-level (565-566), and nothing clears it. `evtchn_fifo_clear_pending()` returns early when the page is missing (327-328), so closing such a channel (`evtchn_free()`, event_channel.c:282-301) leaves the flag set.
- Reach: any FIFO guest: get an event raised on a port whose page is missing, close the port, then add the page with EVTCHNOP_expand_array (under `event_lock`, 697-700).
- Defect: real: a stale flag re-raises an event on a channel that is closed or now owned by Xen, bypassing the usable check.
- Effect: stays in the guest. `evtchn_fifo_set_pending()` sets the P bit in the guest's own event word and links the port on one of the guest's own queues (vCPU 0 for a freed channel, since `evtchn_free()` resets `notify_vcpu_id`). The guest sees a spurious event on a closed port. No Xen consumer callback runs on this path, and no other domain is notified.
- Newer code: unchanged in staging (692-702; the flag is still only ever set, at 184 and 581) and in r43.
- Earlier reports: none.
