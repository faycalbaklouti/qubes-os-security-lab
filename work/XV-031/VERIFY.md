VERDICT X43-0038-01: duplicate X44-0111-01 (XV-012: needs-lab; same code in r43 at mm.c:1031 and :3123)
VERDICT X43-0038-02: duplicate X44-0112-04 (XV-012: needs-lab; same root cause as X44-0094-01, XV-011: needs-lab)
VERDICT X43-0039-01: duplicate X44-0112-01 (XV-012: needs-lab)
VERDICT X43-0039-02: duplicate X44-0112-02 (XV-012: needs-lab)
VERDICT X43-0039-03: duplicate X44-0112-03 (XV-012: code-note)
VERDICT X43-0040-01: duplicate tracker work/EXP-U26/notes/02-pv-mmu-physdev.md:52 and work/EXP-U68/covered-clean.md:89 (upstream fix f78ced6adb, absent from r43; X44-0113-01 in XV-012)
VERDICT X43-0040-02: duplicate X44-0113-02 (XV-012: needs-lab)
VERDICT X43-0040-03: duplicate X44-0113-03 (XV-012: code-note)
VERDICT X43-0040-04: duplicate X44-0113-04 (XV-012: needs-lab)
VERDICT X43-0040-05: duplicate X44-0111-01 (the other side of the race in X43-0038-01; XV-012: needs-lab)
VERDICT X43-0041-01: duplicate tracker C-02 (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:33,172; X44-0114-02 in XV-012)
VERDICT X43-0041-02: duplicate tracker C-02 (same record as X43-0041-01)
VERDICT X43-0041-03: duplicate tracker C-01 (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:32,154 and proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm; upstream fix 38d0780979)
VERDICT X43-0041-04: refuted
VERDICT X43-0041-05: duplicate tracker proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm (live AMD guest crash; upstream fix 8f36bde2b2)
VERDICT X43-0042-01: duplicate X44-0115-01 (XV-013: code-note)
VERDICT X43-0043-01: duplicate X43-0020-01 (XV-029: needs-lab, shared root cause with X44-0038-01 and X44-0108-01)
VERDICT X43-0043-02: duplicate tracker 11327-08 (patches/verified/xen-qemu/11327-08-xen-419-p2m-pod-and-superpage-ioreq-teardown.patch; X44-0123-03 in XV-013)
VERDICT X43-0043-03: code-note
VERDICT X43-0044-01: duplicate X44-0124-01 (XV-013: code-note)
VERDICT X43-0044-02: code-note
VERDICT X43-0044-03: code-note
VERDICT X43-0044-04: duplicate X44-0124-02 (XV-013: code-note)
VERDICT X43-0044-05: code-note
VERDICT X43-0045-01: code-note
VERDICT X43-0045-02: duplicate XSA-540 (CVE-2026-142560, upstream d2cb35d1b1, absent from r43; X44-0125-04 in XV-014)
VERDICT X43-0046-01: duplicate XSA-550 (CVE-2026-142567, upstream 5bbc5247c3, stable-4.19 272fc1e923, absent from r43; X44-0130-01 in XV-014; tracker 11327-03)
VERDICT X43-0046-02: duplicate EXP-U4-04 (tracker proofs/xenproject__xen__pod-order-and-chunk; X44-0132-02 and X44-0133-02 in XV-014)
VERDICT X43-0046-03: duplicate X44-0133-01 (XV-014: confirmed-source)
VERDICT X43-0046-04: duplicate X44-0132-09 (XV-014: code-note)
VERDICT X43-0046-05: duplicate X44-0132-06 (XV-014: code-note)
VERDICT X43-0046-06: duplicate X44-0132-05 (XV-014: code-note)
VERDICT X43-0046-07: refuted

# XV-031: second review of the leads of XF43-0037 to XF43-0046

All ten finder lanes ran on `ai-gateway/gemini/gemini-4-neon` for every assistant message (their `out.jsonl` on aws2). This lane ran on `anthropic/claude-opus-5-5` for every assistant message, so the review comes from another model family. It is a source review only. I ran no test and wrote no test or demonstration code. Two disassembly reads of the setup lane's r43 build (`XEN-WAVE-SETUP-20261219/work/build-r43/xen/xen-syms`) settle what the shipped binary does; they are kept in `work/`.

