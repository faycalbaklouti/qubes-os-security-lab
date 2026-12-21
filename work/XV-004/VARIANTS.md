# XV-004: similar code for the leads of XF44-0028 to XF44-0037

Every lead except X44-0028-05 (refuted) had one `similar` run and two `query` runs, 102 runs in all, 10 hits each, on r44. I ran them through `xenidx.py`'s own `Index` and `Encoder` classes in one process (`variants/run.py`, one model load instead of 102), so the ranking is the same as the command line's. The raw hits are in `variants/raw.tsv`, and the query texts are in `run.py`. I read the top hits of each run, grepped callers where a pattern could repeat, and checked the tracker and the other wave lanes for each candidate. One new location came out, listed first. The hits I checked and set aside follow, one line per lead.

## LEAD V-004-01 | xen/arch/x86/cpu/vpmu_amd.c:433 | amd_vpmu_dump() reads vpmu->context without the vPMU lock and dereferences it before checking VPMU_CONTEXT_ALLOCATED

VERDICT V-004-01: code-note

The AMD twin of X44-0028-07. `amd_vpmu_dump()` loads `vpmu->context` (432) and computes `vpmu_reg_pointer(ctxt, counters)` and `vpmu_reg_pointer(ctxt, ctrls)` (433-434), which read `ctxt->counters` and `ctxt->ctrls`. Only after that does it check `VPMU_CONTEXT_ALLOCATED` (438), and it never takes `vpmu->vpmu_lock`. A PV vCPU's `XENPMU_finish` runs `amd_vpmu_destroy()` under that lock, which frees the context, sets the pointer to NULL and clears the flags (`vpmu_amd.c:414-426`, from `vpmu_cleanup()`, `vpmu.c:535-556`). If the 'q' debug key runs at the same moment, the dump reads freed memory or dereferences NULL inside Xen. Reach: vPMU must be enabled with `vpmu=` (off under Qubes defaults, not security supported) and only dom0 can run the debug key, so this is a code-note, like X44-0028-07. Unlike the Intel version, the NULL dereference does not even need the free to land between the check and the use, because the check comes after the dereference. Same code in dev-qubes (`vpmu_amd.c:433-434`) and r43 (436-437). The same wave's X44-0027 leads (vpmu.c and vpmu_amd.c) do not include it.

## Hits checked and set aside

