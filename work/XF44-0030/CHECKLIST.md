# Bug-Class Checklist: Chunk X44-0030 (tree r44)

Scope covered:
- `xen/arch/x86/hvm/asid.c:1-150` (`hvm_asid_init`, `hvm_asid_flush_vcpu_asid`, `hvm_asid_flush_vcpu`, `hvm_asid_flush_core`, `hvm_asid_handle_vmenter`)
- `xen/arch/x86/hvm/domain.c:1-335` (`check_segment`, `arch_set_info_hvm_guest`)

Reachability check against `scope.tsv`:
- `scope.tsv` assigns class `G` to both files with the generic directory note `"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"`.
- `xen/arch/x86/hvm/asid.c` is class `G`: `hvm_asid_handle_vmenter`, `hvm_asid_flush_core`, `hvm_asid_flush_vcpu`, and `hvm_asid_flush_vcpu_asid` are reached by every HVM and PVH qube (including HVM driver domains such as `sys-net` and `sys-usb`). `hvm_asid_init` is called only on host boot, AP online (`smpboot.c:222`), and ACPI S3 resume (`acpi/power.c:301`, `enable_nonboot_cpus`), though it directly resets the per-CPU ASID generation state isolating HVM/PVH guests. Nested HVM paths (`nv_n2asid`, `nestedhvm_flushtlb_ipi`, `np2m_schedule`) are off by default (`qubes-core-admin/templates/libvirt/xen.xml:25-27`).
- `xen/arch/x86/hvm/domain.c` is class `G`, but the generic note misstates the entry mechanism: `arch_set_info_hvm_guest` and `check_segment` are not reached via VM-exit emulation, CPUID/MSR/FPU handling, or the instruction emulator; they are reached directly by any HVM or PVH guest via the `HYPERVISOR_vcpu_op(VCPUOP_initialise, ...)` hypercall (`xen/arch/x86/domain.c:1638` and `xen/common/compat/domain.c:64`) on any uninitialized vCPU (default `vcpus = 2` in Qubes, plus HVM guests can reset vCPUs via vLAPIC INIT IPI). PV64 stub domains cannot reach either file (`is_hvm_vcpu(v)` is false).

## a. Sizes, counts and indices from a guest
- `xen/arch/x86/hvm/asid.c:56-57,111,119-128`: Checked `data->max_asid = nasids - 1` (`unsigned int`). When `nasids == 0`, unsigned wrap yields `UINT32_MAX`, but `asid.c:57` sets `data->disabled = !opt_asid_enabled || (nasids <= 1)` and `asid.c:111` branches to `disabled:` before `max_asid` or `next_asid` is used. Whenever `!data->disabled`, `nasids >= 2`, so `1 <= data->max_asid <= UINT32_MAX - 1` and `data->next_asid++` (`asid.c:128`) cannot overflow `uint32_t` to `0`. Checked `++data->core_asid_generation` (`asid.c:93`): 64-bit wrap-to-zero disables ASIDs at `asid.c:102`.
- `xen/arch/x86/hvm/domain.c:112,125-128,150-158,199-202,250-253`: Checked all padding fields (`ctx->pad`, `x86_32.pad1`, `x86_32.pad2[0..2]`, `segment_register.pad` at `domain.c:21`) are verified zero. Checked `limit = (limit << 12) | 0xfff` (`domain.c:152`) on `uint32_t`: if `cs.g == 1` and `cs.limit > 0xfffff`, the left shift drops the top 12 bits, affecting only the EIP range check against `regs->eip` (never host memory bounds). Checked `regs->cr0` and `regs->cr3` (`domain.c:199-200,250-251`): neither `HVM_CR0_GUEST_RESERVED_BITS` / upper 32 bits of `x86_64.cr0` nor `cr3 >> maxphysaddr` is checked (causes own-domain VM-entry failure on HAP; related partial-state issue in `X44-0030-03`).
- Leads produced: `X44-0030-03` (related unchecked `cr0`/error ordering).

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `xen/arch/x86/hvm/asid.c:49-140`: No guest-controlled array indexing (`this_cpu(hvm_asid_data)` is indexed by physical CPU).
- `xen/arch/x86/hvm/domain.c:18-325`: No guest-controlled array indexing. All array accesses use compile-time constants (`pad2[0..2]` at `domain.c:126-128`, `guest_cr[0]`, `guest_cr[3]`, `guest_cr[4]` at `domain.c:199-201,250-252`, `d->vcpu[0]` at `domain.c:314`). `switch (ctx->mode)` (`domain.c:115`) has two enum cases (`0`, `1`) and returns `-EINVAL` in `default:`.
- Leads produced: none.

