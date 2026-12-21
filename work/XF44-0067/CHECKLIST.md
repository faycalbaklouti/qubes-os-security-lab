# Bug-Class Checklist — X44-0067

Chunk: `X44-0067` (`r44`, 1468 lines, 76 functions) covering:
- `xen/arch/x86/include/asm/hvm/emulate.h:1-163`
- `xen/arch/x86/include/asm/hvm/hvm.h:1-995`
- `xen/arch/x86/include/asm/hvm/nestedhvm.h:1-89`
- `xen/arch/x86/include/asm/hvm/save.h:1-149`
- `xen/arch/x86/include/asm/hvm/svm.h:1-72`

## a. Sizes, counts, and indices from a guest
- Checked `emulate.h:124` (`hvmemul_cache_destroy` loops over `ARRAY_SIZE(v->arch.hvm.hvm_io.mmio_cache)`).
- Checked `hvm.h:351-362` (`hvm_virtual_to_linear_addr` forwards `offset`/`bytes` verbatim to `hvm_vcpu_virtual_to_linear`), `hvm.h:473-483` (`hvm_update_guest_cr`/`cr3` pass constant CR indices), `hvm.h:539-575` (`hvm_inject_*` pass bounded vectors/lengths to `struct x86_event`), and `hvm.h:612-616` (`hvm_get_insn_bytes` copies `MAX_INST_LEN`=15 bytes into 16-byte `insn_buf` on SVM).
- Checked `nestedhvm.h:72-78` (`nestedhvm_set_cr` indexes `nvcpu.guest_cr[5]` with caller constants `0` and `4` from `hvm.c:2394,2519`).
- Checked `save.h:30-98` (`hvm_save_entry`, `hvm_get_entry`, `_hvm_load_entry`, `hvm_load_instance` rely on `hvm_load` bounds check `save.c:329` and `_hvm_check_entry`, and are dom0-only).
- Checked `svm.h:43-62` (`cpu_has_svm_feature` shifts `1u << feat` only with macro constants `0..29`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in chunk: `emulate.h:125` (constant loop over 3-element `mmio_cache`), `nestedhvm.h:77` (`guest_cr[cr]` with compile-time constants 0 or 4), `save.h:51,68,95` (`h->data[h->cur]` on dom0-only restore buffer), `hvm.h:520` (`params[HVM_PARAM_VIRIDIAN]` constant index).
- No guest-controlled array index exists in these headers.
- Leads produced: none.

## c. Guest memory double fetch and guest handle copies
- Checked all five headers for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or direct guest memory dereferences: none appear in any function or macro in the chunk.
- Indirect guest-memory read in callee `vmx_vcpu_emulate_ve` (`vmx.c:2540` reading `veinfo->semaphore`) is relevant to return-value handling in `altp2m_vcpu_emulate_ve` (`hvm.h:732-740`), tracked under class f.
- Leads produced: none.

## d. Locking, RCU, and teardown races / UAF
- Checked `emulate.h:120-127` (`hvmemul_cache_destroy` uses `XVFREE` which zeroes pointers before `xvfree`, safe under idempotent teardown in `hvm_domain_relinquish_resources` and `hvm_vcpu_initialise` failure).
- Checked all inline wrappers in `hvm.h`, `nestedhvm.h`, `save.h`, and `svm.h`: none acquire/drop locks, manage RCU read sections, or hold pointers across unlock boundaries; `hvm_funcs` is populated once at boot before SMP and devirtualized via alternatives.
- Leads produced: none.

## e. Reference counts
- Checked all 76 functions and macros in the chunk for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, and grant references: none take or release references directly.
- Leads produced: none.

## f. Error paths leaving state half-updated (and discarded failure returns)
- Checked all non-void inline wrappers and callbacks in `hvm.h`, `emulate.h`, `nestedhvm.h`, `save.h`, and `svm.h` for propagated error/boolean return values.
- Found `altp2m_vcpu_emulate_ve` (`hvm.h:732-740`) calling `alternative_vcall(hvm_funcs.altp2m_vcpu_emulate_ve, v)` and returning `true` unconditionally, discarding `false` returned by `vmx_vcpu_emulate_ve` (`vmx.c:2529-2564`) when `#VE` is not injected (`!veinfo_pg` or `veinfo->semaphore != 0`), causing `hvm_hap_nested_page_fault` (`hvm.c:1971`) to abort fault handling without injecting `#VE` or calling `p2m_mem_access_check`.
- Verified all other 16 `alternative_vcall` sites in `hvm.h` invoke `void`-returning hooks.
- Leads produced: `X44-0067-01`.

## g. Hypercall continuations and preemption
- Checked all 76 functions and macros in the chunk: none implement loops over guest-controlled counts, hypercall continuations, or unbounded work (`hvmemul_cache_destroy` iterates 3 fixed elements).
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and panic/`#UD` paths
- Checked `emulate.h:135-138` (`hvmemul_cache_disabled` only used inside `ASSERT()`, not built in release).
- Checked `hvm.h:462` (`ASSERT(v == current)` in `hvm_guest_x86_mode`): verified all 6 callers (`emulate.c:2561,3046`, `hvm.c:3938`, `viridian.c:909`, `hypercall.c:109,202`) pass `current`.
- Checked `hvm.h:889-959` (`ASSERT_UNREACHABLE()` stubs): all are inside `#else /* CONFIG_HVM */` and not built (`CONFIG_HVM=y`).
- Checked every `alternative_call`/`alternative_vcall` in `hvm.h` against both `vmx_function_table` and `svm_function_table` because `apply_alt_calls()` (`alternative.c:441-449`) seals NULL pointers with `ud2a` (`#UD` host crash). Found `hvm_pi_update_irte` (`hvm.h:836-840`) invokes `alternative_call(hvm_funcs.pi_update_irte, ...)` without checking for NULL while AMD SVM leaves `.pi_update_irte` NULL and never clears `iommu_intpost`.
- Leads produced: `X44-0067-02`.

## i. Uninitialized data copied to a guest
- Checked `hvm.h:539-575` (`hvm_inject_exception`, `hvm_inject_hw_exception`, `hvm_inject_page_fault`): all construct `struct x86_event` with C designated initializers, zeroing omitted fields including the `cr2`/`pending_dbg` union and `insn_len`.
- Checked `save.h` and `hvm_get_nonreg_state`: no guest copies occur inside the headers (`hvm_get_nonreg_state` is also not built).
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH and VMX/SVM differences, other-vCPU state
- Checked `hvm.h:618-643` (`hvm_sanitize_regs_fields`): clears upper 32 bits of the 8 legacy GPRs plus `rip`, `rflags`, and `rsp` on compat VM exits on both VMX (`vmx.c:4191`) and SVM (`svm.c:2516`).
- Checked VMX vs SVM hook presence for all `hvm_funcs.*` wrappers in `hvm.h`: `update_host_cr3`, `domain_creation_finished`, `get_insn_bytes`, `cpu_up`, `cpu_down`, `altp2m_vcpu_*`, `vmtrace_*`, `get/set_nonreg_state`, `update_vlapic_mode`, and `sync_pir_to_irr` all null-check their function pointers; `pi_update_irte` (`hvm.h:836-840`) does not, leaving an AMD SVM vs Intel VMX asymmetry when `iommu=intpost` is set.
- Checked `hvm.h:815-820` (`arch_vcpu_block` macro): properly guards `is_hvm_domain(d_) && d_->arch.hvm.pi_ops.vcpu_block`.
- Leads produced: `X44-0067-02`.

## k. XSM checks for stub domains and driver domains
- Checked domctl/HVMOP entry points reaching wrappers in `hvm.h` and `save.h`:
  - `XEN_DOMCTL_monitor_op`, `XEN_DOMCTL_unpausedomain`, `XEN_DOMCTL_set_cpu_policy`, `XEN_DOMCTL_vmtrace_op`, `XEN_DOMCTL_sethvmcontext` all enforce `xsm_domctl(XSM_PRIV, ...)` (dom0-only under dummy XSM).
  - `HVM_PARAM_ALTP2M` in `hvm_set_param` enforces `xsm_hvm_param_altp2mhvm(XSM_PRIV, d)` (`hvm.c:4287`).
  - `XEN_DOMCTL_bind_pt_irq` / `XEN_DOMCTL_unbind_pt_irq` intentionally allow stub domains via `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` (`xen/arch/x86/domctl.c:624`) and reach `hvm_pi_update_irte` (tracked under `X44-0067-02`).
- Leads produced: none (XSM policy itself matches Xen design; crash in `hvm_pi_update_irte` is tracked in `X44-0067-02`).

## l. Chunk XSA history (`hvm.h`: XSA-60, XSA-156, XSA-454)
- `XSA-60` (`1c84d0467351`, removed `set_uc_mode` hook from `hvm_function_table`): verified `set_uc_mode` hook remains absent from `struct hvm_function_table`; `hvm_is_in_uc_mode` (`hvm.h:398-399`) only guards `d->arch.hvm.vmx.in_uc_mode` with `using_vmx()`.
- `XSA-156` (`bd2239d9fa97`, `HVM_TRAP_MASK` always intercepting `#DB` and `#AC`): verified `hvm.h:591-594` still intercepts `X86_EXC_DB`, `X86_EXC_AC`, and `X86_EXC_MC`.
- `XSA-454` (`6a98383b0877`, `hvm_sanitize_regs_fields` clipping upper 32 bits of GPRs on 32-bit HVM VM exits): verified `hvm.h:618-643` clips all 8 legacy GPRs, `rip`, `rflags`, and `rsp` on both VMX and SVM compat exits; `#ifndef NDEBUG` poison block compiles out in release builds.
- Leads produced: none.
