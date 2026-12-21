# Bug-Class Audit Checklist: X44-0047

Chunk: `X44-0047` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | `xen/arch/x86/hvm/svm/svm.c:1464-2498` (29 functions, 1035 lines)

## Reachability Note Check (`scope.tsv`)

`scope.tsv` describes `xen/arch/x86/hvm/svm/svm.c` as:
> HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default

Verification against chunk `X44-0047`:
- **Additional reachability not mentioned in `scope.tsv`:** `svm_load_segs()` (`svm.c:1465-1506`) is reached by **PV64 guests** (which in Qubes OS includes PV64 Linux stub domains on AMD hosts) via `load_segments()` (`xen/arch/x86/domain.c:1829`).
- **Unreachable (boot/hotplug/S3-only) subset:** `_svm_cpu_up()` (`1509-1558`), `svm_cpu_up()` (`1560-1563`), `start_svm()` (`2432-2485`), and `svm_fill_funcs()` (`2487-2498`) are boot/AP-bringup/S3/dom0-hotplug only and cannot be triggered by any untrusted domain.
- **Feature-gated paths:** `svm_vmexit_do_vmrun()`, `nsvm_get_nvmcb_page()`, `svm_vmexit_do_vmload()`, `svm_vmexit_do_vmsave()`, and `svm_invlpga_intercept()` require `EFER.SVME` (nested SVM, disabled by default in Qubes via `qubes-core-admin/templates/libvirt/xen.xml:25-27` and `tools/libs/light/libxl_create.c:468`). `svm_get_pending_event()` requires `vm_event` monitor `next_interrupt_enabled` (off by default). `svm_wbinvd_intercept()` only executes `flush_all(FLUSH_CACHE_EVICT)` when `cache_flush_permitted(current->domain)` holds (PCI/IO passthrough driver domains such as `sys-net`/`sys-usb`, not plain AppVMs).

---

## Per-Class Pass

