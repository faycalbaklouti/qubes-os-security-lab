# Bug-Class Checklist — Chunk X44-0044 (`r44` `xen/arch/x86/hvm/svm/nestedsvm.c:1-1492`)

Whole-chunk pass over all 30 functions in `xen/arch/x86/hvm/svm/nestedsvm.c:1-1492` (`r44`, Xen 4.22.0 + Qubes queue).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `nestedsvm_vmcb_map` (lines 22-52): `paddr_to_pfn(vmcbaddr)` unsigned shift of `uint64_t` guest `regs->rax`; unaligned low 12 bits are truncated by `paddr_to_pfn` while stored raw in `nv->nv_vvmcxaddr`.
- Checked `nsvm_vmrun_permissionmap` (lines 274-324): constant `MSRPM_SIZE` (`8 * 1024`) copy and loop bound `MSRPM_SIZE / BYTES_PER_LONG` (`1024`); `svm->ns_iomap_pa >> PAGE_SHIFT` and constant bit offsets `0x80` and `0xed` within a 4096-byte page.
- Checked `nsvm_vmcb_guest_intercepts_msr` (lines 776-801): `uint32_t msr` constrained by `svm_msrbit()` (`svm.c:218`) to three 8192-MSR windows and masked with `msr &= 0x1fff` so `msr * 2 + 1 <= 16383` bits (< 2048 bytes).
- Checked `nsvm_vmcb_guest_intercepts_ioio` (lines 804-848): `uint16_t port` (0..65535) split across two 32768-bit pages, `size` in `{1, 2, 4}`, `gfn = iopm_pa >> PAGE_SHIFT` (52-bit max, `++gfn` cannot overflow 64-bit `unsigned long`), `port` wraps from `8 * PAGE_SIZE` back to `0`.
- Checked `nsvm_vmcb_guest_intercepts_exitcode` (lines 851-933), `nsvm_vmcb_guest_intercepts_event` (lines 935-940), and `nsvm_vcpu_vmexit_event` (lines 760-768):
  - `nsvm_vmcb_guest_intercepts_exitcode` covers `VMEXIT_CR0..15`, `VMEXIT_DR0..7` (omitting `DR8..15`), `VMEXIT_EXCEPTION_DE..XF` (0..19, omitting exceptions 20..31 including `VMEXIT_EXCEPTION_CP = 85`), `VMEXIT_INTR..SHUTDOWN`, and `VMEXIT_VMRUN..XSETBV` (128..141, omitting `VMEXIT_RDPRU = 142` which Xen unconditionally enables in `vmcb.c:67`, and general2 bits 15..31 such as EFER/CR write traps 143..159 that L1 can set via `ns_vmcb->_general2_intercepts`).
  - `nsvm_vmcb_guest_intercepts_event` and `nsvm_vcpu_vmexit_event` add an unbounded `vector` (`0..255`, supplied without validation by a stub domain via `XEN_DMOP_inject_event` at `dm.c:302,523` -> `hvm.c:545`, or via FEP/vm_event `X86_ET_SW_INT`) to `VMEXIT_EXCEPTION_DE` (`64`), missing both an upper bound (`< 20` / `< 32`) and an `X86_ET_HW_EXC` type check.
- Checked `nsvm_hap_walk_L1_p2m` (lines 1119-1142): `*L1_gpa = (gfn << PAGE_SHIFT) + (L2_gpa & ~PAGE_MASK)` using `gfn` from `paging_ga_to_gfn_cr3`.
- Leads produced: `X44-0044R-02`, `X44-0044R-03`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array and bitmap indexing in the chunk:
  - `nsvm_vmrun_permissionmap` (line 318): `i` is a constant-bounded loop counter `0..1023`.
  - `nsvm_vmcb_guest_intercepts_msr` (lines 792, 795): `msr &= 0x1fff` statically bounds the bit index within the 2KB sub-bitmap returned by `svm_msrbit`.
  - `nsvm_vmcb_guest_intercepts_ioio` (lines 816-833): `port` (`uint16_t`) is range-checked by a `switch` before `test_bit(port, io_bitmap)` without `array_index_nospec()` or bitmasking (`& (8 * PAGE_SIZE - 1)`), though no other SVM file in `xen/arch/x86/hvm/svm/` uses `array_index_nospec()` or `evaluate_nospec()` for bitmap lookups.
- Leads produced: none.