Trees: `/srv/lanes/xenwave/trees/r43` (Xen 4.19.6 with the `release4.3` queue, rel 9) and `trees/r44` on aws2, and QubesOS/xen `dev-qubes` `119f9b8f47` on the lab host. Line numbers are r43 unless stated. For every function a lead names, I diffed the r43 body against r44 and read the dev-qubes copy where the lead is r43-specific. skills loaded: clear-human-communication, qubes-description-quality (D0), qubes-code-quality (C0, C1) 2026-12-21T06:27Z; guide read: xen 2026-12-21T06:27Z.

Build facts used for reach (the r43 build config, `work/build-r43/xen/.config`): `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `# CONFIG_PV32`, `# CONFIG_PV_LINEAR_PT`, `# CONFIG_SHADOW_PAGING`, `# CONFIG_MEM_SHARING`, `# CONFIG_MEM_PAGING`, `# CONFIG_XSM` (dummy policy), `# CONFIG_DEBUG` (ASSERTs compiled out, BUG_ON kept), `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`. Grant tables v2 are off unless Xen boots with `gnttab=max-ver:2` (`GNTTAB_MAX_VERSION 1`, grant_table.c:185-189, Qubes patch 1015). Altp2m needs `HVM_PARAM_ALTP2M`, which only dom0 can set (hvm.c:4325-4331, `XSM_PRIV`). Qubes never enables nested HVM. Stub domains are PV64 with one vCPU.

Twenty-six of the 33 leads repeat a defect that an earlier record already covers: an r44 lead judged by XV-011 to XV-014, an r43 lead judged by XV-029, an XSA, or a tracker item. For those I checked that the r43 code is the same and wrote my own reading below. The five code-notes and two refutations are r43-specific or new.

---

## X43-0038-01 | xen/arch/x86/mm.c:1031 | a foreign WC mapping sets `_PGT_non_coherent` without a type reference, while `_get_page_type()` sets `PGT_validated` with a plain read-modify-write

- Code: for a writable PTE that maps a page of an external-paging (HVM) domain, `get_page_from_l1e()` takes no type reference (mm.c:1006-1008), but it still sets `_PGT_non_coherent` for a WC writable mapping on CPUs without self-snoop (:1029-1031). `_get_page_type()` assumes exclusive access while a page is validate-locked (:3024-3029) and sets `PGT_validated` with `|=` (:3122-3123). In the shipped r43 binary that line is a plain load (`or 0x10(%rbx),%rax`), one more instruction, and a plain store (`mov %rax,0x10(%rbx)`), with no lock prefix. A locked `set_bit()` from another CPU that lands between the two is lost. One that lands before the load survives, so the window is those three instructions.
- Reach: a PV stub domain with I/O permissions (a passthrough qube such as sys-net or sys-usb) maps a page of its HVM target WC and writable through `mmu_update` with `foreigndom`. At the same moment the target (the same attacker after a device-model compromise) takes the first writable type reference on a fresh page. This needs a CPU without `X86_FEATURE_XEN_SELFSNOOP`, which includes all AMD CPUs.
- Effect: the lost bit makes `cleanup_page_mappings()` skip the XSA-402 cache flush when the page is freed (:2509). Whether a stale cache line can then matter to the next owner can't be settled from source.
- Newer code and other tree: `_get_page_type()` and `cleanup_page_mappings()` are identical in r44. `get_page_from_l1e()` differs only by a local variable and an `-EILSEQ` return. XV-012 found both unchanged in dev-qubes.
- Earlier reports: X44-0111-01 (XV-012: needs-lab). I agree. Its lab test applies to r43 unchanged, but it needs instrumentation that widens the window, because the natural one is three instructions long.

## X43-0038-02 | xen/arch/x86/mm.c:1241 | dropping a foreign writable PV mapping releases the writable type reference without flushing the mapping domain's TLB

