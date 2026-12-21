# Bug-Class Checklist: X44-0046 (`xen/arch/x86/hvm/svm/svm.c:1-1463`)

- **a. Sizes, counts, and indices from a guest:**
  - Checked `__update_guest_eip` (`svm.c:81-93`, `inst_len > MAX_INST_LEN`), `svm_msrbit` (`svm.c:224-230`, AMD MSRPM bank ranges), `svm_intercept_msr` (`svm.c:239-251`, `msr &= 0x1fff` masking before `monitored_msr`), `svm_get_segment_register`/`svm_set_segment_register` (`svm.c:612-719`, switch over `vmcb->sreg[6]`), `svm_get_insn_bytes` (`svm.c:812-818`, `cached_insn_len` masked `& 0xf` at `svm.c:2732,2977`), `svm_init_hypercall_page` (`svm.c:828-844`, `PAGE_SIZE / 32`), `svm_host_osvw_init` (`svm.c:1050-1054`, host-only `1ULL << osvw_length` shift when `osvw_length == 64`), and `svm_emul_swint_injection` (`svm.c:1144-1170`, `trap * idte_size <= 4080` and `hvm_virtual_to_linear_addr`).
  - Leads: `X44-0046-01`, `X44-0046-02`.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - Checked all array accesses in `svm.c:1-1463`: `guest_cr[0/2/3/4]` (`svm.c:126-153`), `dr_mask[0..3]` and `dr[0..3]` (`svm.c:287-296,318-335`) use compile-time constants; `vmcb->sreg[seg]` (`svm.c:619,694`) is reached through explicit `switch (seg)` cases matching VMX/SVM conventions; `svm_intercept_msr` masks `msr &= 0x1fff` branchlessly before bit indexing.
  - Leads: none.

- **c. Guest memory double fetch and guest copy helpers:**
  - Checked `svm_emul_swint_injection` (`svm.c:1165-1224`): single `hvm_copy_from_guest_linear(&idte, idte_linear_addr, idte_size, PFEC_implicit, &pfinfo)` into zero-initialized local `idte` (16 bytes); hardware later re-reads guest IDT during VMRUN, which can only affect the guest's own execution. No `copy_from_guest`/`copy_to_guest` or raw guest handle accesses in lines 1-1463.
  - Leads: none.

- **d. Locking, RCU, teardown races, and use-after-free:**
  - Checked `osvw_lock` in `svm_guest_osvw_init`/`svm_host_osvw_reset`/`svm_host_osvw_init` (`svm.c:1000-1059`), `svm_get_segment_register`/`svm_set_segment_register` (`svm.c:610,656`, `v == current || !vcpu_runnable(v)`), `svm_sync_vmcb` (`svm.c:579-598`), `svm_ctxt_switch_from`/`to` (`svm.c:860-924`), `svm_vcpu_destroy` (`svm.c:1113-1116`), and `svm_cpu_dead`/`svm_cpu_up_prepare` (`svm.c:1367-1433`).
  - Leads: none.

- **e. Reference counts and resource leaks on error paths:**
  - Checked `svm_vmcb_restore` (`svm.c:394-413`, shadow-mode `get_page_from_gfn`/`put_page`, compiled out under Qubes `# CONFIG_SHADOW_PAGING is not set`), `svm_vcpu_initialise`/`svm_vcpu_destroy` (`svm.c:1096-1116`), and `svm_cpu_up_prepare`/`svm_cpu_dead` (`svm.c:1367-1433`, error path calls `svm_cpu_dead(cpu)`).
  - Leads: none.

- **f. Error paths leaving state half-updated:**
  - Checked `svm_load_vmcb_ctxt` (`svm.c:481-492`, crashes domain on `svm_vmcb_restore` error), `svm_emul_swint_injection` (`svm.c:1174-1231`, normalizes `event` on `raise_exception`), and `svm_cpu_up_prepare` (`svm.c:1404-1433`, cleans up allocated pages on OOM).
  - Leads: none.

- **g. Hypercall continuations, preemption, and unbounded work:**
  - Checked loops in `svm.c:1-1463`: `svm_enable_msr_interception` (`for_each_vcpu`, bounded by `d->max_vcpus`, dom0-only) and `svm_init_hypercall_page` (fixed 128 iterations). No hypercall continuations or unbounded loops.
  - Leads: none.

- **h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`:**
  - Audited every `ASSERT`/`BUG`/`BUG_ON`/`domain_crash` in `svm.c:1-1463`: `svm.c:74` (`domain_crash` at CPL 0), `svm.c:175` (`BUG()` unreachable default CR), `svm.c:240` (`BUG_ON(msr_bit == NULL)` reachable from `svm_enable_msr_interception` on `0x40000000..0x40001fff`), `svm.c:644,681,717` (`ASSERT_UNREACHABLE` + `domain_crash`), `svm.c:1272` (`ASSERT(_event.type == X86_ET_HW_EXC)`), and `svm.c:1352` (`ASSERT(!eventinj.ev || eventinj.ec == (uint16_t)eventinj.ec)`), both reachable from stubdom `XEN_DMOP_inject_event`.
  - Leads: `X44-0046-02`, `X44-0046-03`.

- **i. Uninitialised data copied to a guest:**
  - Checked `svm_vmcb_save`/`svm_save_cpu_state` (caller zero-initializes `struct hvm_hw_cpu`, dom0-only), `svm_get_segment_register` (default path zeroes `*reg` at `svm.c:646`), and `svm_init_hypercall_page` (caller `init_hypercall_page` fills page with `0xcc` at `domain.c:194`).
  - Leads: none.

- **j. 32-bit compat translation, PV/HVM/PVH differences, and cross-vCPU state:**
  - Checked `svm_guest_x86_mode` (`svm.c:533-544`, all callers pass `current`), `svm_inject_event` (`svm.c:1346-1350`, zeroes upper 32 bits of `rip`/`nextrip` outside 64-bit mode), `svm_load_segs_prefetch` (`svm.c:1452-1463`, PV64 stubdom context switch on AMD hosts), and cross-vCPU `XEN_DMOP_inject_event` delivery via `hvm_do_resume` (`hvm.c:540-548`).
  - Leads: `X44-0046-03`.

- **k. XSM checks for stub domains and driver domains:**
  - Checked `xsm_domctl` (`xen/include/xsm/dummy.h:151-175`, restricts `monitor_op`, `gethvmcontext`, `sethvmcontext`, `set_cpu_policy` to `XSM_PRIV` / dom0) and `xsm_dm_op(XSM_DM_PRIV, d)` (`dm.c:363`, allows PV64 stub domains to invoke `XEN_DMOP_inject_event` on their target HVM qube without input validation).
  - Leads: `X44-0046-03`.

- **l. Chunk XSA history (`XSA-27, 110, 156, 191, 196, 260, 267, 269, 293, 348, 444, 454`):**
  - Re-checked each historical fix area in `svm.c:1-1463`: `svm_crash_or_fault` (XSA-110), `svm_emul_swint_injection`/`svm_inject_event` (XSA-156, XSA-196), `svm_save_dr`/`__restore_debug_registers` (XSA-444), `svm_ctxt_switch_to` selector zeroing, and `svm_do_resume` (XSA-348). Found incomplete input validation and missing `EXT_INTR`/`NMI` handling in `svm_inject_event`.
  - Leads: `X44-0046-03`.
