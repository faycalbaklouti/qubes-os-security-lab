# Bug-Class Checklist — X44-0179

Chunk: `X44-0179` (`r44`, class `G`, 1475 lines, 53 functions across 8 x86 header files: `domain.h`, `endbr.h`, `flushtlb.h`, `fsgsbase.h`, `idt.h`, `invpcid.h`, `io.h`, `iocap.h`).

## Scope and Reachability Verification (`scope.tsv`)

- `xen/arch/x86/include/asm/domain.h`: `scope.tsv` lists class `G`. Verified: 6 of 7 inline functions (`alloc_vcpu_guest_context`, `free_vcpu_guest_context`, `pv_inject_hw_exception`, `pv_inject_DB`, `pv_inject_page_fault`, `pv_inject_sw_interrupt`) are reached by PV64 stub domains via `VCPUOP_initialise` and PV traps/emulation; `pv_inject_event` (726-729) is the `#ifndef CONFIG_PV` stub and is not compiled under Qubes `xen/.config` (`CONFIG_PV=y`).
- `xen/arch/x86/include/asm/endbr.h`: `scope.tsv` lists class `G`. Verified: `gen_endbr64` and `place_endbr64` are reached by HVM, PVH, and PV64 domains through x86 instruction emulation stub setup (`x86_emulate/private.h:698`, `pv/emul-priv-op.c:109`). `is_endbr64`, `gen_endbr64_poison`, and `place_endbr64_poison` are only compiled for boot-time `alternative.c` paths (`CONFIG_LIVEPATCH` is off), and `is_endbr64_poison` has no compiled callers.
- `xen/arch/x86/include/asm/flushtlb.h`: `scope.tsv` lists class `G`. Verified: all 7 inline functions are compiled and reached via page allocator frees/allocations, PV64 page type transitions, and TLB flushes (`page_alloc.c`, `memory.c`, `mm.c`, `flushtlb.c`, `domain_page.c`).
- `xen/arch/x86/include/asm/fsgsbase.h`: `scope.tsv` lists class `G`. Verified: all 12 inline functions are compiled and reached by PV64 stub domains (`domain.c`, `pv/domain.c`, `pv/emul-priv-op.c`, `pv/misc-hypercalls.c`) and/or HVM/PVH domains (`hvm/vmx/vmx.c:725,744,3474,3701`).
- `xen/arch/x86/include/asm/idt.h`: `scope.tsv` lists class `G`. Verified: `set_ist`, `enable_each_ist`, and `disable_each_ist` run on every AMD SVM HVM/PVH context switch (`hvm/svm/svm.c:879,908`). The `domain.c` compile-unit use listed in `scope.tsv` is `play_dead()` (`domain.c:121`, host CPU offline/suspend only), so `_write_gate_lower`, `_set_gate_lower`, and `_update_gate_addr_lower` are not guest-reachable (`CONFIG_KEXEC` is also off).
- `xen/arch/x86/include/asm/invpcid.h`: `scope.tsv` lists class `G`. Verified: 4 of 5 inline functions are compiled and reached via `flushtlb.c` on guest TLB flushes and PV64 PCID context switches; `invpcid_flush_single_context` has no callers in the tree.
- `xen/arch/x86/include/asm/io.h`: `scope.tsv` lists class `G`. Verified: `inb`, `inw`, `inl`, `outb`, `outw`, and `outl` are reached by HVM driver domains (`hvm/io.c:200-206,234-240`) and PV64 domains with permitted I/O ports (`pv/emul-priv-op.c:277-279,314,318,398-408`). Note that `hvm/svm/svm.c:1068,1071` (`acpi_c1e_quirk`, cited by `scope.tsv`) is only registered for `is_hardware_domain(d)` (`svm.c:1090`), and `inb_p`/`outb_p` are boot/platform/dom0-only.
- `xen/arch/x86/include/asm/iocap.h`: `scope.tsv` lists class `G`. Verified: both `ioports_permit_access` and `ioports_deny_access` are reachable by PV64 stub domains for their target HVM domain via `XEN_DOMCTL_ioport_mapping` (`arch/x86/domctl.c:712,751,776` with `XSM_DM_PRIV`).