- Code: `put_page_from_l1e()` drops the type reference of a writable PTE to another PV domain's page (mm.c:1239-1241). Its callers that clear a PTE (`mod_l1_entry()`, `demote_l1_table()`, the PV grant paths, `ptwr_emulated_update()`) don't flush the caller's TLB first. When the owner later changes the page's type, `_get_page_type()` flushes only the owner's `dirty_cpumask` (:3048-3070). Release builds have `_PAGE_GNTTAB == 0`, so a grant PTE can be cleared this way too.
- Reach: two PV domains, one granting a page writable to the other (grant mapping is open to all domains under the dummy policy). Under Qubes defaults both must be stub domains under the attacker's control.
- Effect: if the stale writable translation survives until the owner has validated the page as a page table, the mapping domain can still write that page table.
- Newer code and other tree: `put_page_from_l1e()`, `demote_l1_table()` and `_get_page_type()` are identical in r44. `put_page_from_l1e()` in dev-qubes (mm.c:1236-1286) only renames the shutdown test.
- Earlier reports: X44-0112-04 (XV-012: needs-lab), with the same root cause as X44-0094-01 (XV-011: needs-lab) and V-012-10. One lab test covers all sites.

## X43-0039-01 | xen/arch/x86/mm.c:2773 | interrupted devalidation of an L3/L4 left partial at slot 511 marks it `PGT_validated`

- Code: `demote_l3_table()` and `demote_l4_table()` turn `-EINTR` into `-ERESTART` only when `i < 511` (mm.c:1956, :1987). A table left partial at slot 511 starts its devalidation at 511, so an `-EINTR` there comes back unchanged. `_put_final_page_type()` then marks the never-completed table `PGT_validated` (:2768-2774).
- Reach: `-EINTR` needs a failed cmpxchg on the child's `type_info`, which needs a second vCPU of the same PV domain. Default Qubes domains can't do that (stub domains have one vCPU). PV guests with two or more vCPUs can.
- Newer code and other tree: the four functions are identical in r44. XV-012 found them unchanged in dev-qubes.
- Earlier reports: X44-0112-01 (XV-012: needs-lab). I agree, with low priority for Qubes defaults.

## X43-0039-02 | xen/arch/x86/mm.c:1608 | a validation error at slot 0 leaks the reference that the partial state holds on the slot-0 child

- Code: when an L3 or L4 validation resumes at slot 0 with `PTF_partial_set`, an error from the child keeps the child's general reference (`get_page_and_type_from_mfn()`, mm.c:1109-1110). But `promote_l3_table()` records `partial_flags` and `old_guest_table` only `if ( i )` (:1608, and :1592 for `-EINTR`). `validate_page()` then sets `type_info` to 0 (:2669), and the next type change clears `partial_flags` (:3126-3131). Nothing drops that reference afterwards.
- Reach: one vCPU is enough, so a default stub domain can do it. XV-012 gives the sequence.
- Effect: one leaked general reference per round, and the domain can't finish dying.
- Newer code and other tree: `promote_l3_table()`, `promote_l4_table()` and `get_page_and_type_from_mfn()` are identical in r44. `validate_page()` differs only in layout (r44 uses `break` and `fallthrough`).
- Earlier reports: X44-0112-02 (XV-012: needs-lab). I agree.

## X43-0039-03 | xen/arch/x86/mm.c:1998 | `nr_l4_pages` is decremented for an L4 whose promotion never completed

- Code: `promote_l4_table()` increments the counter only on full success. `demote_l4_table()` decrements it whenever `rc >= 0` (mm.c:1996-2000).
- Effect: its only reader is the restore path, so only the domain's own bookkeeping goes wrong. Identical in r44.
- Earlier reports: X44-0112-03 (XV-012: code-note). I agree.

## X43-0040-01 | xen/arch/x86/mm.c:3094 | an IOMMU (un)map failure in `_get_page_type()` drops the type reference of a page that isn't validated

- Code: on an IOMMU failure during a writable-to-other type change, `_put_page_type(page, 0, NULL)` runs on a page without `PGT_validated` (mm.c:3092-3096) and hits the `BUG_ON` at :2815-2816 unless the owner is dying.
- Reach: needs a PV domain with IOMMU page-table sync (dom0 under Qubes, since stub domains get no IOMMU context of their own) and an IOMMU allocation or flush failure, which no guest chooses.
- Newer code: upstream `f78ced6adb` (`PTF_recovery`) is in dev-qubes and absent from r43 and r44.
- Earlier reports: the tracker already lists this missing fix with the same reach. X44-0113-01 (XV-012) is the same.