## c. Guest memory read twice (double fetch), or used after a check without a private copy; `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- No PV guest handles (`copy_from_guest` / `copy_to_guest` / `guest_handle_okay`) are used in this file.
- Checked `nsvm_vmrun_permissionmap` (lines 289-309): copies guest MSRPM once via `hvm_copy_from_guest_phys()` into Xen buffer `svm->ns_cached_msrpm`, and reads `ns_vmcb->_iopm_base_pa` once into `svm->ns_iomap_pa`.
- Checked all accesses to live guest-mapped `ns_vmcb = nv->nv_vvmcx` (writable global mapping of guest RAM created by `hvm_map_guest_frame_rw(..., 1, ...)`):
  - `nsvm_vmcb_prepare4vmrun` (lines 342-597): operates directly on live guest `ns_vmcb` without a private copy. Lines 464-465 double-fetch `ns_vmcb->_efer` (`v->arch.hvm.guest_efer = ns_vmcb->_efer; rc = hvm_set_efer(ns_vmcb->_efer);`), allowing a concurrent guest vCPU clearing `EFER_SVME` between the two reads to trigger `hvm_set_efer` -> `nestedhvm_vcpu_reset` -> `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` mid-function. Also double-fetches `_*_intercepts` (lines 363-369 vs 388-397, ignoring `clean.intercepts` on the second read), `_cr4` (lines 472-473), `_cr0` (lines 480-481), `{rax,rip,rsp,rflags}` (lines 540-549 vs 591-594), and re-reads live `ns_vmcb` in `svm_vmcb_isvalid(ns_vmcb)` at line 575 after copying fields into `n2vmcb`.
  - `nsvm_vcpu_vmentry` (lines 622, 626): double-fetches `ns_vmcb->_asid` (at worst skips a guest ASID flush).
  - `nsvm_vcpu_vmexit_inject` (lines 731-734): double-fetches `ns_vmcb->event_inj` while copying guest data back into `ns_vmcb->exit_int_info`.
  - `nsvm_vmcb_guest_intercepts_exitcode` (lines 916, 925): reads `ns_vmcb->exitinfo1` from guest-writable `ns_vmcb` after `svm.c:2564` wrote hardware `vmcb->exitinfo1` into it (affects only L1/L2 intercept routing).
- Leads produced: `X44-0044R-04`.

## d. Locking, RCU, races with vCPU or domain teardown, use-after-free
- Checked concurrency on `nv->nv_vvmcx`, `nv->nv_p2m`, `v->arch.hvm.svm.vmcb`, and teardown interactions across `nestedsvm_vmcb_map`, `nsvm_vcpu_destroy`, `nsvm_vcpu_reset`, `nsvm_vmcb_prepare4vmrun`, `nestedsvm_vmcb_set_nestedp2m`, and `nsvm_vcpu_switch`:
  - `nsvm_vmcb_prepare4vmrun` (lines 464-465): concurrent guest vCPU racing `ns_vmcb->_efer` causes `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` while `ns_vmcb` is still dereferenced starting at line 472 (use-after-unmap / UAF) and leaves `nv->nv_vvmcx == NULL` on return.
  - `nestedsvm_vmcb_map` (lines 26-49): unmaps and NULLs active `nv->nv_vvmcx` before mapping a new `vmcbaddr`; when invoked while `nv_guestmode == 1` (via L2 `VMLOAD`/`VMSAVE` -> `nsvm_get_nvmcb_page`), leaves `nv->nv_vvmcx == NULL` while in guestmode, causing NULL dereference on the next VMEXIT (`svm.c:2554`).
  - `nsvm_vcpu_reset` (lines 125-150): when invoked from `hvm_set_efer` (`hvm.c:2167`) by L2 clearing `EFER.SVME`, does not switch `v->arch.hvm.svm.vmcb` / `vmcb_pa` back to `nv_n1vmcx` / `nv_n1vmcx_pa`, leaving `v` in host mode running on `nv_n2vmcx` with a flushed nested p2m `_h_cr3`.
  - `nsvm_vcpu_switch` (lines 1401-1409) and `entry.S:44-53`: rechecks `nv->nv_p2m == NULL` under `cli` to close IPI races with `nestedhvm_flushtlb_ipi`.
  - `nsvm_vcpu_destroy` (lines 96-97, 115-120): restores `v->arch.hvm.svm.vmcb = nv->nv_n1vmcx` but leaves `v->arch.hvm.svm.vmcb_pa` pointing at freed `nv->nv_n2vmcx_pa`.
