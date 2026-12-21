# XV-005: similar code for the leads of X44-0038 to X44-0047

For each of the 37 leads I didn't refute, I ran `xenidx.py similar` on its function and two `query` runs that describe its code pattern, on r44 with the top 10 hits each. Then I read the code of every hit that could share the defect. All 111 runs are in `xenidx-runs.txt` in this directory. They ran in one process with the index's own functions, so the model loaded once (script `xv_batch.py`). Three new locations follow, and after them one line per lead says what the search turned up.

## LEAD V-005-01 | xen/arch/x86/hvm/vmx/vvmx.c:517 | Nested VMX exception-intercept check shifts by event vectors of 32 and above

VERDICT V-005-01: code-note

`nvmx_intercepts_exception()` (508-526) only `ASSERT`s `vector < 32`, and CONFIG_DEBUG is off, before it computes `exception_bitmap & (1 << vector)` (517). `hvm_inject_event()` calls it through `nhvm_vmcx_guest_intercepts_event()` for every event it injects while the vCPU runs L2 (the `nestedhvm_enabled()` branch in `hvm_inject_event()`). That includes software interrupts and events from `XEN_DMOP_inject_event`, so vectors go up to 255. A shift by 32 or more is undefined in C, and x86 masks the count, so bit `vector & 31` decides whether L1 gets an exception VM exit for the event.

This is the VMX side of X44-0044-11. The effect stays inside the L1 domain, and reaching it needs nested HVM on Intel, which Qubes doesn't enable. Same in r43 (515) and dev-qubes (518).

## LEAD V-005-02 | xen/arch/x86/hvm/svm/svm.c:2163 | VMRUN, VMLOAD, VMSAVE and CLGI emulation doesn't check CPL

VERDICT V-005-02: code-note

Four handlers emulate these instructions without checking CPL, the same gap as STGI in X44-0044-10:

- `svm_vmexit_do_vmrun()` (svm.c:2117)
- `svm_vmexit_do_vmload()` (svm.c:2163)
- `svm_vmexit_do_vmsave()` (svm.c:2198)
- `svm_vmexit_do_clgi()` (nestedsvm.c:1494)

They check only L1's EFER.SVME, and the first three also check the address. VMLOAD loads FS, GS, TR, LDTR, KernelGSBase, STAR, LSTAR, CSTAR, SFMASK and the SYSENTER registers from a page the caller names (2179-2188).

X44-0044-10 also assumes that the intercept is taken before the processor's own CPL check, and I didn't verify that on hardware. If it holds, ring-3 code in an L1 whose kernel enabled SVM could set L1's system-call entry points, which is an escalation inside the L1 domain only. Reaching it needs nested HVM on AMD. Same in r43 and dev-qubes.

## LEAD V-005-03 | xen/arch/x86/hvm/mmio.c:50 | Sub-page read-only MMIO handlers return X86EMUL_RETRY into the XSA-510 BUG()

VERDICT V-005-03: code-note

`subpage_mmio_read()` and `subpage_mmio_write()` return `X86EMUL_RETRY` when the GFN is no longer `p2m_mmio_direct` (mmio.c:46-51, 91-96). By then `subpage_mmio_accept()` has already accepted the access with an unlocked query (16-19). In r44 and r43 that return value reaches `hvmemul_do_io()`'s `default: BUG()` (emulate.c:451-452), because neither tree carries the XSA-510 fix.