## c. Guest memory read twice (double fetch) and unchecked guest handles
- `xen/arch/x86/hvm/asid.c:1-150`: No guest memory accesses or guest handles.
- `xen/arch/x86/hvm/domain.c:18-325`: No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest handles inside the chunk. Callers (`xen/arch/x86/domain.c:1634` and `xen/common/compat/domain.c:60`) perform a single `copy_from_guest(&ctxt, arg, 1)` into a stack-local `struct vcpu_hvm_context` and pass `&ctxt` to `arch_set_info_hvm_guest`.
- Leads produced: none.

## d. Locking, RCU, races with vCPU or domain teardown, use after free
- `xen/arch/x86/hvm/asid.c:51-140`: Checked per-CPU `hvm_asid_data` synchronization. `hvm_asid_handle_vmenter` runs with IRQs disabled (`svm/entry.S:38`, `vmx/entry.S`). `asid->generation` uses `read_atomic`/`write_atomic` (`asid.c:77,115,129`) to coordinate with remote `hvm_asid_flush_vcpu` calls (`hap.c:753` + IPI). Checked `hvm_asid_flush_core` (`asid.c:86-103`) called from `switch_cr3_cr4` (IRQs disabled) and `flush_area_local` / `np2m_schedule`: even if an IRQ preempts an increment in hypervisor context, no guest runs during the IRQ so all prior vCPU generations remain strictly less than the resulting generation. Checked `hvm_asid_init` (`asid.c:51-73`) across ACPI S3 suspend/resume (`acpi/power.c:301`, `enable_nonboot_cpus`) and CPU offline/online (`smpboot.c:222`, `percpu.c:85-88`): `hvm_asid_init` unconditionally resets `data->core_asid_generation = 1` and `data->next_asid = 1`, while AMD SVM's `svm_cpu_down` (`svm.c:102-105`) and `svm_cpu_dead` (`svm.c:1367-1391`) leave existing vCPUs' `launch_core` and `(n1asid.generation, n1asid.asid)` intact, breaking generation monotonicity and allowing cross-domain ASID reuse without a TLB flush.
- `xen/arch/x86/hvm/domain.c:103-325`: Both guest callers (`arch/x86/domain.c:1637-1639`, `common/compat/domain.c:63-65`) hold `domain_lock(d)` across `v->is_initialised` and `arch_set_info_hvm_guest`, serializing against concurrent `VCPUOP_initialise`, `VCPUOP_up` (`common/domain.c:2179`), `vcpu_reset` (`common/domain.c:1821`), and `hvm_vcpu_reset_state` (`hvm.c:3966`). Checked lock ordering at `domain.c:286` (`hvm_update_guest_cr(v, 3)` -> `vmx_vmcs_enter(v)` `vmcs_lock` -> `vmx_load_pdptrs` `p2m_lock`) vs `domain.c:317` (`paging_update_paging_modes` -> `get_gfn` `p2m_write_lock` -> `paging_lock` -> `vmx_vmcs_enter(v)` `vmcs_lock` -> recursive `p2m_write_lock`): `v` is uninitialized/paused so no concurrent guest path takes `v`'s `vmcs_lock` under `p2m_lock`, and `mm_write_locked_by_me` (`mm-locks.h:131`) permits recursion without tripping `_check_lock_level`.
- Leads produced: `X44-0030-01`.

