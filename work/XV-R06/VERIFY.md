VERDICT X44-0117R2-01: duplicate XV-R02:X44-0117R-01 (needs-lab there; the same CR3 mismatch is X44-0059-01, needs-lab in XV-007B; no lab lane has run either yet)
VERDICT X44-0117R2-02: duplicate XV-002:X44-0020-01 (needs-lab there, reproduced by lab lane XL-003; X44-0066-01, X44-0095-02 and X44-0116-08 were matched to it before)
VERDICT X44-0117R2-03: duplicate XV-013:X44-0117-01 (code-note there)
VERDICT X44-0117R2-04: code-note
VERDICT X44-0117R2-05: duplicate XV-013:X44-0124-01 (code-note there; nested HVM only)
VERDICT X44-0117R2-06: duplicate XV-013:X44-0117-02 (code-note there; XV-R02 matched X44-0117R-03 and XV-015 matched X44-0138-02 to it)
VERDICT X44-0117R2-07: duplicate XV-R02:X44-0117R-02 (code-note there; the added wrap-around claim is refuted below)
VERDICT X44-0117R2-08: duplicate XV-013:X44-0117-03 (XSA-27, CVE-2012-5511: commit 24ff9723e0 chose the 1 GiB bound)

# XV-R06: second review of XF44-0117-R2 (chunk X44-0117, r44)

The reviewer lane XF44-0117-R2 ran on Gemini 4 Neon: all 122 assistant messages in its session file are `ai-gateway/gemini/gemini-4-neon`. This review ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5`; SUMMARY.md has the count), so the two come from different model families.

This is the third review of the chunk. XV-013 verified the first finder lane (XF44-0117) and XV-R02 the redo lane (XF44-0117-R). Seven of R2's eight leads are defects that those lanes, or the lanes of the neighbouring files, already recorded. For each one I read the code again in r44, r43 and dev-qubes before pointing to the earlier entry. Each section says where I agree with R2 and where I don't.

Code read:
- `/srv/lanes/xenwave/trees/r44` (Xen 4.22.0 with the qubes-vmm-xen `main` queue). It is the release build: `xen/.config` has `# CONFIG_DEBUG is not set` and no shadow paging.
- `trees/r43`, and QubesOS/xen `dev-qubes` `119f9b8f47` from the lab-host clone (last fetched 2026-12-21 10:30Z).
- Qubes defaults from qubes-core-admin `fb2b66d8`.
- XSAs from `xsa-history.tsv` and the public list at https://xenbits.xen.org/xsa/, read 2026-12-21 (newest entry XSA-552 of 2026-12-15).

No test was run, and no test or demonstration code was written.

## X44-0117R2-01 | xen/arch/x86/mm/hap/hap.c:783 | duplicate XV-R02:X44-0117R-01

**What the code does.** `hap_update_paging_modes()` computes the CR3 frame from the whole 64-bit `guest_cr[3]` (hap.c:783). It looks that frame up with `get_gfn()` so that any populate-on-demand fill happens before the paging lock (hap.c:786-790). Then it takes `paging_lock` (hap.c:791) and reloads CR3 (hap.c:807, 721-727). On VMX the reload reaches `vmx_load_pdptrs()` (vmx.c:1862-1868). In PAE mode that function takes the frame from the low 32 bits only (vmx.c:1641, 1647-1648) and looks it up with `P2M_ALLOC` (vmx.c:1650). If that frame is still a PoD entry, `p2m_pod_demand_populate()` starts with `pod_lock()` (p2m-pod.c:1174, called from p2m-ept.c:1064 and 1085). Its order is 48, below `paging` at 64 (mm-locks.h:352, 389). `_check_lock_level()` then prints `mm locking order violation` and calls `BUG()`, in every build (mm-locks.h:61-70).