## X43-0040-02 | xen/arch/x86/mm.c:3194 | `put_old_guest_table()` forgets the partial state when `_put_page_type()` returns `-EINTR`

- Code: `put_old_guest_table()` sets `old_guest_table_partial = (rc == -ERESTART)` (mm.c:3192-3195). An `-EINTR` on a partial put, which means "nothing done", turns the record into a full reference. The next continuation then drops a full reference that it doesn't hold.
- Reach: the failed cmpxchg behind `-EINTR` needs a second vCPU of the same PV domain, as in X43-0039-01.
- Earlier reports: X44-0113-02 (XV-012: needs-lab). Identical code in r44. I agree.

## X43-0040-03 | xen/arch/x86/mm.c:3444 | `vcpumask_to_pcpumask()` indexes `d->vcpu[]` after a plain bounds check

- Code: the bit position from the guest's mask is checked against `d->max_vcpus` (mm.c:3442) and then used for `d->vcpu[vcpu_id]` (:3444) with no `array_index_nospec()`. `domain_vcpu()` has the barrier.
- Reach: any PV domain, through `MMUEXT_TLB_FLUSH_MULTI`, `MMUEXT_INVLPG_MULTI` or `update_va_mapping` flush masks.
- Effect: speculative only.
- Earlier reports: X44-0113-03 (XV-012: code-note). The r43 loop has the same check and load. I agree.

## X43-0040-04 | xen/arch/x86/mm.c:4239 | `MMU_MACHPHYS_UPDATE` with `foreigndom = DOMID_IO` writes M2P entries without a privilege check

- Code: the dummy `xsm_mmu_update()` skips the page-owner check when the owner is `dom_io` (xen/include/xsm/dummy.h:651-662), and the `MMU_MACHPHYS_UPDATE` call passes no page-table owner (mm.c:4239). So any PV domain can set M2P entries of frames that belong to `dom_io`.
- Earlier reports: X44-0113-04 (XV-012: needs-lab). `do_mmu_update()` and the dummy hook are identical in r43 and r44. I agree.

## X43-0040-05 | xen/arch/x86/mm.c:3123 | the plain `|= PGT_validated` races with the locked `set_bit(_PGT_non_coherent)`

The same race as X43-0038-01, seen from the `_get_page_type()` side. See that section for the compiled instruction sequence and the reach. Duplicate of X44-0111-01.

## X43-0041-01 and X43-0041-02 | xen/arch/x86/mm.c:4727 and :4742 | `get_mfn_from_pfn()` (Qubes patch 1200) leaks the RCU reference and the gfn lock on error paths

- Code: the early `-ENOMEM` returns (mm.c:4727, :4731) skip `rcu_unlock_domain()`, and the `INVALID_MFN` exit (:4742-4744) skips `put_gfn()`, which leaves the target's p2m lock held.
- Reach: `is_hardware_domain()` only (:4715), so dom0.
- Earlier reports: tracker C-02 already records both defects (and X44-0114-02 in XV-012). The function is identical in r44.

## X43-0041-03 | xen/arch/x86/mm.c:5191 | `subpage_mmio_write_emulate()` writes to the page base instead of `addr + offset`

- Code: the r43 backport (Qubes patch 0301) writes every permitted sub-page store to offset 0 of the mapped page (mm.c:5179-5201). Upstream `8847d6e23f` had the same mistake, and `38d0780979` ("account for the offset when performing subpage r/o MMIO access", Xen 4.21) fixed it. r44 writes to `addr + offset` (r44 mm.c:5201). r43 lacks the fix.
- Reach: sub-page ranges exist only when Xen boots with `dbgp=xhci` (xhci-dbc.c:1230-1233, the only caller of `subpage_mmio_ro_add()`). A domain other than dom0 reaches them only with `share=yes`. Neither is a Qubes default.
- Effect: misdirected writes inside the shared controller's page, which can also land on the read-only DbC registers when they sit at offset 0.
- Earlier reports: tracker C-01, and the live proof `proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm` (writes land at offset 0x00 on Intel).

