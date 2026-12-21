# Bug-Class Checklist: X44-0049

Chunk: `X44-0049` (tree `r44`, class `G`, 67 functions, 1218 lines):
- `xen/arch/x86/hvm/svm/svm.h:1-108`
- `xen/arch/x86/hvm/svm/vmcb.c:1-479`
- `xen/arch/x86/hvm/svm/vmcb.h:1-631`

## a. Sizes, counts, and indices from a guest
- Checked `svm.h:24-37` (`svm_vmload_pa`, `svm_vmsave_pa`, `svm_invlpga`): no size, count, or index arithmetic; `paddr_t` arguments under Qubes defaults are Xen-allocated 4KB VMCB addresses (`svm->vmcb_pa` or `per_cpu(host_vmcb, cpu)`).
- Checked `vmcb.c:26-191` (`alloc_vmcb`, `construct_vmcb`): `alloc_vmcb` allocates one 4KB xenheap page and zeroes it via `clear_page(vmcb)`. `construct_vmcb` allocates `MSRPM_SIZE` (`8 * 1024`, order 1, 4KB-aligned) and points `_iopm_base_pa` at `v->domain->arch.hvm.io_bitmap` (`HVM_IOBITMAP_SIZE = 3 * PAGE_SIZE = 12 KB = IOPM_SIZE`, page-aligned in `.bss.page_aligned` at `xen/arch/x86/hvm/hvm.c:88-90`).
- Checked `vmcb.c:323-397` (`svm_vmcb_isvalid`): shift `cr3 >> v->domain->arch.cpuid->extd.maxphysaddr` (`vmcb.c:353`) uses domain CPU policy `maxphysaddr` (bounded to architectural physical address width <= 52); function is only called from nested SVM (`nestedsvm.c:576,583`), off by default.
- Checked `vmcb.h:406-557` (`struct vmcb_struct`) and `vmcb.c:437-469` (`build_assertions`): verified every field offset and union size against AMD APM Vol 2 Appendix B and `sizeof(struct vmcb_struct) == PAGE_SIZE`.
- Leads produced: none.

## b. Guest-controlled array indices without array_index_nospec() or evaluate_nospec()
- Checked all three files (`svm.h`, `vmcb.c`, `vmcb.h`) for array accesses. The only array definitions in the chunk are padding/struct fields inside `struct vmcb_struct` (`res01[9]`, `res07[3]`, `res08[2]`, `guest_ins[15]`, `res10a[8]`, `res10b[3]`, `res10c[91]`, `sreg[6]`, `res10[5]`, `res11[3]`, `res13[14]`, `res14[11]`, `res16[4]`, `res17[9]`, `res18[291]`), none of which are indexed in this chunk.
- Leads produced: none.