**Where I agree with R2.** R2 describes the first of the two ways XV-R02 found: CR3 bits 63:32 are still set while the vCPU is in PAE mode, so hap.c:783 and vmx.c:1641 name different frames. Under unrestricted guest, every VM exit copies the full `GUEST_CR3` into `guest_cr[3]` (vmx.c:4204-4206). That way is X44-0059-01 (XV-007B, needs-lab) seen from the hap.c side. XV-R02 found a second way that R2 doesn't mention: the pre-fill at hap.c:790 fails when the PoD cache is empty, the result is ignored, and the retry under the paging lock reaches the same `BUG()`. I checked the lines both ways depend on and agree with needs-lab. The code shows the order violation, but only a test can show that a guest can arrange the PoD state.

**Where I don't.** R2's precondition says PoD is on for every HVM qube without PCI devices. XV-R02 found the narrower conditions in qubes-core-admin (HVM qubes that announce Qubes services, and PVH qubes without memory hotplug).

**Newer code.** `hap_update_paging_modes()`, `vmx_load_pdptrs()`, `p2m_get_page_from_gfn()` and `p2m_pod_demand_populate()` are byte-identical in r43 and dev-qubes. In `vmx_update_guest_cr()`, dev-qubes replaces `paging_mode_hap()` with `!paging_mode_shadow()` (for CR3 at vmx.c:1863), which means the same for HAP domains. No XSA in `xsa-history.tsv` or on the public list touches this path.

**Earlier reports.** XV-R02:X44-0117R-01 and XV-007B:X44-0059-01, both needs-lab. No lab lane (XL-001 to XL-042) and no file of the wave triage names either of them yet, so the test XV-R02 described is still open. R2's test description adds nothing to it.

## X44-0117R2-02 | xen/arch/x86/mm/hap/guest_walk.c:78 | duplicate XV-002:X44-0020-01

**What the code does.** For a guest in 32-bit PAE paging, `hap_p2m_ga_to_gfn_3_levels()` maps the CR3 frame and moves `top_map` to the PDPT inside it, up to 0xfe0 bytes into the page (hap/guest_walk.c:48, 76-79). `guest_walk_tables_3_levels()` then reads `top_map[guest_l3_table_offset(va)]` (guest_walk.c:221-226). For three levels `GUEST_L3_PAGETABLE_ENTRIES` is 4 (guest_pt.h:90), but `guest_l3_table_offset()` is the plain `l3_table_offset()`, masked with 511 (guest_pt.h:174, page.h:198-199). Nothing between `paging_gva_to_gfn()` (p2m.c:1632-1680) and that read limits `va` to 32 bits. A linear address of 4 GiB or more therefore gives an index of 4 or more. The 8-byte read then lands past the 32-byte PDPT, and in the next machine frame when the PDPT sits near the end of its page. For HVM vCPUs `map_domain_page()` returns the directmap address (domain_page.c:77-78), so the read goes to `mfn_to_virt(top_mfn) + 0x1000` or beyond.

**Reach.** Xen's own arithmetic takes 32-bit linear addresses past 4 GiB. Hypercall buffers that cross 4 GiB do it in `__hvm_copy()`, which adds `count` to a 64-bit address (hvm.c:3401). Compat handles are widened without a bound (compat.h:44-46), and `guest_handle_okay()` is always true for HVM (guest_access.h:41-43). The emulator's page loop does it too (emulate.c:910). Any HVM or PVH guest kernel can enter PAE paging.

**Where I agree with R2.** It is the defect of X44-0020-01 at the same read: XV-002 already names hap/guest_walk.c:78 and guest_walk.c:225. The emulator source is V-002-02, and the compat memory-op source is V-002-01. R2's "up to 4,064 bytes" is how far the 9-bit mask could reach. The paths found so far reach slots 4 and 19, which in XL-003 meant up to 0x78 bytes into the next frame.

**Newer code.** hap/guest_walk.c is identical in dev-qubes and r43, and `guest_pt.h` is identical in dev-qubes (r43 differs only outside these macros). In `guest_walk_tables()`, dev-qubes only turns four entry loads (L4, the 4-level L3, L2 and L1) into `ACCESS_ONCE` reads. The PAE read at guest_walk.c:225 is unchanged. XSA-173 and XSA-176, the XSAs `xsa-history.tsv` lists for these files, don't touch the index.

