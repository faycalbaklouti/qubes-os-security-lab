# Bug-Class Checklist — X43-0023

Chunk: `X43-0023` (tree `r43`, class `G`, 744 lines, 54 functions):
- `xen/arch/x86/include/asm/hvm/svm/svm.h:1-60` (1 function: `cpu_has_svm_feature`)
- `xen/arch/x86/include/asm/hvm/svm/vmcb.h:1-684` (53 built macro-expanded accessor functions via `VMCB_ACCESSORS` / `VMCB_ACCESSORS_` at lines 618-670; plus 19 unused macro-expanded accessors at lines 640-644, 647, 649-652, 668-670 that the compiler did not emit)

Scope note check (`scope.tsv`): `scope.tsv` lists both headers as class `G` (HVM/PVH emulation and VM exit handling, reached by every HVM or PVH qube; nested virtualisation and vPMU off by default). Verified against the code: accurate on AMD hosts, where every HVM/PVH qube hits `cpu_has_svm_feature` and the `vmcb_get_*`/`vmcb_set_*` accessors on VM entry/exit, CR/DR/MSR traps, and interrupt delivery. On Intel hosts these SVM paths are unused at runtime. Several getters (`vmcb_get_dr_intercepts`, `vmcb_get_iopm_base_pa`, `vmcb_get_msrpm_base_pa`, `vmcb_get_np_ctrl`, `vmcb_get_sev`, `vmcb_get_sev_es`, `vmcb_get_h_cr3`, `vmcb_get_cr2`) are called only by `svm_vmcb_dump` (reachable on `VMEXIT_INVALID` or dom0 debug key), and `vmcb_set_h_cr3` is called only by `svm_vmcb_restore` (dom0 restore).

## a. Sizes, counts, and indices from a guest
- Checked `cpu_has_svm_feature(unsigned int feat)` (`svm.h:41-44`): shifts `1u << feat` (unsigned 32-bit shift). All callers go through the 14 `cpu_has_*` macros (`svm.h:45-58`) using compile-time constants `SVM_FEATURE_*` in `0..20` (`svm.h:26-39`), well below 32 and never guest-controlled.
- Checked all enums, constants, and struct/union bitfield widths in `vmcb.h:13-596`:
  - `GenericIntercept1bits` (`vmcb.h:14-48`), `CRInterceptBits` (`vmcb.h:72-106`), `DRInterceptBits` (`vmcb.h:110-144`) properly use `1u << 31` for bit 31 to avoid signed 32-bit shift UB.
  - `IOPM_SIZE` (`12 * 1024`) and `MSRPM_SIZE` (`8 * 1024`) (`vmcb.h:401-402`) match AMD APM VMCB requirements (3 pages / 2 pages).
  - `struct vmcb_struct` layout (`vmcb.h:404-549`) and nested unions (`intinfo_t`, `intstat_t`, `vintr_t`, `ioio_info_t`, `virt_ext_t`, `vmcbcleanbits_t`, `ei.{exc,io,mov_cr,npf,task_switch}`) were verified both by hand and with a standalone C offset/bitmask test plus Xen's compile-time `BUILD_BUG_ON` assertions in `vmcb.c:267-288` (`sizeof(vmcb) == PAGE_SIZE` and exact offsets `0x03c`, `0x060`, `0x0a8`, `0x400`, `0x4cb`, `0x548`, `0x5d8`, `0x5f8`, `0x668`, `0x6e0`). Every field offset and bit width matches AMD APM Vol. 2 Appendix B.
  - `VMCB_ACCESSORS` (`vmcb.h:618-633`) uses `typeof(((struct vmcb_struct){})._ ## name)` so parameter and return types match the underlying field width (`u32`, `u64`, `u8`, `vintr_t`); `VMCB_ACCESSORS_` (`vmcb.h:648-652`) uses `bool` for the 1-bit `_np`, `_sev`, `_sev_es`, `_gmet`, `_vte` bitfields (avoiding `typeof` on a bitfield). No truncation, overflow, or signedness error exists in the accessors.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked both `svm.h` and `vmcb.h` in full: neither file indexes any array or performs a table lookup. `vmcb->sreg[6]` and `vmcb->guest_ins[15]` are declared in `struct vmcb_struct` (`vmcb.h:497,493`), but no function in this chunk indexes them.
- Leads produced: none.