### (a) Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `svm_load_segs()` (`svm.c:1493,1497`): `ldt_ents * 8 - 1` when `ldt_ents != 0`. Callers validate `ldt_ents <= 8192` (`xen/arch/x86/mm.c:3841` and `xen/arch/x86/domain.c:1233`), so `ldt_ents * 8 - 1` is bounded in `[7, 65535]` with no unsigned wrap or 16-bit/20-bit limit truncation.
- Checked `svm_vmexit_do_cr_access()` (`svm.c:1643-1648`): `cr = vmcb->exitcode - VMEXIT_CR0_READ` where caller (`svm.c:2883-2884`) restricts `exitcode` to `VMEXIT_CR0_READ..VMEXIT_CR15_WRITE` (`0..31`); `dir = (cr > 15)`, `cr &= 0xf`, `gp = vmcb->ei.mov_cr.gpr` (4-bit bitfield `0..15`, `vmcb.h:453`). `vmcb->nextrip - vmcb->rip` is passed to `__update_guest_eip()` (`svm.c:77-89`) which rejects `inst_len > MAX_INST_LEN`.
- Checked `svm_msr_read_intercept()` (`svm.c:1827-1832`): `msr - MSR_AMD_OSVW_ID_LENGTH` is `0` or `1` architecturally (only reachable after `case MSR_AMD_OSVW_ID_LENGTH: case MSR_AMD_OSVW_STATUS:`), within `d->arch.hvm.svm.osvw.raw[2]` (`svm-types.h:12`). Speculative out-of-bounds indexing is tracked under class (b).
- Checked `svm_msr_write_intercept()` (`svm.c:1994`): `MSR_K8_VM_HSAVE_PA` checks `(msr_content & ~PAGE_MASK) || msr_content > 0xfd00000000ULL`.
- Checked `svm_is_erratum_383()` (`svm.c:2245`): loop bound `this_cpu(nr_mce_banks)` is populated from hardware `MSR_IA32_MCG_CAP` (`mce.c:645`, 8-bit field `0..255`), not guest-controlled.
- Checked `svm_invlpga_intercept()` (`svm.c:2290-2293`): guest `asid` is only compared against `0` to pick between Xen-managed `n1asid.asid` and `nv_n2asid.asid`; guest value is never passed directly to hardware `invlpga`.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Grepped all `[` array accesses in `svm.c:1464-2498`:
  1. `_svm_cpu_up()` (`svm.c:1514`): `&cpu_data[cpu]` where `cpu = smp_processor_id()` (not guest-controlled; boot/hotplug only).
  2. `svm_msr_read_intercept()` (`svm.c:1831`):
     `*msr_content = d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH];`
     Here `msr` is the 32-bit guest `ECX` value. Disassembly of the Qubes `r44` release build (`build-r44/xen/arch/x86/hvm/svm/svm.o`, built with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`) confirms GCC emits `lea 0x3ffefec0(%rcx),%eax; cmp $0x1,%eax; ja ...; testb $0x2,0x599(%rdx); je ...; mov 0x3d8(%r8,%rax,8),%rax` with no `array_index_nospec()` / `sbb`+`and` masking. By contrast, Xen's own MSR read handlers in `xen/arch/x86/hvm/hvm.c:3595,3602,3612` (MTRR fixed/var MSRs, including the 2-element `case MSR_MTRRfix16K_80000: case MSR_MTRRfix16K_A0000:`) and `xen/arch/x86/msr.c:360` (`MSR_AMD64_DR0..3_ADDRESS_MASK`) wrap `msr - BASE` in `array_index_nospec()`.
- Leads produced: `X44-0047-02`.

### (c) Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest`/`copy_to_guest`
- Grepped chunk for `copy_`, `guest_handle`, `hvm_copy`, and direct guest pointer dereferences: none directly in `svm.c:1464-2498`.
- Checked indirect guest page accesses via `nsvm_get_nvmcb_page()` (`svm.c:2138-2160`): calls `nestedsvm_vmcb_map(v, vmcbaddr)` (which maps the guest frame via `hvm_map_guest_frame_rw` and caches `nv->nv_vvmcx` / `nv->nv_vvmcxaddr`) and then separately calls `get_page_from_gfn(v->domain, nv->nv_vvmcxaddr >> PAGE_SHIFT, &p2mt, P2M_ALLOC | P2M_UNSHARE)`. While `svm_vmload_pa()`/`svm_vmsave_pa()` operate on the freshly pinned `page` from `get_page_from_gfn`, the `nestedsvm_vmcb_map()` call corrupts/nulls `nv->nv_vvmcx` when called from L2 guestmode (tracked under `X44-0047-01`). Also, `svm_get_insn_len()` fetches guest instruction bytes safely via `hvmemul_insn_fetch()`.
- Leads produced: none directly for double fetch; `nsvm_get_nvmcb_page` mapping defect is in `X44-0047-01`.

### (d) Locking, lock order, RCU, races with vCPU or domain teardown, use-after-free
- Checked all functions in `svm.c:1464-2498` for lock acquisitions and concurrent vCPU/domain state mutation:
  - `svm_load_segs()` (`svm.c:1465-1506`): runs during `__context_switch()` on the local pCPU with `per_cpu(host_vmcb_va, cpu)` and `this_cpu(gdt)`; no cross-CPU sharing.
  - `svm_do_nested_pgfault()` (`svm.c:1605,1630`): calls `p2m_get_gfn_type_access(p2m, _gfn(gfn), &p2mt, &p2ma, 0, NULL, 0)` with `locked=0`, so `gfn_lock_if(false, ...)` acquires no lock and needs no `put_gfn`.
  - `svm_msr_read_intercept()` (`svm.c:1683`) / `svm_msr_write_intercept()` (`svm.c:1873`) / `svm_get_reg()` (`svm.c:2345-2346`): `svm_sync_vmcb()` is only called for `v == current`.
  - `nsvm_get_nvmcb_page()` (`svm.c:2144`) called by `svm_vmexit_do_vmload()` (`svm.c:2179`) and `svm_vmexit_do_vmsave()` (`svm.c:2214`): when executed in nested L2 guestmode (`vcpu_guestmode == 1`), `nestedsvm_vmcb_map(v, vmcbaddr)` unmaps and drops `nv->nv_vvmcx` (setting it to `NULL` if mapping `vmcbaddr` fails) while L2 remains active, leaving a null/wrong `nv->nv_vvmcx` pointer that `svm_vmexit_handler()` (`svm.c:2554,2563`) unconditionally dereferences on the next L2 VMEXIT.
  - `svm_is_erratum_383()` (`svm.c:2252`): `flush_tlb_mask(v->domain->dirty_cpumask)` called on `current` with interrupts enabled (after `stgi` in `svm/entry.S:157`).
  - `svm_wbinvd_intercept()` (`svm.c:2270`): `flush_all(FLUSH_CACHE_EVICT)` called with interrupts enabled.
- Leads produced: `X44-0047-01`.

### (e) Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grant map counts)
- Audited every page reference acquisition and release in the chunk:
  - `nsvm_get_nvmcb_page()` (`svm.c:2148-2159`): `get_page_from_gfn()` returns `NULL` (no ref) or a ref-counted `page`; if `!p2m_is_ram(p2mt) || p2m_is_readonly(p2mt)`, `put_page(page)` is called before returning `NULL`; otherwise returns `page` with 1 ref.
  - `svm_vmexit_do_vmload()` (`svm.c:2179-2189`): calls `put_page(page)` immediately after `svm_vmload_pa(page_to_maddr(page))`.
  - `svm_vmexit_do_vmsave()` (`svm.c:2214-2224`): calls `put_page(page)` immediately after `svm_vmsave_pa(page_to_maddr(page))`.
  - `nestedsvm_vmcb_map()` called at `svm.c:2126,2144`: balances `hvm_map_guest_frame_rw(..., 1, ...)` and `hvm_unmap_guest_frame(..., 1)` on remap/teardown (`nsvm_vcpu_destroy`), though it mutates `nv->nv_vvmcx` unexpectedly from `nsvm_get_nvmcb_page()` (`X44-0047-01`).
- No page/domain reference count leak or underflow found in this chunk.
- Leads produced: none.

### (f) Error paths that leave state half-updated
- Checked all error paths in the chunk:
  - `nsvm_get_nvmcb_page()` (`svm.c:2144-2157`) -> `nestedsvm_vmcb_map()` (`nestedsvm.c:26-49`): when `nv->nv_vvmcx != NULL && nv->nv_vvmcxaddr != vmcbaddr`, `nestedsvm_vmcb_map()` unmaps the active `nv->nv_vvmcx` and sets `nv->nv_vvmcx = NULL` and `nv->nv_vvmcxaddr = INVALID_PADDR` *before* attempting `hvm_map_guest_frame_rw()` for the new `vmcbaddr`. If mapping fails (e.g. unmapped GPA), `nsvm_get_nvmcb_page()` returns `NULL`, `svm_vmexit_do_vmload()` / `svm_vmexit_do_vmsave()` injects `#GP`, and `nv->nv_vvmcx` is left `NULL` while the vCPU is still in nested guestmode (`vcpu_guestmode == 1`).
  - `svm_msr_write_intercept()` (`svm.c:1861-1887`): calls `svm_sync_vmcb(v, vmcb_needs_vmload)` before checking `is_canonical_address(msr_content)` (line 1886). If non-canonical, it returns `X86EMUL_EXCEPTION` (`#GP`) without modifying the VMCB; `vmcb_sync_state` is left `vmcb_needs_vmload` after saving live state into VMCB via `svm_vmsave_pa` (`svm.c:592-596`), which is safe (causes a redundant `vmload` of unchanged state on next `vmrun`).
  - `svm_do_msr_access()` (`svm.c:2047-2061`): only splits/writes `regs` and advances RIP when `rc == X86EMUL_OKAY`.
  - `svm_vmexit_do_cr_access()` (`svm.c:1648-1651`): only advances RIP when `rc == X86EMUL_OKAY`.
  - `svm_vmexit_do_rdtsc()` (`svm.c:2082-2097`): checks `extd.rdtscp` and `inst_len != 0` before updating RIP and `regs->rcx`.
- Leads produced: `X44-0047-01`.

### (g) Hypercall continuations and preemption
- No hypercall continuation logic, guest-controlled loops, or unbounded work exists in `svm.c:1464-2498`. The only loop in the chunk is `svm_is_erratum_383()` (`svm.c:2245`), bounded by `this_cpu(nr_mce_banks)` (hardware `MCG_CAP.COUNT`, at most 255).
- Leads produced: none.

### (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths reachable by a guest
- Audited every occurrence in `svm.c:1464-2498`:
  - `svm.c:1553`: `ASSERT(rdmsr(MSR_STAR) == XEN_MSR_STAR)` in `_svm_cpu_up()` (boot/hotplug only, unreachable by guests).
  - `svm.c:1620`: `ASSERT(nestedhvm_enabled(v->domain) && nestedhvm_vcpu_in_guestmode(v))` in `svm_do_nested_pgfault()` on `ret == -1`; verified `hvm_hap_nested_page_fault()` (`hvm.c:1827-1851`) only returns `-1` inside `if (nestedhvm_enabled(currd) && nestedhvm_vcpu_in_guestmode(curr) && nestedhvm_paging_mode_hap(curr))`.
  - `svm.c:1635`: `domain_crash(v->domain)` in `svm_do_nested_pgfault()` on unhandled NPF error — crashes only the faulting guest domain itself.
  - `svm.c:2263`: `domain_crash(v->domain)` in `svm_vmexit_mce_intercept()` on AMD erratum 383 — crashes only the offending guest domain itself.
  - `svm.c:2352,2371`: `domain_crash(d)` in `svm_get_reg()` / `svm_set_reg()` on unexpected register — checked all callers (`msr.c:197-200,251-254,263-266,488-492,561-564,586-598`, `traps.c:185`, `domctl.c:1572`); on AMD, `pks` and `mpx` are not exposed (`cpu-policy.c:820-834`), and `MSR_SPEC_CTRL` / `MSR_SHADOW_GS_BASE` are handled; even on misconfiguration, crashes only `d`.
  - Indirect crash: `nsvm_get_nvmcb_page()` nulling `nv->nv_vvmcx` while in L2 guestmode causes an unconditional NULL dereference panic in Xen (`svm.c:2563`) on the next L2 VMEXIT (`X44-0047-01`).
- Leads produced: `X44-0047-01`.

### (i) Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked all outputs written to guest registers or guest memory in the chunk:
  - `svm_do_nested_pgfault()` (`svm.c:1597-1612`): trace struct `_d` (`uint64_t gpa, mfn; uint32_t qualification, p2mt;`) has no padding and all four fields are assigned; additionally `CONFIG_TRACEBUFFER` is disabled in Qubes `xen/.config`.
  - `svm_msr_read_intercept()` (`svm.c:1662-1851`): every `X86EMUL_OKAY` branch assigns the full 64-bit `*msr_content` (and `svm_do_msr_access()` pre-initializes `msr_content = 0` at line 2049).
  - `svm_vmexit_do_rdtsc()` (`svm.c:2094-2097`): writes 32-bit `tsc_aux` zero-extended to 64-bit `regs->rcx` and writes `eax`/`edx` via `hvm_rdtsc_intercept()`.
  - `svm_vmexit_do_vmsave()` (`svm.c:2223`): hardware `vmsave` writes only defined VMCB fields of the guest's current CPU state into the guest page.
  - `svm_get_pending_event()` (`svm.c:2318-2331`): populates `vector`, `type`, `error_code` (`hvm_get_pending_event()` sets `cr2`, `hvm.c:516`); consumed only internally by `hvm_monitor_interrupt()` when `vm_event` is active.
- Leads produced: none.

### (j) 32-bit compat translation; differences between PV, HVM, and PVH paths; state of other vCPUs
- `svm_load_segs()` (`svm.c:1465-1506`): guarded by `#ifdef CONFIG_PV` and `if (!compat)` in `load_segments()` (`domain.c:1815,1828`); `CONFIG_PV32` is off in Qubes. Reached by PV64 stub domains on AMD; handles only `current` vCPU's segment bases and LDT.
- `svm_do_msr_access()`, `svm_vmexit_do_cr_access()`, `svm_vmexit_do_rdtsc()`, `svm_vmexit_do_hlt()`, `svm_vmexit_do_pause()`, `svm_vmexit_do_invalidate_cache()`: reached identically by HVM and PVH guests. Upper halves of 32-bit guest GPRs are cleared at entry to `svm_vmexit_handler()` (`hvm_invalidate_regs_fields` / XSA-454).
- `svm_get_reg()` (`svm.c:2333-2355`): handles both `v == curr` (calling `svm_sync_vmcb(v, vmcb_in_sync)` for `MSR_SHADOW_GS_BASE`) and remote `v != curr` (reading already-synced `vmcb->kerngsbase` or `vmcb->spec_ctrl`).
- `svm_dr_access()` (`svm.c:1654-1660`): accesses `vcpu_nestedhvm(v).nv_n1vmcx` rather than `v->arch.hvm.svm.vmcb`. In nested L2 guestmode when L1 does not intercept DR accesses, `__restore_debug_registers(nv_n1vmcx, v)` clears DR intercepts on `n1vmcb` instead of `n2vmcb`, leaving L2 looping on DR exits until an L1-intercepted exit occurs (non-security nested-SVM functional bug; scheduler still preempts the vCPU, no host or cross-domain impact).
- Leads produced: none.

### (k) XSM: privileged operations reachable by a stub domain or driver domain without the right `xsm_*` check
- No hypercall or domctl/sysctl entry points live in this chunk; all guest-reachable functions are VMEXIT or HVM/PV context-switch handlers.
- Checked `svm_wbinvd_intercept()` (`svm.c:2267-2271`): gated by `cache_flush_permitted(current->domain)` (`has_arch_io_resources(d) || has_arch_pdevs(d)`), which intentionally restricts host-wide `flush_all(FLUSH_CACHE_EVICT)` to PCI/IO passthrough domains (driver domains such as `sys-net`/`sys-usb` and dom0) and denies it to plain AppVMs and stub domains.
- Checked `svm_msr_read_intercept()` / `svm_msr_write_intercept()`: no privileged host MSR writes; `MSR_F10_BU_CFG` and `MSR_F10_BU_CFG2` writes are ignored after `rdmsr_safe` existence check; `msr_relaxed` (off by default for new domains via `libxl_x86.c:820`, on by default on restore via `libxl_create.c:2464`) returns 0 / discards writes after `rdmsr_safe`.
- Leads produced: none.

### (l) The chunk's own XSA history: checking fixed sites and same-class bugs
Reviewed all 12 XSAs in `xsa-history.tsv` for `xen/arch/x86/hvm/svm/svm.c`:
- **XSA-27** (`b3e024f31f5b`, NPT range type change): touched p2m/NPT helper outside this line range; `svm_do_nested_pgfault()` delegates to `hvm_hap_nested_page_fault()`.
- **XSA-110** (`28b4baacd599`, user-mode guest crash avoidance): `svm_crash_or_fault()` is above this chunk; checked all `domain_crash()` calls in chunk (`1635, 2263, 2352, 2371`), none are triggerable from guest user mode on valid instructions.
- **XSA-156** (`bd2239d9fa97`, `#AC`/`#DB` intercept): outside this chunk's line range.
- **XSA-191** (`04beafa8e6c6`, non-present segments): outside this chunk's line range (`svm_set_segment_register`).
- **XSA-196** (`920edccd41db`, software interrupt injection): outside this chunk's line range (`svm_inject_event`).
- **XSA-260** (`373d49693a6c`, MovSS/PopSS `#DB` suppression): outside this chunk's line range.
- **XSA-267** (`488efc29e4e9`, `#NM` in Xen): lazy FPU (`svm_fpu_dirty_intercept`) was removed in r44 (`3356d685db`).
- **XSA-269** (`ea0c08bc77fe` / `2a8a8e99feb9`, `MSR_IA32_DEBUGCTLMSR` reserved bits on VMX): checked `svm_msr_write_intercept()` (`svm.c:1933-1943`). On AMD SVM, `vmcb_set_debugctlmsr(vmcb, msr_content)` writes guest `msr_content` without reserved-bit masking, then enables `lbr_enable = 1` and disables MSR intercepts for `DEBUGCTLMSR` and `LAST{BRANCH,INT}{FROM,TO}IP` if `cpu_has_svm_lbrv`. Unlike Intel VMX (where reserved/BTS bits caused VM-entry failures or host BTS DMA corruption), AMD LBRV hardware virtualizes `DEBUGCTLMSR` in the VMCB and has no BTS/DS host DMA mechanism; reserved bits in `DEBUGCTLMSR` are MBZ/RAZ or `#GP` inside the guest on direct WRMSR and do not trigger host corruption or VMCB-invalid exits. Checked AMD vPMU dispatch (`svm.c:1811,1981`), gated on `vpmu_mode != XENPMU_MODE_OFF` (off by default in Qubes; downstream `vpmu_amd.c` issues were already audited in `XF44-0027`).
- **XSA-293** (`eccc170053e4`, PV `FSGSBASE` / `svm_load_segs()`): checked `svm_load_segs()` (`svm.c:1465-1506`) and its caller `load_segments()` (`domain.c:1828-1830`); `host_vmcb_va` is unconditionally mapped for `CONFIG_PV`, all segment bases are validated canonical, and `ldt_ents <= 8192`. Fix is complete.
- **XSA-348** (`e6ebd394385d`, avoiding `{svm,vmx}_do_resume`): outside this chunk's line range.
- **XSA-444** (`5d54282f984b`, AMD DR_MASK context switching asymmetry): checked `svm_dr_access()` (`svm.c:1654-1660`) and `__restore_debug_registers()` (`svm.c:301-338`). Hardware `MSR_AMD64_DR{0..3}_ADDRESS_MASK` are unconditionally restored whenever `boot_cpu_has(X86_FEATURE_DBEXT)`, regardless of guest `extd.dbext`. Fix is complete for L1/PV isolation (noted minor nested-L2 `n1vmcb` vs `n2vmcb` intercept bug under class (j)).
- **XSA-454** (`6a98383b0877`, clearing upper 32 bits of GPRs on 32-bit guest exit): applied at top of `svm_vmexit_handler()`, protecting all intercept handlers in this chunk.
- Leads produced: none new from XSA regression checks.