## X43-0041-04 | xen/arch/x86/mm.c:5243 | `mmio_ro_emulated_write()` accepts power-of-two sizes above 8

Reasoning for the verdict (refuted): the size check (mm.c:5243-5244) does let 16, 32 and 64 through to `subpage_mmio_write_emulate()`, whose `default:` is `ASSERT_UNREACHABLE()` (:5202-5205). But both emulator op tables for this path set only `read`, `insn_fetch`, `write` and `validate` (hvm/emulate.c:2880-2885, pv/ro-page-fault.c:301-306). Without `get_fpu`, `blk` or `cmpxchg`, `x86_emulate()` refuses every instruction that would produce a write wider than 8 bytes before `ops->write` is reached. Even if such a write arrived, the release build compiles the assertion out and takes `goto write_ignored`, which drops the write with a log line. Upstream `8dbd9966f8` adds the bound as hardening. No reachable effect.

## X43-0041-05 | xen/arch/x86/mm.c:5212 | the sub-page MMIO path uses `gla`, which is `~0UL` on AMD

- Code: `svm_do_nested_pgfault()` passes `gla = ~0UL` (svm.c:1617). `hvm_emulate_one_mmio()` copies it into `mmio_ro_ctxt.cr2` (hvm/emulate.c:2886). `subpage_mmio_write_accept()` looks up the offset of `~0UL` (mm.c:5212), and `mmio_ro_emulated_write()` rejects every access because `offset != cr2` (:5243-5244). The fault then ends in `domain_crash()` of the faulting guest.
- Reach: AMD host, `dbgp=xhci,share=yes`, and an HVM qube that owns the shared controller.
- Effect: that guest crashes, which stays inside the calling domain.
- Newer code: upstream `8f36bde2b2` (Xen 4.21) moved HVM handling to an MMIO handler keyed on the gpa (r44 hvm/mmio.c:13-112). r43 lacks it.
- Earlier reports: the same tracker proof shows the crash on AMD at `svm.c:1659`, and a backport of `8f36bde2b2` passing. X43-0015-04 is the same issue from the emulate.c side.

## X43-0042-01 | xen/arch/x86/mm.c:6311 | `__set_fixmap()` ignores a `map_pages_to_xen()` failure

The body is identical to r44 (mm.c:6307-6312). A runtime failure needs an MSI-X fixmap slot beyond the static L1 and a failed Xen heap allocation, and no guest chooses either. Duplicate of X44-0115-01 (XV-013: code-note). I agree.

## X43-0043-01 | xen/arch/x86/mm/p2m-pt.c:812 | the unlocked `p2m_pt_get_entry()` walk reads entries twice and can walk freed tables

- Torn reads: the C source reads each entry twice (flags at p2m-pt.c:832, 874 and 912; MFN at :862, 901 and 929), with no `read_atomic()`. The shipped r43 binary loads each level once and derives the flags and the MFN from the same register (`mov (%r15),%r12` at 832, `mov (%r12),%rax` at 874, `mov (%r15),%rdx` at 912; see `work/p2m_pt_get_entry.r43.dis`). So the torn-read consequences in the lead don't happen with this build. They do depend on the compiler, because nothing in the source forces a single load.
- Stale walks on a live domain: freed tables go back to the domain's own paging pool. No unlocked caller in the built r43 code uses the returned MFN to touch memory (emulate.c:338, 1850, 1931, 2010-2011, 2151, hvm.c:5061, svm.c:1629, 1654). The shadow and mem-sharing callers aren't built, and `p2m_get_page_from_gfn()` takes the read lock (p2m.c:382-383). So a stale result is a wrong type hint for the calling domain only.
- The teardown race: a stub domain that walks its target's p2m while `p2m_teardown()` frees tables to the heap is the open question of X43-0020-01. In r43 libxl, each `libxl__destroy_domid()` chain pauses its domain only after its own PCI teardown (libxl_domain.c:1225-1274), and the target reaches `xc_domain_destroy()` (:1637) at the end of a longer chain. That makes the overlap unlikely, but nothing orders it by construction. The lab test described for X43-0020-01 should also cover `p2m_pt_get_entry()` on an AMD host, since that walk maps whatever MFN the freed entry holds.
- Earlier reports: X43-0020-01 (XV-029: needs-lab, which stands for X44-0038-01 and X44-0108-01 too). XV-013 refuted the r44 twin X44-0123-04 on the libxl pause order.