## Bug-Class Audit

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `domain.h`: Checked `pv_inject_hw_exception(vector, errcode)`, `pv_inject_sw_interrupt(vector)`, `pv_inject_page_fault(errcode, cr2)`, and `pv_inject_DB(pending_dbg)` (`732-778`): `vector` is stored in `int16_t` and truncated to `uint8_t` in `pv_inject_event`; all callers pass hardware IDT `entry_vector` (`< 32`), constant `X86_EXC_*`, or `uint8_t` (`emul-priv-op.c:1450`, `traps.c:2344`). Checked `gdt_ldt_pt_idx(v)` / `pv_gdt_ptes(v)` / `pv_ldt_ptes(v)` (`526-531`): `v->vcpu_id` is bounded by `d->max_vcpus` and the `gdt_ldt_l1tab` array is sized to match. Checked `async_exception_state(t)` (`630`): `pv/iret.c:35-49` only indexes `1..VCPU_TRAP_LAST` (`2`). Checked `MAPHASH_HASHFN(pfn)` (`60`): masks with `MAPHASH_ENTRIES - 1` (`7`).
- `flushtlb.h`: Checked `tlbflush_current_time()` (`27-31`) and 32-bit `tlbflush_clock` wraparound (`0xffffffff -> 0`) together with `NEED_FLUSH()` (`56-71`) and caller `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`). When `tlbflush_clock` wraps to `0`, `tlbflush_current_time()` returns `0`, making `page->tlbflush_timestamp <= tlbflush_current_time()` evaluate false for every non-zero page timestamp freed prior to the wrap. Checked `FLUSH_ORDER(x)` (`115`): callers in `arch/x86/mm.c` and `flushtlb.h` only pass constants `0`, `PAGETABLE_ORDER` (`9`), and `2 * PAGETABLE_ORDER` (`18`), all well within `FLUSH_ORDER_MASK` (`0xff`).
- `invpcid.h`: Checked `invpcid()` (`8-21`) bitfield `pcid:12` and 32-bit `unsigned int type` passed to `%q[type]`; all callers pass compile-time constants `0..3` and constant `PCID_PV_*` values (`< 4096`).
- `io.h`: Checked `__IN` / `__OUT` port truncation (`unsigned short port`) and callers in `hvm/io.c:189,223` (`g2m_portio_find_and_lock` enforces `addr + size <= gport + nr`, and `domctl.c:704` enforces `fmp + np <= MAX_IOPORTS`) and `pv/emul-priv-op.c:273,309-318,420,451-455` (bounds checked against `ioports_access_permitted`).
- `iocap.h`: Checked `ioports_permit_access(d, s, e)` and `ioports_deny_access(d, s, e)` (`25-48`): `domctl.c:241,703-704` check wraparound, `np > 0`, and `<= MAX_IOPORTS` so `s <= e < 0x10000` always holds.
- Leads produced: `LEAD X44-0179-01`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in the 8 headers: `domain.h:39` (`d->vcpu[0]`, constant `0`), `domain.h:529` (`gdt_ldt_l1tab[gdt_ldt_pt_idx(v)]`, Xen-controlled `v->vcpu_id`), `domain.h:630` (`async_exception_state[(t)-1]`, Xen-controlled mask bits `1..2`), `idt.h:49-60` (`idt[X86_EXC_*]`, compile-time constants). No guest-controlled array indices exist in this chunk.
- Leads produced: none.