The guest can't change the type itself, because `guest_remove_page()` refuses `p2m_mmio_direct` entries (`common/memory.c`, `-EPERM`). The stub domain or dom0 can, by removing the mapping with `XEN_DOMCTL_memory_mapping` while a guest vCPU makes the access. That's the same shape as the XSA-510 path through `g2m_portio_read()`. These handlers exist only when Xen marks part of an MMIO page read-only (`subpage_mmio_ro_add()`, used today only by Xen's XHCI debug-port driver with `dbgp=xhci`; XV-008 V-008-01 traces the same gate), so Qubes defaults don't reach them.

The XSA-510 fix, a case for `X86EMUL_RETRY` in `hvmemul_do_io()`, covers this path too. So it's one more reason to carry that fix, not a separate fix. Same lines in r43. dev-qubes returns `RETRY` at 51 and 96 and already has the XSA-510 case (emulate.c, `hvmemul_do_io()`).

## What the search found for each lead

- X44-0038-01: the hits are locked or same-domain lookups (`set_mem_type`, `ioreq_server_map_mem_type`, `p2m_add_foreign` through `get_page_from_gfn`, the nested p2m helpers). The class question stays with X44-0108-01, at `get_gfn_query_unlocked()` itself.
- X44-0038-02: the teardown and free paths in the hits (`domain_kill`, `p2m_teardown`, `hap_free`) have no other hypercall that uses a page freed at teardown without a dying check, apart from X44-0040-02 and XSA-509's `pt_irq_create_bind()`.
- X44-0038-03: the `domain_pause*()` helpers and their callers don't flip shared state outside a pause or lock as this lead does.
- X44-0038-04: `domain_vcpu()` is the safe helper. `hvm_girq_dest_2_vcpu_id()` returns a vCPU that Xen itself selected (used at passthrough/x86/hvm.c:371), not a raw guest index. No other guest-chosen index into `d->vcpu[]` turned up.
- X44-0038-05: the continuation helpers in the hits don't store a long progress value in an int.
- X44-0038-06: the GFN helpers in the hits don't compare a GFN with a byte address.
- X44-0039-01: `hvm_portio_accept()` checks the whole range. `vpci_portio_accept()` serves only the hardware domain. `subpage_mmio_accept()` has its own problem in V-005-03.
- X44-0039-02: handlers are registered while the domain is built, except `register_vpci_mmcfg_handler()` (PVH dom0 only) and `msixtbl_init()` (this lead).
- X44-0039-03: the internal handlers that return `RETRY` are `g2m_portio_*()` (this lead), `subpage_mmio_*()` (V-005-03) and the vPCI handlers (hardware domain only).
- X44-0039-04: no other assignment inside a condition in the hits.
- X44-0040-01: the EOI path (`__hvm_dpci_eoi()` calling `hvm_pci_intx_deassert()`) is the same tracker advisory 37 bug. `set_pci_intx_level()` validates its inputs.
- X44-0040-02: every other `domain_get_irq_dpci()` user holds `event_lock` (passthrough/x86/hvm.c:234, 622, 971, 1004; physdev.c:56). The exception is `hvm_do_IRQ_dpci()` (770), which only tests the pointer, and the IRQ is unbound before the free. No second unlocked user exists.
- X44-0040-03: `hvm_pci_intx_assert()`, `hvm_gsi_assert()` and `hvm_ioapic_assert()` also call `assert_gsi()` under `irq_lock`. They share the root cause and the fix, so they aren't separate leads.
- X44-0040-04, X44-0041-02, X44-0041-03, X44-0042-01, X44-0047-02: these hits are the speculative-hardening class. They're either known sites (X44-0050-04, X44-0053-02, X44-0056-02, X44-0037-01 and -02) or code that already uses `array_index_nospec()`. A grep for `[msr - MSR_` finds only svm.c:1831.
- X44-0041-01: the other MTRR hits are the host-side code in `cpu/mtrr/`, which guests don't reach.
- X44-0041-04: the callers of `memory_type_changed()` (`iocap.h`, `set_mem_type()`, the pinned cache attributes) share the lead's root cause. The calls that do nothing in the deny paths are part of the same lead.
- X44-0041-05: no other guest-settable parameter moves handlers.
- X44-0041-06: no other save handler in the hits copies entry 0 in a loop.
- X44-0044-01 and X44-0044-11: V-005-01 is the VMX side.
- X44-0044-02: the nested VMX double reads are X44-0062-07. The other hits of guest-mapped reads are dom0 or hardware-domain paths. The `_cr4` and `_cr0` reads in the same function are noted under 44-02.
- X44-0044-03: the nested VMX control copies are X44-0062-04.
- X44-0044-04: no other VMSAVE outside `svm_sync_vmcb()`, `nsvm_vcpu_hostsave()` and the VMSAVE emulation.
- X44-0044-05: the nested VMX error paths in the hits showed nothing new.
- X44-0044-06 and X44-0047-01: the nested VMX equivalent, `nvmx_purge_vvmcs()`, is X44-0062-05.
- X44-0044-07: the other direct writes to clean-bit fields are in `construct_vmcb()`, or come before `cleanbits.raw = 0` in `prepare4vmrun` (nestedsvm.c:574). Line 339 is the only one reached after the fields were marked clean.
- X44-0044-08: nothing new.
- X44-0044-09: nested VMX's I/O bitmap check tests every byte (vvmx.c:2529-2538), so it has no twin.
- X44-0044-10: V-005-02.
- X44-0046-01 and X44-0046-02: `vmx_set_msr_intercept()` handles both bitmap ranges and only `ASSERT`s outside them (vmcs.c), so it has no `BUG` twin on VMX.
- X44-0046-03: the VMX consumer is covered by X44-0035-01, like this lead.