## X43-0043-02 | xen/arch/x86/mm/p2m-pt.c:188 | a superpage that replaces an L1 table leaves `p2m->ioreq.entry_count` raised

`p2m_free_entry()` frees the old L1 table without visiting its leaves (p2m-pt.c:188-206, identical in r44). The effect stays with the domain: its ioreq-server and log-dirty setup is refused afterwards. Tracker patch 11327-08 ("account L1 teardown", written for Xen 4.19) patches exactly this function.

## X43-0043-03 | xen/arch/x86/mm/p2m-pt.c:172 | `p2m_find_entry()` keeps a 32-bit index and has no `array_index_nospec()`

Reasoning for the verdict (code-note):
- Architecture: r43 has the complete XSA-538 fix. `0512-xsa538.patch` is the same three-line bound as upstream `366ad1900b11` (p2m-pt.c:597-598, refusing `gfn >= 2^36` in `p2m_pt_set_entry()`). Every other path into `p2m_find_entry()` is bounded: the range-change paths (:335, 354, 356) by `max_mapped_pfn`, and `do_recalc()` from the AMD fault path (:530) by the hardware GPA width. So the truncation at :172-174 needs `gfn >= 2^59`, which no r43 caller passes. The "incomplete fix" claim doesn't hold for r43.
- Speculation: the bound and the `index >= max` check are plain branches. Under misprediction, `do_recalc()` could read past the root table and feed that value into the next level's map and load, which is a Spectre-v1 shape. That is a hardening gap of the kind Xen fixes with `array_index_nospec()`. Reach: any HVM or PVH qube on an AMD host. Showing a leak would mean building a side-channel demonstration, so I propose no test.
- Newer code: dev-qubes keeps the 32-bit index and also lacks the XSA-538 bound (p2m-pt.c:169-183; it predates the advisory). r44 lacks the bound (XV-013: duplicate XSA-538).

## X43-0044-01 | xen/arch/x86/mm/p2m.c:401 | the slow path locks the p2m it was passed but `put_gfn()` unlocks the host p2m

Identical in r44 (p2m.c:398-401). Only the nested-HVM walks pass another p2m, and Qubes doesn't enable nested HVM. Duplicate of X44-0124-01 (XV-013: code-note). I agree.

## X43-0044-02 | xen/arch/x86/mm/p2m.c:554 | `p2m_remove_entry()` clears the M2P entry when the gfn already became a hole

Reasoning for the verdict (code-note):
- Code: the old-entry check applies only when `p2m_is_valid(t)` (RAM and MMIO types, asm/p2m.h:171), so a hole, grant, foreign or PoD entry passes without comparing the MFN (p2m.c:540-543). The M2P loop then sets `INVALID_M2P_ENTRY` for the caller's MFN (:549-556). `XENMEM_remove_from_physmap` looks the page up unlocked first (memory.c:1617-1654), so another vCPU can move that MFN to a different gfn in between. The M2P entry of a page that is still mapped then reads invalid.
- Reach: any HVM or PVH qube with two vCPUs, racing on its own p2m.
- Effect under Qubes defaults: the domain's own M2P and P2M disagree. Its later gmfn moves of that page fail with `-EXDEV`, its dirty tracking misses the page, and it can alias its own shared-info or v1 grant frames at two gfns. Those frames live as long as the domain. The cross-domain consequence the lead describes, freeing a v2 status frame that is still mapped, needs grant tables v2, which are off by default. It is also the class XSA-540 removes by keeping status frames for the domain's lifetime.
- Newer code: upstream `b04114ae2d` ("x86/P2M: correct old entry checking in p2m_remove_entry()", Xen 4.21) checks RAM, grant and foreign types against the MFN and requires `INVALID_MFN` for holes. r44 has it (r44 p2m.c:555-558), and r43 doesn't.
- Earlier reports: none. The tracker lists `b04114ae2d` only in a commit inventory (`proofs/xenproject__xen__4.22-guest-reachable-source-review/scope/mm.tsv:92`). This is a Qubes R4.3 backport gap for a tracker note.