- X44-0028-01: `amd_vpmu_do_rdmsr()` always writes the result; `vpmu_do_msr()` zeroes it on its no-op path; `vmce_amd_rdmsr()`, `mca_rdmsr()`, `guest_rdmsr()` and the VMX/PV read dispatchers write the value or fail. No other handler found that succeeds without writing.
- X44-0028-02: `amd_vpmu_set_msr_bitmap()` and `amd_vpmu_unset_msr_bitmap()` clear intercepts only for the counters and controls they save and restore; the rest are generic intercept helpers.
- X44-0028-03: `amd_vpmu_load()` checks guest control values against `CTRL_RSVD_MASK` but not counter values; whether AMD counters fault on high bits is a hardware question and the code is in the same off-by-default subsystem, so I did not add it. The other hits (`get_reserved_device_memory()`, cpufreq counters, `wrmsr_safe()`) don't load guest values into MSRs.
- X44-0028-04: the IPC and ARCH filters are documented as Intel-only, so `amd_vpmu_load()` has nothing to enforce; `msr_write_allowed()` is dom0's platform op.
- X44-0028-06: `amd_vpmu_initialise()` allocates the context at initialisation (`vpmu_amd.c:489-500`), so the AMD interrupt path cannot see a missing context. The same wave's X44-0027-07 covers `vpmu_do_interrupt()`.
- X44-0028-07: V-004-01 above; the other hits are keyhandlers that print Xen's own state.
- X44-0030-01: `svm_asid_init()` and `hvm_asid_flush_core()` are the lead's own code; VMX VPIDs are reset by the same `hvm_asid_init()` but flushed by the VMCS reload (`vmcs.c:1906`); the grant-table and cpufreq hits are unrelated.
- X44-0030-02: `hvm_set_cr4()` is the fixed path; `hvm_set_info_guest()` and `arch_set_info_guest()` are reached only from dom0 (`XEN_DOMCTL_setvcpucontext`); `hvm_load_cpu_ctxt()` restores `xcr0_accum` from the dom0-supplied record; `hvm_vcpu_reset_state()` clears CR4. The MPX side of XSA-220 is guarded in `msr.c:585`. No other guest path sets CR4.PKE.
- X44-0030-03: the hits are other state setters; those reachable by a guest validate before writing, or are dom0-only.
- X44-0031-01: `hvm_process_io_intercept()`, `handle_pio()` and `hvm_emulate_one_insn()` pass the return code on; the XSA-510 fix touched only this switch.
- X44-0031-02: `hvmemul_do_mmio_addr()` and `hvmemul_do_pio_addr()` are wrappers of the same function; `dbg_rw_guest_mem()` is dom0's debugger path.
- X44-0031-03: `get_paged_frame()` has the same switch, already tracker item `11327-09` (EXP-U67-D03, X44-0096-04). The other callers of `check_get_page_from_gfn()` (`hvm.c:2714`, `memory.c:2133`, `domain.c:1875`, `altp2m.c:69`) treat any non-zero result as failure.
- X44-0031-04: no other emulated instruction calls `ops->rep_stos()`; STOS and MOVS clip their counts for DF. The same wave's X44-0072-01 is the same lead.
- X44-0031-05: `hvmemul_find_mmio_cache()`, `hvmemul_linear_mmio_access()` and the MMIO wrappers are this lead's own code path; `subpage_mmio_read()` keeps no cache.
- X44-0031-06: `linear_write()` has the same guard, covered by this lead; `vlapic_range()`, `vioapic_range()` and `hpet_check_access_length()` compare against fixed bases that cannot wrap.
- X44-0031-07: `hvmemul_virtual_to_linear()` and `hvmemul_map_linear_addr()` truncate; `pv_emul_virt_to_linear()` serves PV, where 32-bit guests are not built.
- X44-0032-02: `hvmemul_read_xcr()`, `vmx_get_reg()` and `svm_get_reg()` index no array with a guest value; the PV `read_cr()` is already the same wave's X44-0087-04.
- X44-0032-03: `hvmemul_tlb_op()` clears the event when it squashes it (2637-2649); the PV `cache_op()` translates no address; the other hits are the emulator core.
- X44-0033-01: `hvmemul_read_cache()` is the other half of the same mechanism; the guest-walk and vPCI hits keep no replay cache.
- X44-0034-01: the vRTC inversion is already the same wave's X44-0050-02 and X44-0064-04. The vPIT takes no IRQ lock under its own lock (no `hvm_isa_irq_*` call in `emul-i8254.c`). The PM timer raises its IRQ under its own lock, but nothing takes that lock under `irq_lock`. The vPIC runs under `irq_lock` and takes only the per-vCPU timer lock (`pt_may_unmask_irq()`, `vpic.c:330`), which is never held while `irq_lock` is taken.
- X44-0034-02: `pt_irq_vector()` and `pt_irq_masked()` are other readers of the timer fields; the out-of-bounds read in `pt_irq_vector()` is already the same wave's X44-0064-03.
- X44-0034-03: the other `create_periodic_time()` callers (PIT, RTC, vLAPIC) pass a fixed level and source.
- X44-0034-04: `__hvm_pci_intx_deassert()` has the same "current route" shape, but `hvm_set_pci_link_route()` moves the assert counts when a route changes, so it is not a variant.
- X44-0034-05, X44-0034-06: the other HPET helpers take indexes that are either constants or already hardened by `73e1fb1aec`.
- X44-0035-01: `svm_inject_event()` is already the same wave's X44-0046-03; the release-build `BUG_ON` path is the same wave's X44-0060-01 (see VERIFY.md). The PV injection helpers take events from Xen itself, not from a device model.
- X44-0036-01: `svm_wbinvd_intercept()` flushes every CPU for passthrough domains without the `iommu_snoop` test that VMX has (`svm.c:2267-2271`). Xen forces coherent DMA on AMD (`drivers/passthrough/x86/iommu.c:72-80`), but guest memory types are not forced to write-back under NPT, so the flush may be needed for memory-type changes; I did not count it as a defect.
- X44-0036-02: `protmode_load_seg()` returns `X86EMUL_RETRY` on a failed `cmpxchg` (fixed in 2018); `set_ad_bits()` makes one attempt; the PV hits are PV-only.
- X44-0037-01: the variable-range read in the same function bounds its index with `2 * VCNT`, which matches the array. `mtrr_get_type()` indexing is already the same wave's X44-0041-03.
- X44-0037-02: `mtrr_var_range_msr_set()` is covered by this lead and by the same wave's X44-0041-02; the host MTRR code (`cpu/mtrr/generic.c`) writes Xen's own values.
- X44-0037-03: `switch_compat()` is PV and dom0-driven; the event-channel hits are the same wave's X44-0101-02.
- X44-0037-04, X44-0037-05: the libxl and domain pause and resume hits are dom0 toolstack code; the parameter hits validate their values.