**Earlier reports.** XV-002:X44-0020-01 (needs-lab). Lab lane XL-003 reproduced it on xen-hypervisor-4.22.0-1.18.fc41: `SCHEDOP_poll` from a 32-bit PAE PVH guest made Xen read PDPT slot 4, including the first 8 bytes of the frame after the PDPT's page. The wave triage (tracker `work/XEN-WAVE-TRIAGE-B2-CL-20261221/FINAL.tsv`) keeps X44-0020-01 as the merged item (`sec:mid`, a report to the Xen security team first). X44-0066-01, X44-0095-02 and X44-0116-08 were matched to it before. R2-02 is one more sibling of that item and needs no item of its own.

## X44-0117R2-03 | xen/arch/x86/mm/hap/guest_walk.c:67 | duplicate XV-013:X44-0117-01

**What the code does.** When the CR3 frame has no page, the walk clears only the present bit (hap/guest_walk.c:67-71), plus the fetch bit without NX or SMEP (hap/guest_walk.c:116-124). So the input-only `PFEC_implicit` (bit 18, processor.h:46) stays in `*pfec`. The normal failure exit replaces `*pfec` with the walk's own value, which never has that bit (hap/guest_walk.c:114, guest_walk.c:112). `hvm_translate_get_page()` masks the bit (hvm.c:3271). `hvmemul_linear_to_phys()` doesn't, and passes the value to `x86_emul_pagefault()` (emulate.c:896-902, 911-927). The emulator sets the bit for implicit system-table accesses (emulate.c:1397, 1490, 1544, 1601, 1745).

**Effect.** On VMX, `__vmx_inject_exception()` writes the full value as the VM-entry error code (vmx.c:2010-2015). Its 16-bit `ASSERT` at vmx.c:2012 is compiled out in the release build. An error code with bits 31:16 set fails the VM-entry control checks, and `vmx_vmentry_failure()` dumps the VMCS and crashes the guest (vmcs.c:1836-1849). On SVM the guest receives a #PF error code with bit 18 set. Either way only the guest that made the access is hit, so I agree with code-note.

**Reach.** The guest has to make its CR3 frame stop being RAM between the translation in `__hvm_copy()` and the second one on the MMIO path, for example from a second vCPU. Again only that guest crashes.

**Newer code.** hap/guest_walk.c is identical in dev-qubes and r43, and `hvmemul_linear_to_phys()` is unchanged in both.

**Earlier reports.** X44-0117-01 (XV-013, code-note), at the same lines. XV-R02's spot check also found it as a missed lead in the redo lane's ledger. XSA-549 (public 2026-12-11), the newest advisory on MMIO emulation, is about accesses past the end of the vIOAPIC window, not about this exit.

## X44-0117R2-04 | xen/arch/x86/mm/hap/guest_walk.c:49 | code-note

**What the code does.** The HAP walk gets the top-level table with `p2m_get_page_from_gfn()` (hap/guest_walk.c:49-50). That lookup takes a reference for every RAM type (p2m.c:346-363, with `P2M_RAM_TYPES` at p2m.h:81-88), and those include `p2m_ram_ro` and `p2m_ioreq_server`. The lower levels come from `map_domain_gfn()` in the same way (guest_walk.c:547-549, 566-576). After a successful walk, `set_ad_bits()` writes the accessed and dirty bits into the mapped tables with `cmpxchg` (guest_walk.c:27-45, 470-498). Neither the HAP code nor the walker looks at the page's p2m type before that write; it only marks the page dirty for log-dirty.