## X43-0044-03 | xen/arch/x86/mm/p2m.c:540 | the same check lets a grant or foreign entry be replaced without comparing its MFN

Reasoning for the verdict (code-note):
- This is the same missing check as X43-0044-02, and the same upstream commit fixes both. With the race above, a grant entry that vCPU 1 put at the gfn is replaced with `p2m_invalid` (:561-562). The grant code still holds its references, so nothing is freed. The later `GNTTABOP_unmap_grant_ref` fails in `replace_grant_p2m_mapping()`, and the grant stays pinned until the mapping domain dies. The mapping domain could already keep that grant forever by never unmapping it, so no new capability results.
- The foreign-entry case (a dropped reference before the deferred flush) needs a translated domain with foreign mappings, and Qubes has none.
- PoD entries also pass the check, which leaves the domain's own `pod.entry_count` too high.

## X43-0044-04 | xen/arch/x86/mm/p2m.c:734 | `p2m_add_page()` skips the M2P restore when the aliasing removal fails

Identical in r44. The branch needs the target range to already map the page elsewhere, and the effect is the domain's own M2P. Duplicate of X44-0124-02 (XV-013: code-note). I agree.

## X43-0044-05 | xen/arch/x86/mm/p2m.c:936 | `p2m_change_type_range()` walks the altp2m views without `altp2m_list_lock`

Reasoning for the verdict (code-note):
- Code: the loop reads `altp2m_eptp[i]` under the host p2m lock only (p2m.c:930-945). `p2m_destroy_altp2m_by_id()` resets the view under the list lock and the view's own p2m lock. The reset frees `logdirty_ranges` and sets it to NULL (p2m.c:60-67) before `altp2m_eptp[i]` is invalidated. A `change_type_range()` that takes the view's lock after the reset then calls `rangeset_add_range()` or `rangeset_remove_range()` on NULL (:899, :903). The race is real wherever altp2m is in use.
- Reach: altp2m must be enabled through `HVM_PARAM_ALTP2M`, which needs `XSM_PRIV` (hvm.c:4325-4331, dummy.h:560-565), so only dom0 can turn it on. Qubes never does, and `altp2m_active()` stays false for every qube. Altp2m is Tech Preview upstream.
- Newer code: the same loop exists in r44 and dev-qubes (dev-qubes p2m.c:948-965, bounded by `nr_altp2m`). The three sibling loops are V-031-01 to V-031-03.

## X43-0045-01 | xen/arch/x86/mm/p2m.c:1622 | the nested-HVM `npfec` loses the write and fetch bits

Reasoning for the verdict (code-note):
- Code: `struct npfec` has 1-bit `unsigned int` fields (xen/include/xen/mm.h:183-190). `paging_gva_to_gfn()` initialises `.write_access = *pfec & PFEC_write_access` (the value 2) and `.insn_fetch = *pfec & PFEC_insn_fetch` (the value 16) (p2m.c:1620-1624). Conversion to a 1-bit unsigned field keeps bit 0, so both fields are always 0. `nvmx_hap_walk_L1_p2m()` (vvmx.c:2351-2352) and `nsvm_hap_walk_L1_p2m()` (nestedsvm.c:1206-1209) therefore check only read permission in L1's EPT or NPT. Xen's emulated writes and fetches on behalf of an L2 guest ignore L1's write and execute restrictions.
- History: upstream `ddf820e1d6` (2021, "x86/hvm: Rework nested hap functions to reduce parameters", "No functional change") replaced `!!(*pfec & PFEC_write_access)` with this initialiser. The other `npfec` initialisers are fine (svm.c:1605-1608 uses `!!`, vmx.c:3792-3795 copies 1-bit fields, emulate.c:1151-1153 takes a `bool`).
- Reach: nested HVM only. Qubes disables `vmx` and `svm` for every HVM qube, so `nestedhvm_is_n2()` is never true. Nested HVM is Experimental upstream.
- Effect: L2-to-L1 isolation inside one nested-virt domain. Xen and other domains are not affected.
- Newer code and other tree: the same in r44 (p2m.c:1647-1651; XF44-0125 marked it clean because of the nested gate) and in dev-qubes (p2m.c:1651-1655). This is a real upstream bug, worth a plain upstream report outside the security process.