- Leads produced: `X44-0044R-01`, `X44-0044R-04`, `X44-0044R-05`, `X44-0044R-06`.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant maps)
- Checked every mapping and allocation in the chunk:
  - `nestedsvm_vmcb_map` (lines 29, 37, 44) and `nsvm_vcpu_destroy` (line 113): `hvm_map_guest_frame_rw(..., 1, ...)` takes a persistent `get_page(page, d)` reference and adds an `hvm_write_map` entry. On the `!writable` error path (line 44) and on remap (line 29), `hvm_unmap_guest_frame(..., 1)` drops it. On domain teardown, however, `svm_function_table` (`svm.c:2414-2422`) omits `.nhvm_domain_relinquish_resources`, so `nv->nv_vvmcx` is only unmapped in `nsvm_vcpu_destroy` (called from `complete_domain_destroy` after `d->refcnt == 0`), creating a circular page/domain reference deadlock that permanently leaks the zombie domain and all its remaining xenheap/domheap resources.
  - `nsvm_vcpu_initialise` (lines 61-82): xenheap allocations (`ns_cached_msrpm`, `ns_merged_msrpm`, `nv_n2vmcx`) are cleaned up via `nsvm_vcpu_destroy` on every OOM path.
  - `nsvm_vmrun_permissionmap` (lines 303-308): `hvm_map_guest_frame_ro(..., 0)` is paired with `hvm_unmap_guest_frame(..., 0)` before returning.
  - `nsvm_vmcb_guest_intercepts_ioio` (lines 830-842): every `hvm_map_guest_frame_ro(..., 0)` is paired with `hvm_unmap_guest_frame(..., 0)` on page boundary crossing and loop exit.
  - `nsvm_vcpu_hostrestore` (lines 243-245): `put_page` in shadow-on-shadow path is unreachable under Qubes (`# CONFIG_SHADOW_PAGING is not set`, and `start_nested_svm` requires HAP).
- Leads produced: `X44-0044R-01`.

## f. Error paths that leave state half-updated
- Checked `nestedsvm_vmcb_map` (lines 26-49): unmaps and zeroes `nv->nv_vvmcx` and `nv->nv_vvmcxaddr` before mapping the new `vmcbaddr`, destroying the active mapping on error.
- Checked `nsvm_vcpu_initialise` (lines 55-83): calls `nsvm_vcpu_destroy(v)` on error; `hvm_vcpu_initialise` jumps to `fail5` (not `fail6`).
- Checked `nsvm_vmcb_prepare4vmrun` (lines 464-485, 575-588): overwrites `v->arch.hvm.guest_efer`, `guest_cr[4]`, and `guest_cr[0]` before calling `hvm_set_*` and does not abort or revert when `hvm_set_*` fails.
- Checked `nsvm_vcpu_vmrun` (lines 659-708): on `NSVM_ERROR_VMENTRY` injects `#UD` into `n2vmcb` and returns `1` without updating `svm->ns_vmexit.exitcode`; caller `nsvm_vcpu_switch` (line 1394 `goto vmexit`) restores `n1vmcx` and clears `nv_vmswitch_in_progress`, confining the impact to a stale `exitcode` delivered to L1.
- Checked `nsvm_vcpu_reset` (lines 125-150): leaves `v->arch.hvm.svm.vmcb`/`vmcb_pa` pointing to `nv_n2vmcx`/`nv_n2vmcx_pa` when invoked from guestmode, and does not reset `ns_iomap_pa`, `ns_oiomap_pa`, or `ns_vmexit.exitcode`.
- Leads produced: `X44-0044R-04`, `X44-0044R-05`, `X44-0044R-06`.

## g. Hypercall continuations and preemption
- Checked all 30 functions: none are hypercall handlers and none perform unbounded work. The only loops in the chunk are fixed-bound: `nsvm_vmrun_permissionmap` (line 317, 1024 iterations) and `nsvm_vmcb_guest_intercepts_ioio` (line 830, at most 4 iterations).
- Leads produced: none.