So when a guest keeps its page tables in a frame of type `p2m_ram_ro` (writes are discarded, p2m.h:113-114) or `p2m_ioreq_server` (writes go to an ioreq server), Xen's software walk still changes bits 5 and 6 of those entries. Xen's other write paths into guest memory honour both types: `__hvm_copy()` (hvm.c:3364-3368, 3389), `_hvm_map_guest_frame()` (hvm.c:2717-2724) and the emulator's mapping helper (emulate.c:758-770).

**Reach.** Only the device model can give a guest frame either type, through `XEN_DMOP_set_mem_type` (dm.c:229, 232). For a Qubes HVM qube that is its stub domain, and `p2m_ioreq_server` also needs an ioreq server that claimed the type. The guest then only has to put its own page tables there and make Xen walk them in software, through instruction emulation or a hypercall copy. The lookup accepts only pages the guest owns, or foreign pages (p2m.c:356-375). Grant mappings are not RAM types (p2m.h:99-100), so it refuses them, and Qubes HVM and PVH qubes have no foreign entries.

**Effect.** Two bits per entry change in memory the guest owns, which its own device model marked read-only or write-tracked. No other domain's memory is written, and only the view of the device model that serves this guest is bypassed.

**Where I agree with R2.** R2's facts hold, including that read-only grant mappings are not affected, and its own rating (trigger low) fits.

**Newer code.** The same in dev-qubes (its only change to the walker is the `ACCESS_ONCE` loads) and in r43. No XSA in `xsa-history.tsv` (XSA-173 and XSA-176 for these files) or on the public list touches it.

**Earlier reports.** None. X44-0116 (the chunk that owns guest_walk.c) and its verifier XV-013 don't mention it. XF44-0066 only notes that PAE PDPTEs get no A/D write. VARIANTS.md records the lower-level site as V-R06-01.

**Why code-note.** The write breaks the contract of the two p2m types, but it only changes the guest's own memory, and only its own device model's view is affected.

## X44-0117R2-05 | xen/arch/x86/mm/hap/guest_walk.c:49 | duplicate XV-013:X44-0124-01

**What the code does.** The slow path of `p2m_get_page_from_gfn()` locks the p2m it was given (p2m.c:414; `gfn_lock()` is `p2m_lock()`, mm-locks.h:331). It then unlocks the domain's host p2m through `put_gfn()` (p2m.c:416, p2m.h:517-523). The HAP walk passes a nested p2m there only when the vCPU runs a nested guest (p2m.c:1639, 1655-1657). Otherwise both are the host p2m and the pair matches.

**Reach.** `nestedhvm_is_n2()` needs nested virtualization, which is a domain creation flag (nestedhvm.h:26-28, domain.c:597). The guest can't set it: `hvm_allow_set_param()` refuses `HVM_PARAM_NESTEDHVM` for every caller (hvm.c:4130, 4166-4171). libxl defaults it to off (libxl_create.c:468), and the Qubes template disables `vmx` and `svm` for every qube (qubes-core-admin templates/libvirt/xen.xml:25-27).

**Where I agree with R2.** The lock mismatch is real. It is the defect X44-0124-01 records at its root (p2m.c:416), and that entry already names hap/guest_walk.c:49 and 91 and guest_walk.c:548 as the nested callers. It is not reachable under Qubes defaults.

**Newer code.** dev-qubes adds a nested-p2m flush to `p2m_get_nestedp2m_locked()` (p2m.c:1547-1554) but leaves `p2m_get_page_from_gfn()` alone. The same in r43.

## X44-0117R2-06 | xen/arch/x86/mm/hap/hap.c:72 | duplicate XV-013:X44-0117-02

**What the code does.** `track_dirty_vram()` tests `d->is_dying` once, without a lock (dm.c:54-55). `hap_track_dirty_vram()` then allocates the bitmap (hap.c:68), takes `paging_lock` (hap.c:72) and allocates `dirty_vram.hap` if it is NULL (hap.c:74-85), without a second test. `hap_teardown()` frees that pointer under the same lock (hap.c:638). `hap_final_teardown()` doesn't free it (hap.c:543-557), and `paging_final_teardown()` calls `hap_teardown()` again only while paging pages remain (paging.c:826-832). So a call that passed dm.c:54 before `domain_kill()` and takes the lock after `hap_teardown()` leaks one `struct hap_dirty_vram`, two `unsigned long` fields (hap.c:39-42).