## e. Reference counts
- `xen/arch/x86/hvm/asid.c:1-150`: No page, domain, RCU, or grant reference counts.
- `xen/arch/x86/hvm/domain.c:286,290-304,317`: Checked `get_page_from_gfn` at `domain.c:293-303` (under `paging_mode_shadow(v->domain)`): if `page` is non-NULL it is stored in `v->arch.guest_table`; if NULL it returns `-EINVAL` without leaking a reference, **but** `v->arch.hvm.guest_cr[0]` was already written with `X86_CR0_PG` at `domain.c:199,250`, so on `CONFIG_SHADOW_PAGING=y` builds a subsequent vLAPIC SIPI (`hvm_vcpu_reset_state`, `hvm.c:3973-3974`) calls `put_page(pagetable_get_page(pagetable_null()))` = `put_page(mfn_to_page(0))`. Checked callees `vmx_load_pdptrs` (`vmx.c:1650,1681`, called via `domain.c:286`) and `hap_update_paging_modes` (`hap.c:790,811`, called via `domain.c:317`): both release their page/gfn references on every path.
- Leads produced: `X44-0030-03`.

## f. Error paths that leave state half-updated
- `xen/arch/x86/hvm/asid.c:105-140`: Checked `disabled:` path on generation wrap (`asid.c:119-125,137-139`): sets `asid->asid = 0` and returns `0`; both SVM (`svm/asid.c:39-45`) and VMX (`vmx.c:4958-4974`) handle `asid == 0` by disabling ASID/VPID caching and flushing TLB.
- `xen/arch/x86/hvm/domain.c:188-203,239-254,265-305`: `arch_set_info_hvm_guest` mutates `v->arch.user_regs`, `v->arch.hvm.guest_cr[0,3,4]`, and `v->arch.hvm.guest_efer` (and forces `EFER_LMA` at `domain.c:265-266`) before validating CR4 (`domain.c:268-275`), EFER (`domain.c:277-283`), and shadow CR3 (`domain.c:290-304`, after `hvm_update_guest_cr(0/3/4)` and `hvm_update_guest_efer` at `domain.c:285-288` have already updated the VMCS/VMCB). On error, `v->is_initialised` remains `0` while `v->arch` retains unvalidated guest values (reaching `put_page(mfn_to_page(0))` via `hvm_vcpu_reset_state` on `CONFIG_SHADOW_PAGING=y` builds).
- Leads produced: `X44-0030-03`.

## g. Hypercall continuations and preemption
- `xen/arch/x86/hvm/asid.c:1-150`: All five functions are O(1) with no loops and no continuation handling.
- `xen/arch/x86/hvm/domain.c:1-335`: Both functions are O(1) with no loops and never return `-ERESTART`.
- Leads produced: none.

## h. Checks existing only as `ASSERT()`, and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- `xen/arch/x86/hvm/asid.c:53-66,86-140`: No `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` in the file. Checked `static int8_t __ro_after_init g_disabled = -1` (`asid.c:53`): written only once on BSP boot when `g_disabled < 0` (`asid.c:61`), never written post-init on AP online or S3 resume because `g_disabled >= 0` (`asid.c:59`).
- `xen/arch/x86/hvm/domain.c:94-97,188-317`: `check_segment` default case has `ASSERT_UNREACHABLE(); return -EINVAL;` (`domain.c:95-96`) and is only called with `x86_seg_{cs,ds,ss,es,tr}` (`domain.c:139-143`). Missing CR0/CR3/EFER.LMA/RFLAGS.VM/segment consistency checks in `check_segment` and `arch_set_info_hvm_guest` can cause `vmx_load_pdptrs` (`vmx.c:1659`), `vmx_failed_vmentry` (`vmx.c:4010`), or `VMEXIT_INVALID` (`svm.c:2620`) to call `domain_crash(curr->domain)`, affecting only the calling guest. On `CONFIG_SHADOW_PAGING=y` builds, the partial-state error path reaches `put_page(mfn_to_page(0))` `BUG_ON` (`X44-0030-03`).
- Leads produced: `X44-0030-03` (non-Qubes shadow builds only).