## c. Guest memory read twice (double fetch) / copy_from_guest / copy_to_guest / guest_handle_okay
- Checked all three files for guest copy helpers (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`): none exist in this chunk.
- Checked `vmcb.c:323-397` (`svm_vmcb_isvalid`): when called on `ns_vmcb` (`nestedsvm.c:576`, a direct mapping of L1 guest memory via `hvm_map_guest_frame_rw`), `vmcb_get_dr6`, `vmcb_get_dr7`, and `vmcb_get_general2_intercepts` are read twice (once in the condition and once inside `PRINTF` diagnostic output), and `cs.l`/`cs.db`/`event_inj.resvd1` are read directly. However, `nsvm_vmcb_prepare4vmrun` immediately validates the Xen-private `n2vmcb` copy at `nestedsvm.c:583`, and nested SVM is disabled under Qubes defaults (`hvm.c:969`).
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, and use after free
- Checked `svm_create_vmcb` (`vmcb.c:193-218`) and `svm_destroy_vmcb` (`vmcb.c:220-238`): invoked only during vCPU creation (`svm_vcpu_initialise`) and destruction (`svm_vcpu_destroy` via `arch_vcpu_destroy` in RCU-deferred `complete_domain_destroy` at `xen/common/domain.c:1503`, or `hvm_vcpu_initialise` error unwind).
- Checked `vmcb_dump` (`vmcb.c:399-430`): holds `rcu_read_lock(&domlist_read_lock)` across `for_each_domain` / `for_each_vcpu`, skips `!is_hvm_domain(d)` and `!v->is_initialised`, protecting `v->arch.hvm.svm.vmcb` against concurrent `complete_domain_destroy` reclamation.
- Checked `svm_vmcb_dump` (`vmcb.c:246-321`): line 254 compares `vmcb == curr->arch.hvm.svm.vmcb` and calls `svm_sync_vmcb(curr, vmcb_in_sync)` without first checking `is_hvm_vcpu(curr)`. Because `struct arch_vcpu` places `struct pv_vcpu pv` and `struct hvm_vcpu hvm` in an anonymous union (`xen/arch/x86/include/asm/domain.h:634-637`), invoking `svm_vmcb_dump` via `vmcb_dump` while a PV vCPU (dom0 or a PV stub domain) is `current` reads an inactive union member (and if matched, calls `svm_sync_vmcb` on a PV vCPU).
- Leads produced: `X44-0049-02`.

## e. Reference counts and resource leaks / underflows
- Checked `alloc_vmcb` (`vmcb.c:26-39`), `free_vmcb` (`vmcb.c:41-44`), `construct_vmcb` (`vmcb.c:88-90`), `svm_create_vmcb` (`vmcb.c:199-214`), and `svm_destroy_vmcb` (`vmcb.c:225-237`): VMCB page and MSRPM allocation/free pairs are balanced on both normal teardown and error paths; pointers are cleared to `NULL` after free.
- Checked `vmcb_dump` (`vmcb.c:406,427`): `rcu_read_lock(&domlist_read_lock)` is balanced with `rcu_read_unlock(&domlist_read_lock)` with no early returns.
- Checked `svm.h` callers (`svm.c:2188-2189`, `2223-2224`): `get_page_from_gfn` in `nsvm_get_nvmcb_page` is balanced with `put_page(page)`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `construct_vmcb` (`vmcb.c:47-191`): the only failure exit is `return -ENOMEM` at line 90 when `svm->msrpm` allocation fails, before any guest CR/EFER/paging state updates occur.
- Checked `svm_create_vmcb` (`vmcb.c:208-214`): on `construct_vmcb` failure, frees `nv->nv_n1vmcx` and resets both `nv->nv_n1vmcx = NULL` and `svm->vmcb = NULL`, leaving subsequent `svm_destroy_vmcb` safe and idempotent.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all three files: no hypercall entry points or unbounded guest-driven loops exist in this chunk.
- Checked `vmcb_dump` (`vmcb.c:423`): calls `process_pending_softirqs()` after dumping each vCPU to avoid watchdog/softirq starvation during dom0 debug dumps.
- Leads produced: none.

## h. ASSERT(), BUG(), BUG_ON(), domain_crash(), and panic() paths
- Checked all three files for `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, and `panic`: none appear in `svm.h`, `vmcb.c`, or `vmcb.h` (only compile-time `BUILD_BUG_ON` statements inside `build_assertions` at `vmcb.c:442-468`).
- Checked callers: `svm_vmexit_handler` (`svm.c:2619-2620`) calls `svm_vmcb_dump` followed by `domain_crash(v->domain)` on `VMEXIT_INVALID` (affects only the faulting guest domain).
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked `alloc_vmcb` (`vmcb.c:37`): zeroes the entire 4KB VMCB page with `clear_page(vmcb)`.
- Checked `construct_vmcb` (`vmcb.c:91`): initializes the entire 8KB MSR permission bitmap to `0xff` (all MSRs intercepted) via `memset(svm->msrpm, 0xff, MSRPM_SIZE)`.
- Checked `vmcb.h`: no structures are copied out to guest memory in this chunk.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- Checked `svm.h`: `svm_vmload_pa` is used not only by HVM/PVH guests (`svm_sync_vmcb`, `svm_ctxt_switch_from`) but also by PV64 guests including dom0 and PV64 stub domains (`svm_load_segs` in `svm.c:1503` called from `arch/x86/domain.c:1829`).
- Checked `vmcb.c:52-75` (`construct_vmcb`): initializes VMCB intercept vectors governing every HVM and PVH guest. `_general3_intercepts` (offset `0x14`) only sets bit 5 (`GENERAL3_INTERCEPT_BUS_LOCK`), leaving bits 0 (`INVLPGB`), 1 (`INVLPGB_ILLEGAL`), 3 (`MCOMMIT`), and 4 (`TLBSYNC`) clear (`vmcb.h:66-69` does not define them either). Because Xen allocates SVM ASIDs per physical CPU (`xen/arch/x86/hvm/asid.c:49`, starting at 1 on every pCPU, or fixed to 1 on every pCPU when ASIDs are disabled at `svm/asid.c:41`), an HVM or PVH guest kernel running on AMD Zen 3+ CPUs can execute unintercepted `INVLPGB` and `TLBSYNC` instructions that broadcast hardware TLB invalidations using its local `vmcb->_asid`, affecting unrelated HVM/PVH vCPUs sharing the same numeric ASID on other physical CPUs and generating unthrottled host-wide fabric broadcasts.
- Also noted in `construct_vmcb`:
  - `GENERAL1_INTERCEPT_RDPMC` (bit 15) is left clear (matching VMX `CPU_BASED_RDPMC_EXITING` in `vmx/vmcs.c`); under Qubes defaults (`vpmu` off and NMI `watchdog` off), host AMD performance counters are disabled (`EVNTSEL == 0`).
  - `vmcb.c:111` (`if ( v->domain->arch.vtsc && !cpu_has_tsc_ratio )`) would omit `RDTSC`/`RDTSCP` intercepts if dom0 configured `vtsc=1` before vCPU creation on a CPU with TSC ratio (non-default dom0-configured `tsc_mode=always_emulate`, not guest-triggerable).
- Checked `vmcb.c:254` (`svm_vmcb_dump`): PV vs HVM `current` union confusion when called from `vmcb_dump`.
- Checked all 53 `vmcb_get_*` / `vmcb_set_*` accessors in `vmcb.h:591-624`: verified each setter clears the exact VMCB clean bit specified by AMD APM Vol 2 Table 15-3 (`intercepts`, `iopm`, `asid`, `tpr`, `np`, `cr`, `dr`, `seg`, `cr2`, `lbr`).
- Leads produced: `X44-0049-01`, `X44-0049-02`.

## k. XSM checks
- Checked all three files: no hypercall entry points or privileged operations are directly exposed here. The only privileged callback is debug keyhandler `vmcb_dump` (`vmcb.c:399-430`), which is gated upstream by `XEN_SYSCTL_debug_keys` XSM/dom0 checks or physical serial console input.
- Leads produced: none.

## l. Chunk's own XSA history
- Checked `xsa-history.tsv`: lists `XSA-267` (`488efc29e4e9`) on `xen/arch/x86/hvm/svm/vmcb.c` (no XSAs listed on `svm.h` or `vmcb.h`).
- Inspected commit `488efc29e4e9` in upstream Xen: it modified `construct_vmcb()` so `#NM` (`TRAP_no_device`) was not intercepted when `v->arch.fully_eager_fpu` was enabled, preventing stale `CR0.TS` from causing `#NM` inside Xen. Later commit `3356d685db` (`x86/svm: Remove lazy FPU support`) removed lazy FPU entirely; `vmcb.c:144` now unconditionally sets `vmcb->_exception_intercepts = HVM_TRAP_MASK;` (`#DB | #AC | #MC`, no `#NM`). Checked all `_exception_intercepts` writes in `svm.c` (`svm.c:558,945`) and confirmed `#NM` is no longer intercepted for eager FPU.
- Leads produced: none.