## c. Guest memory double fetch / `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked all 54 functions: none call `copy_from_guest*`, `copy_to_guest*`, or `guest_handle_okay`.
- Checked whether any accessor dereferences guest-mapped memory: on non-nested Qubes OS defaults, every `vmcb` passed to `vmcb_get_*` / `vmcb_set_*` is Xen's own hypervisor-heap `v->arch.hvm.svm.vmcb` (or `n1vmcb`). Under nested SVM (off by default under Qubes), `nestedsvm.c` maps the L1 guest's VMCB page via `hvm_map_guest_frame_rw` (`nestedsvm.c:54`) into `nv->nv_vvmcx` (`ns_vmcb`) and passes it to `svm_vmcb_isvalid` (`svmdebug.c:96`), `nsvm_vcpu_vmentry` (`nestedsvm.c:699,703,707`), and `svm_enable_intr_window` (`intr.c:86`). The getters themselves perform a single plain field load; any double-fetch on `ns_vmcb` (such as reading `vmcb_get_asid(ns_vmcb)` twice at `nestedsvm.c:699,703`) belongs to `nestedsvm.c` / `svmdebug.c` (outside this chunk) and is unreachable under Qubes defaults because nested virtualization is disabled.
- Leads produced: none.

## d. Locking, RCU, vCPU/domain teardown races, and use after free
- Checked all 54 functions for shared mutable state:
  - `cpu_has_svm_feature` (`svm.h:41-44`) reads `svm_feature_flags`, written once during boot in `start_svm()` (`svm.c:2494-2500`) before any guest runs.
  - All `vmcb_get_*` and `vmcb_set_*` functions operate on a caller-supplied `struct vmcb_struct *` with no internal locking. Checked callers across `svm.c`, `asid.c`, `intr.c`, `vmcb.c`, `svmdebug.c`, `nestedsvm.c`, `hvm.c`, `time.c`, and `save.c`:
    - `vmcb_set_*` modifies `vmcb->_<field>` and clears the single corresponding bit in `vmcb->cleanbits` (`vmcb.h:623-624`). Checked every cleanbit mapping against AMD APM Vol. 2 Table 15-3:
      - `intercepts` (bit 0): `_cr_intercepts`, `_dr_intercepts`, `_exception_intercepts`, `_general1_intercepts`, `_general2_intercepts`, `_pause_filter_count`, `_pause_filter_thresh`, `_tsc_offset` — exact match.
      - `iopm` (bit 1): `_iopm_base_pa`, `_msrpm_base_pa` — exact match.
      - `asid` (bit 2): `_asid` — exact match.
      - `tpr` (bit 3): `_vintr` — exact match.
      - `np` (bit 4): `_np_ctrl`, `_np`, `_sev`, `_sev_es`, `_gmet`, `_vte`, `_h_cr3`, `_g_pat` — exact match.
      - `cr` (bit 5): `_cr0`, `_cr3`, `_cr4`, `_efer` — exact match.
      - `dr` (bit 6): `_dr6`, `_dr7` — exact match.
      - `seg` (bit 8): `_cpl` — exact match.
      - `cr2` (bit 9): `_cr2` — exact match.
      - `lbr` (bit 10): `_debugctlmsr`, `_lastbranchfromip`, `_lastbranchtoip`, `_lastintfromip`, `_lastinttoip` — exact match.
      - `cet` (bit 12): `_msr_s_cet`, `_ssp`, `_msr_isst` (unused in r43) — exact match.
    - Guest-reachable runtime callers (`svm_vmexit_handler`, `svm_do_resume`, `svm_asid_handle_vmrun`, `svm_intr_assist`, `svm_fpu_*`, `svm_msr_*`, `__restore_debug_registers`, `svm_inject_event`) execute on `current` vCPU (single writer to `current->arch.hvm.svm.vmcb`). Non-current updates (`svm_vmcb_restore`, `hvm_set_rdtsc_exiting`, `svm_cpuid_policy_changed`, `hvm_vcpu_reset_state`) run during domain/vCPU init, reset, or paused restore/domctl.
    - Note on `vmcb->cleanbits` bitfield RMW: `vmcb->cleanbits.cleanbit = false` is a non-atomic bitfield write, which is safe because all runtime guest-triggered mutations of a VMCB occur on the owning vCPU (`current`) while it is not executing in guest mode.
- Leads produced: none.