## h. Checks that exist only as `ASSERT()`, and `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()` paths
- Audited every `ASSERT()` and `BUG()` in lines 1-1492:
  - `ASSERT(nv->nv_vvmcx != NULL)` (lines 353, 609, 674, 763, 1313) and `ASSERT(vvmcb != NULL)` (line 332): absent in release builds (`# CONFIG_DEBUG is not set`), leaving callers exposed to direct NULL dereferences when `nv->nv_vvmcx` is cleared by `X44-0044R-04` or `X44-0044R-05`.
  - `nsvm_vmcb_guest_intercepts_exitcode` line 904 `default: BUG();`: guest/stubdom-reachable host panic via `VMEXIT_RDPRU` (`0x8e`), L1-set general2 bits 15..31 (`0x8f..0x9f`), exceptions 20..31 (`VMEXIT_EXCEPTION_CP = 0x55`), `DR8..15` (`0x28..0x2f`, `0x38..0x3f`), and high event vectors passed from `nsvm_vmcb_guest_intercepts_event` (e.g., stubdom `XEN_DMOP_inject_event` vector `0x80` -> `0xC0`).
  - `nsvm_vmcb_guest_intercepts_ioio` line 826 `default: BUG();`: unreachable (`uint16_t port` 0..65535 exhaustively matched).
  - `nestedsvm_check_intercepts` line 1251 `BUG();`: unreachable (shadow-on-shadow NPF; `start_nested_svm` requires HAP and Qubes disables `CONFIG_SHADOW_PAGING`).
  - `nestedsvm_vcpu_vmexit` line 1329 `BUG();`: unreachable (`nestedsvm_vmexit_n2n1` never returns `NESTEDHVM_VMEXIT_HOST`).
  - `nestedsvm_vcpu_interrupt` line 1445 `BUG();`: unreachable (all 6 `enum hvm_intsrc` values are handled).
- Leads produced: `X44-0044R-02`, `X44-0044R-03`, `X44-0044R-04`, `X44-0044R-05`.

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked `nsvm_vmcb_prepare4vmexit` (lines 943-1108) and `nsvm_vcpu_vmexit_inject` (lines 711-758): write named fields from `n2vmcb` (zero-initialized at allocation by `alloc_vmcb()` -> `clear_page()` in `vmcb.c:37`) and `regs` into guest-mapped `ns_vmcb`. `struct segment_register` has no padding (16 bytes: `u16 sel, u16 attr, u32 limit, u64 base`). Host physical addresses (`_h_cr3`, `_iopm_base_pa`, `_msrpm_base_pa`) are explicitly excluded from writeback.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- Checked guest types: PV guests (including Qubes PV64 stub domains) do not execute SVM paths; both HVM and PVH guests share `svm_function_table` when running on AMD SVM.
- Checked 32-bit guest register width: `svm_vmexit_handler` sanitizes `regs` via `hvm_sanitize_regs_fields` (`svm.c:2516`) before dispatching `VMRUN`/`VMLOAD`/`VMSAVE`.
- Checked cross-vCPU shared memory state: other vCPUs of the same domain share write access to the live-mapped `ns_vmcb` page during `nsvm_vmcb_prepare4vmrun` (lines 464-465 double fetch).
- Leads produced: `X44-0044R-04`.

## k. XSM checks for stub domains or driver domains
- Checked XSM and domain creation gating: `nestedsvm.c` contains no hypercall or XSM hooks. `HVM_PARAM_NESTEDHVM` returns `-EINVAL` in `hvm.c:4166` and `hvm.c:4442`, so nested virtualization can only be enabled at domain creation via `XEN_DOMCTL_CDF_nested_virt`. Only `nsvm_vcpu_destroy`, `nsvm_vcpu_switch`, and `svm_vmexit_do_stgi` execute when `nestedhvm_enabled(d)` is false, and all three no-op or inject `#UD` when nested virtualization is disabled.
- Leads produced: none.

## l. Chunk XSA history
- Checked `xsa-history.tsv`: no historical XSAs are listed directly against `xen/arch/x86/hvm/svm/nestedsvm.c`.
- Cross-checked sibling `xen/arch/x86/hvm/vmx/vvmx.c` (XSA-75, XSA-156, XSA-173, XSA-278, XSA-304): VMX gained `.nhvm_domain_relinquish_resources = nvmx_domain_relinquish_resources` (`vvmx.c:193`, unmapping `nv_vvmcx` during domain relinquish to break circular page/domain refcounts), whereas SVM's `nsvm_vcpu_destroy` still unmaps `nv->nv_vvmcx` only in `complete_domain_destroy`.
- Leads produced: `X44-0044R-01`.