## X43-0045-02 | xen/arch/x86/mm/p2m.c:2080 | special pages are unhooked without holding a reference, racing the freeing of grant v2 status frames

The race needs a grant v2 status frame, so `gnttab=max-ver:2`, which Qubes doesn't set (GNTTAB_MAX_VERSION 1). Status frames are the only special pages that the p2m path can see freed at run time (`free_xenheap_page()` at grant_table.c:1837 and :1907). Shared-info and v1 grant frames live as long as the domain, and the deferred IOTLB flush at the end of a batch leaves only the caller's own device with a short-lived mapping to its own page. XSA-540 (`d2cb35d1b1`) keeps status frames for the domain's lifetime, which removes the freeing that both paths in the lead race against. It is absent from r43. XV-014 recorded the r44 twin as X44-0125-04.

## X43-0046-01 | xen/common/memory.c:144 | compat `increase_reservation` copies back translation-area entries that the native call never wrote, then hits `BUG_ON`

The defect sits in the compat copy-out (compat/memory.c:509-516), not in `increase_reservation()`, which correctly skips the write-back for translated guests (memory.c:143-151). For `XENMEM_increase_reservation` the compat layer never fills the slots (compat/memory.c:122). A 32-bit HVM or PVH caller therefore reads stale data, and `BUG_ON(pfn != ...)` fires on a value above 32 bits. That is XSA-550, still missing from r43, r44 and dev-qubes (XV-014, X44-0130-01; tracker 11327-03 records it as DoS only).

## X43-0046-02 | xen/common/memory.c:171 | a PoD request may use `MAX_ORDER` for another domain

The same check as r44 (`MAX_ORDER` for `MEMF_populate_on_demand`, memory.c:171-172), reachable by a stub domain on its target. Duplicate of EXP-U4-04 (tracker proof, RFC on xen-devel).

## X43-0046-03 | xen/common/memory.c:1079 | `XENMEM_reserved_device_memory_map` has no XSM or privilege check

The r43 case (memory.c:1838-1863) has no check, like r44. Duplicate of X44-0133-01 (XV-014: confirmed-source).

## X43-0046-04 | xen/common/memory.c:1326 | `acquire_resource()` passes unreferenced MFNs to the x86 `set_foreign_p2m_entry()`

The translated-caller branch needs a PVH device model or a PVH dom0. Qubes stub domains are PV and map the MFN list through `mmu_update`, which checks ownership. Identical in r44, apart from a `CONFIG_VMTRACE` guard. Duplicate of X44-0132-09 (XV-014: code-note).

## X43-0046-05 | xen/common/memory.c:596 | `memory_exchange()` checks the list from `nr_exchanged` but starts at the chunk boundary below it

The extra reads stay in the caller's own list, and only PV callers reach the exchange (`steal_page()` refuses translated domains). Identical in r44. Duplicate of X44-0132-06 (XV-014: code-note).

## X43-0046-06 | xen/common/memory.c:831 | the `fail:` path frees stolen pages of a dying domain without lowering `tot_pages`

Only a remote caller with `XSM_TARGET` over a PV domain, that is dom0, can see the domain become dying during the call. Identical in r44 (memory.c:830-835 here). Duplicate of X44-0132-05 (XV-014: code-note).

## X43-0046-07 | xen/common/memory.c:1057 | `construct_memop_from_reservation()` indexes `vnode_to_pnode[]` without `array_index_nospec()`, before the XSM check

Reasoning for the verdict (refuted): the index is used only when `d->vnuma` is set (memory.c:1048), and only dom0 sets it, through `XEN_DOMCTL_setvnumainfo`. Qubes configures no vNUMA, so the block never runs on a Qubes host. Even with vNUMA, the loaded byte only feeds `MEMF_node()` flag bits (:1058-1062), not a second load whose address depends on it. The early call before `xsm_memory_adjust_reservation()` (:1425 vs :1438) only takes a read lock and returns nothing about the other domain. Same code in r44 and dev-qubes (memory.c:1170-1194).
