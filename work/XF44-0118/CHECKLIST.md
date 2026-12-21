# Bug-Class Checklist — X44-0118 (`xen/arch/x86/mm/hap/nested_hap.c:1-249`)

Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main`). All four functions (`nestedp2m_write_p2m_entry_post`, `nestedhap_fix_p2m`, `nestedhap_walk_L0_p2m`, `nestedhvm_hap_nested_page_fault`) are compiled (`built=yes`) into `arch/x86/mm/hap/nested_hap.o`, and all are gated on `nestedhvm_enabled(d)` (`d->options & XEN_DOMCTL_CDF_nested_virt`, off by default in Qubes OS).

## a. Sizes, counts and indices from a guest
- Checked `nestedhap_fix_p2m` (`nested_hap.c:88-90`): `mask = ~((1UL << page_order) - 1); gfn = (L2_gpa >> PAGE_SHIFT) & mask; mfn = _mfn((L0_gpa >> PAGE_SHIFT) & mask);`. Verified `page_order_20 = min(page_order_21, page_order_10)` (`nested_hap.c:201`). `page_order_21` comes from `nept_translate_l2ga()` (`nested_ept.c:231,237,242`, values 0, 9, 18) or `hap_p2m_ga_to_gfn()`/`guest_walk_to_page_order()` (`guest_pt.h:379-391`, values 0, 9, 10, 18) or `hap_p2m_ga_to_gfn_real_mode()` (`hap.c:857`, value 0). `page_order_10` comes from `ept_get_entry()` (`p2m-ept.c:1113`, values 0, 9, 18 for present RAM/MMIO leaf) or `p2m_pt_get_entry()` (`p2m-pt.c:828,870,908`, values 0, 9, 18 for present leaf). Thus `page_order_20` is bounded to `{0, 9, 10, 18}` and `1UL << page_order` cannot shift out of bounds on x86_64.
- Checked `page_order == 10` (2-level 4 MiB L1 superpage on 1 GiB L0 superpage): `p2m_set_entry()` (`p2m.c:426-450`) decomposes `todo = 1UL << 10` into two 2 MiB (`PAGE_ORDER_2M`) entries.
- Checked `L2_gpa` width: `ept_set_entry()` (`p2m-ept.c:824`) validates `((u64)gfn >> ((ept->wl + 1) * EPT_TABLE_ORDER))` and returns `-EINVAL`, which crashes only `p2m->domain` at `nested_hap.c:99`; `p2m_pt_set_entry()` -> `p2m_next_level()` -> `p2m_find_entry()` (`p2m-pt.c:175`) checks `index >= max` and returns `-ENOENT`, likewise handled at `nested_hap.c:94-100`.
- Checked `nestedhap_walk_L0_p2m` (`nested_hap.c:115,137,139`): `L1_gpa >> PAGE_SHIFT` matches `gaddr_to_gfn(L1_gpa)` for `p2m_put_gfn`, and `mfn_to_maddr(mfn) + (L1_gpa & ~PAGE_MASK)` preserves the page offset cleanly without overflow for valid MFNs.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every line of `nested_hap.c:1-249`: no array indexing occurs anywhere in this file. The `switch (p2ma_10)` at `nested_hap.c:206-224` operates on an internal `p2m_access_t` value read from the L0 host p2m (not guest-supplied), and `p2ma_21` (bits 0..2 from L1 EPT) is only combined via bitwise AND at `nested_hap.c:226`.
- Leads produced: none.

## c. Guest memory double-fetch / copy_from_guest / copy_to_guest
- Checked all four functions in `nested_hap.c:1-249`: none call `copy_from_guest`, `copy_to_guest`, `__copy_*`, or dereference guest handles. Guest L1 EPT/NPT tables are read inside `nhvm_hap_walk_L1_p2m()` (outside this chunk, in `nested_ept.c` / `guest_walk.c`), which returns a snapshot `L1_gpa`, `page_order_21`, and `p2ma_21`.
- Leads produced: none.

## d. Locking, lock ordering, RCU, races with vCPU or domain teardown, UAF
- Checked `nestedp2m_write_p2m_entry_post` (`nested_hap.c:62-66`): invoked from `write_p2m_entry()` (`p2m-pt.c:144`) while `paging_lock(d)` (order 64) and `p2m_lock(nested_p2m)` (order 16) are held; `guest_flush_tlb_mask()` sends flush IPIs to `p2m->dirty_cpumask` without taking mm locks.
- Checked `nestedhap_fix_p2m` (`nested_hap.c:72-101`): asserts `p2m_locked_by_me(p2m)` (`nested_hap.c:82`), called from `nestedhvm_hap_nested_page_fault()` (`nested_hap.c:229-232`) between `p2m_get_nestedp2m_locked(v)` and `p2m_unlock(nested_p2m)`.
- Checked `nestedhap_walk_L0_p2m` (`nested_hap.c:115,139`) together with `nestedhvm_hap_nested_page_fault` (`nested_hap.c:180-232`): `nestedhap_walk_L0_p2m()` acquires the host p2m lock via `get_gfn_type_access()` (`nested_hap.c:115`) and releases it via `p2m_put_gfn()` (`nested_hap.c:139`) before returning `L0_gpa`, `p2mt_10`, `p2ma_10`, and `page_order_10` to `nestedhvm_hap_nested_page_fault()`. Between `nested_hap.c:139` and `p2m_get_nestedp2m_locked(v)` (`nested_hap.c:229`), no lock or page reference protects the looked-up MFN or host p2m entry. Another vCPU of the same L1 domain can execute `XENMEM_decrease_reservation` (`guest_remove_page()`, `memory.c:429-557`) or `XENMEM_remove_from_physmap` on `L1_gpa`, removing the host p2m entry, flushing nested p2ms (`p2m_flush_nestedp2m()`), and freeing the page (`put_page_alloc_ref()` + `put_page()`) back to the Xen heap/other domains while vCPU 0 still holds the stale `L0_gpa` on stack and then installs it into `nested_p2m` via `nestedhap_fix_p2m()` (`nested_hap.c:230`).
- Leads produced: `X44-0118-01`.

## e. Reference counts (`get_page`/`put_page`, domain refs, grant counts)
- Checked all four functions in `nested_hap.c:1-249`: none take or drop page or domain references.
- Checked interaction with page refcounts in `nestedhap_walk_L0_p2m` + `nestedhvm_hap_nested_page_fault`: no `get_page()` is taken on the MFN returned by `get_gfn_type_access()` before `p2m_put_gfn()`, and `nested_p2m` entries do not take page references (`p2m_entry_modify()` in `asm/p2m.h:1045-1117`). This directly compounds the host-p2m unlock race in item (d) (`X44-0118-01`), because the freed page's refcount drops to 0 and it can be reallocated to Xen or another domain while `nestedhap_fix_p2m()` installs a writable mapping to it.
- Checked `p2m_ioreq_server` accounting: `nestedhap_walk_L0_p2m()` (`nested_hap.c:129`) allows `p2m_ioreq_server` (since `P2M_RAM_TYPES` includes `p2m_ioreq_server` at `asm/p2m.h:88`), causing `nestedhap_fix_p2m()` -> `p2m_entry_modify()` (`asm/p2m.h:1062`) to increment `nested_p2m->ioreq.entry_count`, which `p2m_flush_table_locked()` (`p2m.c:1384-1426`) never resets (though `p2m_set_ioreq_server` checks `hostp2m->ioreq.entry_count`, not `nested_p2m`). More importantly, `nested_p2m->ioreq.flags` is always `0` (`p2m-basic.c:53`, `p2m.c:178`), so installing `p2m_ioreq_server` into `nested_p2m` sets the EPT/NPT entry writable (`p2m-ept.c:100`, `p2m-pt.c:76`), bypassing `XEN_DMOP_IOREQ_MEM_ACCESS_WRITE` write-trapping.
- Leads produced: `X44-0118-01`, `X44-0118-02`.

## f. Error paths leaving state half-updated
- Checked `nestedhap_fix_p2m` (`nested_hap.c:92-100`): if `p2m_set_entry()` fails, `domain_crash(p2m->domain)` is called; caller `nestedhvm_hap_nested_page_fault()` unconditionally calls `p2m_unlock(nested_p2m)` at line 232.
- Checked `nestedhap_walk_L0_p2m` (`nested_hap.c:115-140`): every exit path goes through `out:` (`p2m_put_gfn(p2m, gaddr_to_gfn(L1_gpa))`), so the host p2m gfn lock is never leaked.
- Checked `nestedhap_walk_L0_p2m` (`nested_hap.c:118-137`) handling of special L0 p2m types:
  - `p2m_mmio_direct` jumps directly to `direct_mmio_out` (`nested_hap.c:119-120`) without checking `npfec.write_access` against `mmio_ro_ranges` (unlike L1 `hvm_hap_nested_page_fault()` at `hvm.c:1999-2000`), and without checking `mfn_eq(mfn, INVALID_MFN)` (though `p2m_mmio_direct` is normally installed with a valid MMIO MFN). On an L2 write fault to a read-only direct MMIO page (e.g., MSI-X table in `mmio_ro_ranges`), `nestedhap_fix_p2m()` installs a read-only nested EPT/NPT entry and returns `NESTEDHVM_PAGEFAULT_DONE` (`rc = 1`), re-executing the L2 write instruction in an infinite VM-exit loop instead of handing off to MMIO emulation / discarding the write.
  - `p2m_ioreq_server` passes lines 126-133 because `p2m_is_readonly(p2m_ioreq_server)` is false and `p2m_is_ram(p2m_ioreq_server)` is true (`asm/p2m.h:88`), returning `NESTEDHVM_PAGEFAULT_DONE` instead of `NESTEDHVM_PAGEFAULT_L0_ERROR` / `NESTEDHVM_PAGEFAULT_MMIO`. Because `nested_p2m->ioreq.flags` is always `0` (`p2m_set_ioreq_server` only updates `hostp2m`), `nestedhap_fix_p2m()` maps the page writable in `nested_p2m`, allowing L2 writes to bypass the ioreq server write-interception trap.
- Checked `nestedhvm_hap_nested_page_fault` (`nested_hap.c:219-223`): in the `default:` arm of `switch (p2ma_10)`, `p2ma_10 = p2m_access_n;` executes *before* `gdprintk(XENLOG_ERR, "Unhandled p2m access type:%d\n", p2ma_10);`, so the diagnostic always logs `0` instead of the unhandled value.
- Leads produced: `X44-0118-02`, `X44-0118-03`.

## g. Hypercall continuations and preemption
- Checked all four functions in `nested_hap.c:1-249`: none are hypercall handlers and none contain loops. `p2m_set_entry()` called from `nestedhap_fix_p2m()` loops at most `1UL << 10` divided by `PAGE_ORDER_2M` (2 iterations) or `1UL << page_order` when `hap_has_2mb`/`hap_has_1gb` is false (bounded to 512 iterations on 2 MiB if 2 MiB HAP is absent, though `p2m_get_entry` only returns `page_order_10 > 0` if a superpage already exists in host p2m).
- Checked the `mmio_ro_ranges` write-fault livelock in `nestedhap_walk_L0_p2m()` (noted under item f / `X44-0118-02`): each VM-exit returns to guest mode and re-enters, so Xen preemption/scheduling still runs between VM-exits, hanging only the vCPU (guest DoS, not host hang).
- Leads produced: none (beyond `X44-0118-02` vCPU spin).

## h. Checks existing only as `ASSERT()`, and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Checked all `ASSERT()` and `BUG()` statements in `nested_hap.c`:
  - `nested_hap.c:80-82`: `ASSERT(p2m); ASSERT(p2m->set_entry); ASSERT(p2m_locked_by_me(p2m));` — all invariants guaranteed by `p2m_get_nestedp2m_locked(v)` (`p2m.c:1507-1569`).
  - `nested_hap.c:99`: `domain_crash(p2m->domain)` on `p2m_set_entry()` failure — crashes only the faulting domain, not the host.
  - `nested_hap.c:175`: `BUG()` in `switch (rv)` after `nhvm_hap_walk_L1_p2m()` — verified both `nvmx_hap_walk_L1_p2m()` (`vvmx.c:2341-2382`) and `nsvm_hap_walk_L1_p2m()` (`nestedsvm.c:1119-1142`) return only `NESTEDHVM_PAGEFAULT_{DONE,INJECT,RETRY}`, all handled.
  - `nested_hap.c:197`: `BUG()` in `switch (rv)` after `nestedhap_walk_L0_p2m()` — verified `nestedhap_walk_L0_p2m()` (`nested_hap.c:107-141`) returns only `NESTEDHVM_PAGEFAULT_{DIRECT_MMIO,MMIO,L0_ERROR,DONE}`, all handled.
  - `nested_hap.c:203`: `ASSERT(p2ma_10 <= p2m_access_n2rwx);` — **STALE / BROKEN ASSERTION**. Commit `ff10aa9d8f` ("x86: Add Support for Paging-Write Feature", Jan 2025) added `p2m_access_r_pw = 10` after `p2m_access_n2rwx = 9` in `xen/include/xen/mem_access.h:59-63`, and added `case p2m_access_r_pw:` at `nested_hap.c:216-218`, but failed to update `ASSERT(p2ma_10 <= p2m_access_n2rwx)` at line 203. In debug builds (not Qubes release builds, where `ASSERT` is compiled out), any L2 fault on an L0 page with `XENMEM_access_r_pw` panics Xen at line 203 before reaching `case p2m_access_r_pw:` at line 216.
- Leads produced: `X44-0118-03`.

## i. Data copied to a guest that was not fully initialised
- Checked all four functions in `nested_hap.c:1-249`: none copy data to guest memory or populate guest-visible structures.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs' state
- Checked domain/guest types: `nested_hap.c` is HAP-only (HVM/PVH with `XEN_DOMCTL_CDF_nested_virt`; PV domains never have `nestedhvm_enabled(d)` true). No 32-bit compat hypercall translation exists here.
- Checked `L2_gpa` / `L1_gpa` 32-bit vs 64-bit guest paging: `paddr_t` is 64-bit; 2-level 4 MiB superpages (`page_order_21 == 10`) are handled by `p2m_set_entry()`.
- Checked other vCPUs' state: multi-vCPU concurrency in the same L1 domain enables the TOCTOU race in `X44-0118-01` (vCPU 1 removes/frees an L1 GFN via `XENMEM_decrease_reservation` while vCPU 0 is between `nested_hap.c:139` and `nested_hap.c:229`). Also verified `nestedp2m_write_p2m_entry_post()` flushes `p2m->dirty_cpumask` across all PCPUs running vCPUs sharing that `nested_p2m`.
- Leads produced: `X44-0118-01`.

## k. XSM checks for stub domain / driver domain
- Checked all paths reaching `nested_hap.c`: `nested_hap.c` has no hypercall or domctl entry points. Enabling nested virtualization (`XEN_DOMCTL_CDF_nested_virt`) requires `XEN_DOMCTL_createdomain` (`domain_create()`), which is dom0-only (`XSM_PRIV` under dummy XSM); `HVM_PARAM_NESTEDHVM` is deprecated and unconditionally rejected with `-EINVAL` (`hvm.c:4166,4442`).
- Checked stub domain reachability: under Qubes defaults, stub domains (`XSM_DM_PRIV` on their target) can invoke `XENMEM_access_op` (which also requires an active `vm_event_monitor` ring, `common/mem_access.c:55`) and `XEN_DMOP_map_mem_type_to_ioreq_server` / `XEN_DMOP_set_mem_type` (`p2m_ioreq_server`) on their target HVM domain. Neither enables nested virtualization on the target, so `nested_hap.c` remains unreachable under Qubes defaults; if dom0 explicitly enabled `nested_hvm` on an HVM domain with a stub domain using `p2m_ioreq_server` or `XENMEM_access_r_pw`, `X44-0118-02` and `X44-0118-03` would interact with those stub-domain-configured types.
- Leads produced: none (XSM itself is intact; stub-domain interactions are noted in `X44-0118-02` and `X44-0118-03`).

## l. Chunk's own XSA history
- Checked `xsa-history.tsv`: `xen/arch/x86/mm/hap/nested_hap.c` has no prior XSA entries (`-`).
- Checked neighboring `xen/arch/x86/mm/hap/` XSA history: `nested_ept.c` and `guest_walk.c` were touched by `XSA-173` (commit `4c5d78a10dc8`, guest pagewalk reserved bits / synthetic PFEC aliasing); `hap.c` was touched by `XSA-77, XSA-97, XSA-173, XSA-248, XSA-397, XSA-409, XSA-410, XSA-438`. Checked whether `nested_hap.c` suffers from similar return-code aliasing or superpage/p2m-entry mishandling: return codes of `nhvm_hap_walk_L1_p2m()` and `nestedhap_walk_L0_p2m()` use distinct `NESTEDHVM_PAGEFAULT_*` constants checked by explicit switches (`nested_hap.c:167-199`), while `p2m_type_t` filtering in `nestedhap_walk_L0_p2m()` mishandles `p2m_ioreq_server` and read-only `p2m_mmio_direct` (`X44-0118-02`).
- Leads produced: `X44-0118-02`.