### c. Guest memory double-fetch, TOCTOU, and `copy_from_guest` / `copy_to_guest`
- Checked all 8 headers: none of the 53 inline functions or macros directly dereference guest handles or perform `copy_from_guest` / `copy_to_guest`. Checked callers of `alloc_vcpu_guest_context()` (`domain.c:2000`, `domctl.c:632-638`): each performs a single `copy_from_guest()` into the private `vmalloc` buffer before `arch_set_info_guest()`.
- Leads produced: none.

### d. Locking, RCU, teardown races, and use-after-free
- `domain.h:37-39` (`is_hvm_pv_evtchn_domain`): Checked callers `physdev.c:106` and `hvm/irq.c:319`. Noted that `hvm_set_callback_via()` (`hvm/irq.c:458`) allows leaving `HVMIRQ_callback_vector` while emuirq PIRQs remain mapped, causing recursive `spin_lock(&d->arch.hvm.irq_lock)` self-deadlock via `assert_gsi` -> `send_guest_pirq` -> `hvm_assert_evtchn_irq` -> `hvm_set_callback_irq_level`. The defect resides in `xen/arch/x86/hvm/irq.c:458` (outside this chunk) and is already recorded in the tracker under `work/XF44-0040/FINDINGS.md` (`LEAD X44-0040-03`), so it is not duplicated here.
- `flushtlb.h:27-31,33-49,56-88`: Checked `tlbflush_clock` synchronization between `pre_flush()` (`flushtlb.c:41-61`), `new_tlbflush_clock_period()` (`smp.c:297-309`), `page_set_tlbflush_timestamp()` (`flushtlb.h:33-49`, IRQ-bracketed per XSA-241), `tlbflush_filter()` / `NEED_FLUSH()`, and `accumulate_tlbflush()` (`mm.h:602-614`). During the `tlbflush_clock == 0` wrap window before `new_tlbflush_clock_period()` finishes flushing remote CPUs, `accumulate_tlbflush()` skips the TLB flush on reallocated pages, creating a cross-CPU stale-TLB use-after-free window (`LEAD X44-0179-01`).
- `iocap.h:25-48`: Checked `d->caps_lock` (`iocaps_double_lock(d, true)` in `domctl.c:248,717`) ordering against `rangeset->lock` and `p2m_lock` (`memory_type_changed` -> `p2m_memory_type_changed`). `caps_lock` is never taken inside `p2m_lock` or `rangeset->lock`, and IRQs remain enabled under `write_lock(&d->caps_lock)` so `xmalloc` and `flush_all` IPIs are safe.
- `fsgsbase.h:35-44,56-62`: Checked `swapgs` windows in `__rdgs_shadow` and `__wrgs_shadow`: Xen under IDT does not use Ring-0 GS base, and FRED paths are excluded by `!(cr4 & X86_CR4_FRED)`.
- `idt.h:39-61`: Checked `set_ist`/`enable_each_ist`/`disable_each_ist`: operate only on the current pCPU's own per-CPU IDT (`volatile` single-byte store) during context switch.
- Leads produced: `LEAD X44-0179-01`.

### e. Reference counts (page, domain, RCU, grant map counts)
- Checked `alloc_vcpu_guest_context()` / `free_vcpu_guest_context()` (`domain.h:706-714`) callers (`domain.c:1997-2010`, `domctl.c:627-653`): every `vmalloc` allocation is paired 1:1 with `vfree` on all success and error paths. No page/domain/grant refcount manipulation occurs inside the 8 headers.
- Leads produced: none.

### f. Error paths leaving state half-updated (and broken state transitions)
- `iocap.h:38-48` (`ioports_deny_access`): Checked state transition when the last I/O port capability is removed from a domain without IOMMU (`!ret && !is_iommu_enabled(d) && !cache_flush_permitted(d)`). It calls `memory_type_changed(d)` to invalidate EPT memory types back to forced-WB (`epte_get_entry_emt` at `p2m-ept.c:512-517`), but `memory_type_changed(d)` (`hvm/mtrr.c:791`) checks `if ( cache_flush_permitted(d) && ... )` first and immediately returns without calling `p2m_memory_type_changed(d)`, leaving stale non-WB EPT entries in place (`LEAD X44-0179-02`). Same contradiction exists in `xen/include/xen/iocap.h:35-49` (`iomem_deny_access`).
- `domain.h:706-714`: Checked error returns in `default_initialise_vcpu` and `XEN_DOMCTL_setvcpucontext`; cleanup is complete.
- Leads produced: `LEAD X44-0179-02`.