**Reach and effect.** Only the target's stub domain, racing the target's destruction. XV-013 and XV-R02 found that libxl destroys and pauses the stub domain first, which closes the window in practice. At most 16 bytes of Xen heap leak per destroyed qube. I agree with code-note.

**Newer code.** The same in dev-qubes, whose only hap.c change is in `hap_make_monitor_table()`, and in r43, where the field is `dirty_vram`.

**Earlier reports.** X44-0117-02 (XV-013, code-note). XV-R02 matched X44-0117R-03 to it, and XV-015 matched X44-0138-02.

## X44-0117R2-07 | xen/arch/x86/mm/hap/hap.c:96 | duplicate XV-R02:X44-0117R-02

**What the code does.** The function records the new range under `paging_lock` (hap.c:87-94) and drops the lock (hap.c:96). Only then does it change the old range back to `ram_rw` and the new one to log-dirty (hap.c:102-111). The stop request does the same (hap.c:138-157). Each change takes the p2m lock on its own and updates `p2m->logdirty_ranges` (p2m.c:913-925, 943-971). So two overlapping calls can apply their type changes in a different order from their records.

**Reach.** Two concurrent callers for one target. Under Qubes defaults the only caller other than dom0 is the target's stub domain. It has one vCPU (libxl_dm.c:2085), and the call has no continuation, so its calls can't overlap. I agree with code-note.

**The added wrap-around claim is refuted.** R2 also says `begin_pfn + nr_frames` lacks an overflow check. A wrapped sum has no effect here. `change_type_range()` works on `end_exclusive - 1`, clips it to the host p2m's `max_mapped_pfn` and returns when `start > end` (p2m.c:852, 869-878). `p2m_log_dirty_range()` loops while `pfn < begin_pfn + nr` (p2m.c:2211), which is false at once for a wrapped sum. The record can hold an inverted range, but no p2m entry or rangeset changes because of it. XV-015 reached the same result for the same claim at dm.c (X44-0138-01).

**Newer code.** `hap_track_dirty_vram()`, `change_type_range()` and `p2m_log_dirty_range()` are byte-identical in dev-qubes. r43 differs only in names (`sh_dirty_vram`, `paging_log_dirty_range()` at paging.c:587).

## X44-0117R2-08 | xen/arch/x86/mm/hap/hap.c:127 | duplicate XV-013:X44-0117-03

**What the code does.** A repeated call for the same range pauses the target and calls `p2m_log_dirty_range()` (hap.c:117-130). That function changes up to `nr` frames one at a time under the p2m lock, with no preemption point (p2m.c:2209-2215). `nr` is capped at 262,144 frames (dm.c:51-52). The other calls R2 names (hap.c:103, 110, 156) go through `p2m_change_type_range()`, which uses the p2m's range operation (p2m.c:899-904) instead of a loop over single frames.

**Effect and history.** One call can make up to 262,144 single-entry changes. That bound is the fix of XSA-27 (CVE-2012-5511). Commit 24ff9723e0, read in the dev-qubes clone, says "Integrating preemption into the p2m updates is hard so simply limit to 1GB". It is a trade-off upstream chose, not a further defect.

**Newer code.** The same in dev-qubes. In r43 the same loop is `paging_log_dirty_range()`.

**Earlier reports.** X44-0117-03 (XV-013, duplicate XSA-27), and X44-0117R-04 (XV-R02, duplicate of it).

## Lane notes

- `skills loaded: qubes-code-quality (references/repos/xen.md) 2026-12-21T11:28:13Z`. This lane writes no code, commit or submission text, so the skill's SKILL.md wasn't needed. I read the guide after my first reads of the trees, and nothing in it changed a verdict.
- Source review only. No test or demonstration code was written.