## i. Data copied to a guest not fully initialized (and cross-domain register state leakage)
- `xen/arch/x86/hvm/asid.c:1-150`: No structures copied to guest memory. `hvm_asid_init` generation reset enables cross-domain TLB confusion on AMD SVM (`X44-0030-01`).
- `xen/arch/x86/hvm/domain.c:103-325`: No structures copied to guest memory. However, `arch_set_info_hvm_guest` (`domain.c:268-287`) permits a guest to set `X86_CR4_PKE` on a vCPU whose `v->arch.xcr0_accum` is `0` (`xstate_alloc_save_area`, `xstate.c:573`) without setting `X86_XCR0_PKRU` in `v->arch.xcr0_accum`. Because `fpu_xrstor` (`i387.c:31`) sets `XCR0 = v->arch.xcr0_accum | XSTATE_FP_SSE`, `XRSTOR` leaves the hardware `PKRU` register from the previous HVM/PVH domain unscrubbed, and `RDPKRU` (gated only on `CR4.PKE`, not `XCR0.PKRU`) leaks that register value directly to the guest; `WRPKRU`/`RDPKRU` also gives two HVM/PVH domains an unsaved 32-bit cross-domain covert channel.
- Leads produced: `X44-0030-02`.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- `xen/arch/x86/hvm/asid.c:51-140`: HVM/PVH only. Compared Intel VMX vs AMD SVM behavior across `hvm_asid_init`: VMX's `vmx_cpu_down` (`vmcs.c:817-836`) clears all VMCSes on `active_vmcs_list` (`active_cpu = -1`), forcing `vmx_do_resume` (`vmcs.c:1906`) to call `hvm_asid_flush_vcpu(v)`, whereas AMD SVM's `svm_cpu_down` (`svm.c:102-105`) only clears `EFER_SVME` and leaves `launch_core` intact, exposing AMD SVM hosts (both HVM and PVH guests) to cross-domain ASID reuse (`X44-0030-01`).
- `xen/arch/x86/hvm/domain.c:103-325`: Checked 32-bit compat caller `compat_common_vcpu_op` (`common/compat/domain.c:56-65`): `struct vcpu_hvm_context` uses fixed-width types and explicit padding (`pad`, `pad1`, `pad2[3]`) with identical 128-byte layout in 32-bit and 64-bit ABIs. Checked cross-vCPU state initialization: `arch_set_info_hvm_guest` initializes another vCPU `v` (`v != current`) and writes `v->arch.hvm.guest_cr[4]` directly without the `X86_XCR0_PKRU` fixup that `hvm_set_cr4` (`hvm.c:2540-2554`) performs on `current` (affecting both HVM and PVH guests, in both `VCPU_HVM_MODE_32B` and `VCPU_HVM_MODE_64B`). Checked `d->vcpu[0]->arch.hvm.cache_tsc_offset` (`domain.c:314`): `d->vcpu[0]` is always allocated before any other vCPU.
- Leads produced: `X44-0030-01`, `X44-0030-02`.

## k. XSM checks for stub domains and driver domains
- `xen/arch/x86/hvm/asid.c:1-150`: Internal hypervisor helpers, no hypercall or XSM check site.
- `xen/arch/x86/hvm/domain.c:103-325`: `VCPUOP_initialise` in `do_vcpu_op` (`arch/x86/domain.c:1672`) and `compat_common_vcpu_op` (`common/compat/domain.c:45`) operates strictly on `current->domain` (`v = domain_vcpu(d, vcpuid)`). A stub domain or driver domain cannot initialize another domain's vCPU via this path; no XSM bypass.
- Leads produced: none.

## l. Chunk's own XSA history
- `xsa-history.tsv` lists no prior XSAs (`-`) for `xen/arch/x86/hvm/asid.c` or `xen/arch/x86/hvm/domain.c`.
- Cross-checked related XSA bug classes in adjacent HVM code:
  - XSA-220 (commit `de20bb6c4f65`, 2017-06-20, `"x86: avoid leaking PKRU and BND* between vCPU-s"`) patched `hvm_set_cr4` (`hvm.c:2540-2554`) to force `X86_XCR0_PKRU` into `v->arch.xcr0_accum` when `CR4.PKE` is set, because `PKRU` is XSAVE-managed but not XSAVE-enabled. That fix omitted `arch_set_info_hvm_guest` (`domain.c:268-287`), leaving XSA-220 bypassable via `VCPUOP_initialise` (`X44-0030-02`).
  - Commit `2f5d40aab98f` (2011-01-07) removed the already-initialized check from `hvm_asid_init` under the false assumption that all vCPUs migrate off a downed CPU and flush their ASID generation (`X44-0030-01`).
- Leads produced: `X44-0030-01`, `X44-0030-02`, `X44-0030-03`.