### g. Hypercall continuations, preemption, and unbounded work
- None of the 53 functions contain loops over guest-controlled counts or hypercall continuations. `tlbflush_filter()` (`flushtlb.h:85`) iterates over `cpumask_t` bounded by `nr_cpu_ids`.
- Leads produced: none.

### h. Release-build `ASSERT()`, and guest-reachable `BUG()` / `BUG_ON()` / `#GP` / `#UD`
- `domain.h:728`: `ASSERT_UNREACHABLE()` is in the unbuilt `#ifndef CONFIG_PV` stub.
- `flushtlb.h:45`: `ASSERT(local_irq_is_enabled())` in `page_set_tlbflush_timestamp`; verified all callers (`mm.c:2763,2857`, `page_alloc.c:1528`) run with local IRQs enabled.
- `fsgsbase.h:17-114`: Checked `#UD` risk on `rd{fs,gs}base`/`wr{fs,gs}base` when a PV64 guest clears `CR4.FSGSBASE`, and `#GP(0)` risk on non-canonical addresses in `wr{fs,gs}base`/`wrmsrns` (none have extable fixups). Verified every caller checks `read_cr4() & X86_CR4_FSGSBASE` (and `!(cr4 & X86_CR4_FRED)` for `swapgs`) and `is_canonical_address()` (`vmx.c:3693`, `pv/emul-priv-op.c:1085`, `pv/misc-hypercalls.c:181`).
- `invpcid.h:8-27`: Checked `#GP(0)` risk on `invpcid` type 0 (`invpcid_flush_one`) with non-canonical addresses and non-zero descriptor reserved bits. `desc` zeroes `reserved:52`, and all guest-reachable callers (`mm.c:3787,3802,4490,6582`) validate `__addr_ok` or `is_canonical_address` before `flush_tlb_one_*`, and guard `use_invpcid` or `CR4.PCIDE` (`pv/domain.c:417`).
- `idt.h:42,72`: `ASSERT(ist <= IST_MAX)` and `ASSERT(gate->b == new->b)` only receive Xen compile-time constants / Xen `.text` symbols.
- Leads produced: none.

### i. Uninitialized data copied to a guest
- `domain.h:706-709` (`alloc_vcpu_guest_context`): Uses `vmalloc()` (uninitialized), but verified neither caller (`default_initialise_vcpu`, `XEN_DOMCTL_setvcpucontext`) copies the buffer back to a guest (`XEN_DOMCTL_getvcpucontext` uses `xzalloc` at `domctl.c:808`), and both fully overwrite it with `copy_from_guest()` before reading.
- `domain.h:732-778`: All four `pv_inject_*` wrappers use designated initializers on `struct x86_event`, zeroing unused fields (`insn_len`, union members).
- `invpcid.h:15`: `desc` uses a designated initializer, zeroing the 52-bit `reserved` field.
- Leads produced: none.