## e. Reference counts
- Checked both `svm.h` and `vmcb.h`: no `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant table operations exist anywhere in this chunk.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all 54 functions: none can fail or return an error code. Each getter returns a field directly; each setter performs exactly two unconditional stores (`vmcb->_<name> = value; vmcb->cleanbits.<cleanbit> = false;`).
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked both `svm.h` and `vmcb.h`: no hypercall handlers, loops, or continuation logic exist in this chunk; all 54 functions are O(1) inline helpers.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked both `svm.h` and `vmcb.h`: zero occurrences of `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- Checked whether any `vmcb_set_*` could pass an invalid value that causes hardware `VMEXIT_INVALID` (which triggers `domain_crash(v->domain)` at `svm.c:2650`):
  - `vmcb_set_cr0`, `vmcb_set_cr3`, `vmcb_set_cr4`, `vmcb_set_efer`, `vmcb_set_g_pat` receive values pre-validated by `hvm_set_cr*`, `hvm_set_efer`, and `hvm_set_guest_pat` (`pat_valid`).
  - `vmcb_set_asid` receives Xen-allocated ASIDs or `true` (`1`) when ASIDs are disabled (`asid.c:40,47`).
  - `vmcb_set_cpl` receives 2-bit `reg->dpl` (`0..3`).
  - `vmcb_set_dr6` / `vmcb_set_dr7` receive Xen-sanitized 32-bit `v->arch.dr6`/`dr7` (or `DR_STEP`).
  - `vmcb_set_debugctlmsr` and `vmcb_set_last*ip` write fields that AMD APM Table 15-8 does not check for `VMEXIT_INVALID` on VMRUN.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- Checked `svm.h` and `vmcb.h`: no structures are copied to a guest by this chunk. `alloc_vmcb()` (`vmcb.c:33`) zero-initializes the entire 4 KiB VMCB page with `clear_page(vmcb)` before use, so no padding or reserved field in `struct vmcb_struct` contains uninitialised heap memory. `vmcb_get_debugctlmsr` and `vmcb_get_last*ip` return 64-bit VMCB fields directly to guest RDMSR from that zero-initialized per-vCPU VMCB.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked `svm.h` and `vmcb.h`:
  - `svm.h:19-22` declares `svm_load_segs_prefetch` and `svm_load_segs` (PV context switch helpers implemented in `svm.c`, outside this chunk).
  - All 54 functions in this chunk are x86-64 Xen internal inline helpers with explicit fixed-width types (`u8`, `u16`, `u32`, `u64`, `uint8_t`, `uint32_t`, `uint64_t`, `bool`) and no 32-bit compat ABI translation.
  - `hvm_sanitize_regs_fields` in `svm.c:2548` uses `vmcb_get_efer(vmcb) & EFER_LMA` to distinguish 32-bit/compat vs 64-bit guest mode cleanly.
  - Both HVM and PVH guests share the same SVM VMCB accessors identically.
- Leads produced: none.

## k. XSM checks for stub domains or driver domains
- Checked `svm.h` and `vmcb.h`: no hypercall, domctl, sysctl, or privileged management operations exist in this chunk; XSM checks do not apply to low-level VMCB field accessors or host CPU feature bit tests.
- Leads produced: none.

## l. Chunk's own XSA history and sibling SVM XSA history
- `xsa-history.tsv` lists zero XSAs touching `xen/arch/x86/include/asm/hvm/svm/svm.h` or `xen/arch/x86/include/asm/hvm/svm/vmcb.h` directly.
- Checked sibling SVM XSAs (`svm.c`, `vmcb.c`, `svmdebug.c`, `entry.S`), in particular XSA-196 (`920edccd41db`, event injection / `intinfo_t` layout) and XSA-267 (`488efc29e4e9`, eager FPU / CR0.TS handling):
  - `intinfo_t` (`vmcb.h:311-323`) bit positions (`vector` 0..7, `type` 8..10, `ev` 11, `resvd1` 12..30, `v` 31, `ec` 32..63) match AMD APM exactly.
  - No missing cleanbit invalidation exists in `vmcb_set_cr0` or `vmcb_set_exception_intercepts` (both clear their exact AMD APM cleanbit).
- Compared with `r44` (`xen/arch/x86/include/asm/hvm/svm.h` and `xen/arch/x86/hvm/svm/vmcb.h`) and latest upstream `QubesOS/xen` (`dev-qubes`): upstream only moved/split these headers (`f28c2f8f7b`, `f09b87a0ea`, `fb01f69edb`), converted types to C99/plain names (`9b8aadbed5`, `d27c2835e0`), cleaned up `vintr_t`/`virt_ext_t`/`ioio_info_t`, and added Bus Lock Threshold and vNMI fields. No security or functional bug fixes were made to any of the 54 functions in this chunk after r43.
- Leads produced: none.