### j. 32-bit compat translation, PV vs HVM vs PVH differences, and other vCPUs' state
- Checked `domain.h:343-346,634-637` (`pv`/`hvm` unions), `arch_vm_assist_valid_mask(d)` (`794-797`), and `CONFIG_PV32` (disabled in Qubes `xen/.config`).
- Checked `fsgsbase.h:72-78` (`read_gs_base`) under FRED (`opt_fred` defaults to enabled on AMD FRED hardware in `r44` per `traps-setup.c:395`): noted that external caller `pv/emul-priv-op.c:555` (`read_segment`) calls `read_gs_base()` without checking `opt_fred` (unlike `pv/emul-priv-op.c:930`, `domain.c:1983`, `pv/domain.c:533`), which under FRED uses the guest's inactive GS base for `%gs:`-prefixed emulated PV64 instructions (self-impacting guest emulation inaccuracy only; `read_gs_base()` itself is correctly defined as the raw hardware `GS_BASE` reader).
- Checked `idt.h:47-61` under `opt_fred` on AMD: `traps-setup.c:369` and `smpboot.c:1104-1109` still populate `per_cpu(idt, cpu)`, so `svm_ctxt_switch_{from,to}` calling `enable_each_ist`/`disable_each_ist` does not dereference NULL.
- Checked `flushtlb.h:185-189` (`flush_root_pgtbl_domain`): only caller is `mm/shadow/set.c:164` (`CONFIG_SHADOW_PAGING` is disabled in Qubes).
- Leads produced: none (beyond `LEAD X44-0179-01` and `LEAD X44-0179-02`).

### k. XSM checks for stub domains and driver domains
- Checked `iocap.h:25-48` callers in `arch/x86/domctl.c`:
  - `XEN_DOMCTL_ioport_permission` (`domctl.c:244`) requires `xsm_ioport_permission(XSM_PRIV, ...)` (dom0 only) plus `ioports_access_permitted(currd, ...)`.
  - `XEN_DOMCTL_ioport_mapping` (`domctl.c:712,719`) requires `xsm_ioport_mapping(XSM_DM_PRIV, ...)` (stubdom for its target HVM domain) plus `ioports_access_permitted(currd, fmp, fmp + np - 1)` under `iocaps_double_lock(d, true)`, preventing a stub domain from delegating ports it does not itself hold.
- Checked `io.h` guest callers: HVM passthrough (`hvm/io.c:189,223`) only accesses ports explicitly added via `XEN_DOMCTL_ioport_mapping`; PV64 (`pv/emul-priv-op.c:273,309,420,451`) enforces `ioports_access_permitted`.
- Leads produced: none.

### l. Chunk XSA history re-check
- `xen/arch/x86/include/asm/domain.h` (`XSA-45,67,77,97,173,240,267,273,293,299,348,397,404,407,455,494,534,552`): Reviewed struct/macro changes from recent XSAs (spec-ctrl `scf` field in XSA-407/455, `pgtable_vcpu` tracking in XSA-494 `622c9a5ba95d`, `pv_domain`/`pv_vcpu` fields). No regression in `domain.h` inline functions.
- `xen/arch/x86/include/asm/flushtlb.h` (`XSA-154` `dff593c7b6eb`, `XSA-241` `23a183607a42`, `XSA-494` `622c9a5ba95d`):
  - XSA-241 (`23a183607a42`) added `page_set_tlbflush_timestamp()` with `local_irq_disable()/enable()` to prevent stale timestamps during a `tlbflush_clock` wrap. Re-checking the same clock-wrap mechanism against `tlbflush_current_time()` (`flushtlb.h:27-31`) and `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`) revealed an incomplete wrap check: `accumulate_tlbflush()` does not treat `tlbflush_current_time() == 0` as force-flush (`LEAD X44-0179-01`).
  - XSA-154 (`dff593c7b6eb`) and XSA-494 (`622c9a5ba95d`) fixes in `flushtlb.h` remain intact.
- `xen/arch/x86/include/asm/iocap.h` (`XSA-158` `4a578b316eb9`): Removed `cache_flush_permitted`-related order limit from `iocap.h` into `memory.c`; intact. Re-checking `cache_flush_permitted(d)` in `iocap.h:22-48` revealed the contradictory guard between `ioports_deny_access()` and `memory_type_changed()` (`LEAD X44-0179-02`).
- Leads produced: `LEAD X44-0179-01`, `LEAD X44-0179-02`.
