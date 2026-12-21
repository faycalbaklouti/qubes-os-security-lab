# Bug-Class Checklist — X44-0071

Chunk: `X44-0071` | tree `r44` | class `G` | `xen/arch/x86/msr.c:1-713;xen/arch/x86/x86_emulate.c:1-37` | 6 functions

Note on `scope.tsv` reachability: `scope.tsv` describes both files as reached by every HVM or PVH qube. Both files are also reached by PV64 stub domains under Qubes OS defaults (`xen/arch/x86/pv/emul-priv-op.c:903,1072` calls `guest_rdmsr()`/`guest_wrmsr()`, and `pv_emulate_privileged_op()` at `emul-priv-op.c:1393` calls `x86_emulate()`, which is compiled via the wrapper `xen/arch/x86/x86_emulate.c`).

Note on `xen/arch/x86/x86_emulate.c:1-37`: contains no function definitions — only headers, three `#undef`s (`cmpxchg`, `cpuid`, `wbinvd`), a `cpu_has_amd_erratum(nr)` macro forwarding `&current_cpu_data`, and `#include "x86_emulate/x86_emulate.c"`. Checked across all classes below; the included implementation is audited in its own chunk.

---

## a. Sizes, counts, and indices from a guest
- Checked `guest_rdmsr_xen` (`msr.c:45-59`) and `guest_wrmsr_xen` (`msr.c:61-115`): unsigned `uint32_t` subtraction `idx - base` matches only exact `0`; `gmfn = val >> PAGE_SHIFT` and `page_index = val & (PAGE_SIZE - 1)` use unsigned `uint64_t`/`unsigned long`/`unsigned int` with `page_index > 0` rejected at `msr.c:77`.
- Checked `guest_rdmsr` (`msr.c:117-390`) and `guest_wrmsr` (`msr.c:417-703`):
  - `MSR_AMD64_DR0_ADDRESS_MASK` (`0xc0011027`) and `MSR_AMD64_DR1_ADDRESS_MASK ... MSR_AMD64_DR3_ADDRESS_MASK` (`0xc0011019`–`0xc001101b`) map to indices `0` and `1..3` within `msrs->dr_mask[4]` (`msr.c:359-362,673-676`).
  - Narrowing writes (`MSR_PKRS` at `msr.c:562`, `MSR_TSC_AUX` at `msr.c:627`, `MSR_AMD64_DR*_ADDRESS_MASK` at `msr.c:670`) reject any nonzero upper 32 bits via `val != (uint32_t)val`.
  - Reserved-bit checks on `MSR_SPEC_CTRL` (`msr.c:490`), `MSR_PRED_CMD` (`msr.c:498-502`), `MSR_FLUSH_CMD` (`msr.c:512`), `MSR_INTEL_MISC_FEATURES_ENABLES` (`msr.c:523-528`), `MSR_IA32_BNDCFGS` (`msr.c:576`, canonical + reserved), and `MSR_IA32_XSS` (`msr.c:606`, `val != 0`).
  - `MSR_VIRT_SPEC_CTRL` (`msr.c:640-656`) intentionally masks/ignores non-`SPEC_CTRL_SSBD` bits per AMD specification.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array indexing expression (`[`) in `msr.c` and `x86_emulate.c`:
  - Only two array accesses exist in the entire chunk: `msrs->dr_mask[...]` in `guest_rdmsr` (`msr.c:359-362`) and `guest_wrmsr` (`msr.c:673-676`).
  - Both wrap the guest-MSR-derived index with `array_index_nospec(..., ARRAY_SIZE(msrs->dr_mask))` (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y` in Qubes `xen/.config`).
- Checked downstream callees dispatched from `msr.c` (`guest_rdmsr_x2apic` uses `array_index_nospec`; `guest_rdmsr_viridian` / `guest_wrmsr_viridian` / `vmce_*` live in their own chunks).
- Leads produced: none.

## c. Guest memory reads / double fetch / `copy_from_guest` / `copy_to_guest`
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in `msr.c` or `x86_emulate.c`.
- Checked guest-page mapping in `guest_wrmsr_xen` (`msr.c:85-109`): resolves `gmfn` once via `get_page_from_gfn(d, gmfn, &t, P2M_ALLOC)`, verifies `get_page_type(page, PGT_writable_page)`, maps the pinned page with `__map_domain_page(page)`, writes the hypercall page with `init_hypercall_page(d, hypercall_page)` (pure writes: `memset` + fixed stubs, no reads from guest memory), and unmaps with `unmap_domain_page(hypercall_page)`.
- Checked `guest_wrmsr_xen` against `p2m_is_readonly(t)` / `p2m_ioreq_server` / `p2m_is_foreign(t)`: `CONFIG_MEM_SHARING` and `CONFIG_MEM_PAGING` are disabled in Qubes `.config`; `p2m_ram_ro` is not used by Qubes tools/QEMU; `p2m_map_foreign` requires `XSM_TARGET` privilege (`p2m_add_foreign`), which only dom0/privileged toolstack holds; `p2m_ioreq_server` (VRAM dirty tracking) is owned by the guest itself.
- Leads produced: none.

## d. Locking, RCU, races with vCPU/domain teardown, UAF
- Checked `init_vcpu_msr_policy` (`msr.c:33-43`): called once during `arch_vcpu_create` (`domain.c:529`) before the vCPU is runnable; `v->arch.msrs` is freed only in `arch_vcpu_create` error path (`domain.c:569`) or `arch_vcpu_destroy` (`domain.c:582`).
- Checked `guest_rdmsr` and `guest_wrmsr` concurrency:
  - Normal guest MSR traps always run with `v == current`, so per-vCPU fields in `v->arch.msrs` (`misc_features_enables`, `xss`, `tsc_aux`, `virt_spec_ctrl`, `spec_ctrl`, `dr_mask[]`) are mutated only by `current`, or when `v` is paused during migration/domctl (`hvm_save_cpu_msrs`, `hvm_load_cpu_msrs`, `XEN_DOMCTL_{get,set}_vcpu_msrs` with `vcpu_pause(v)`).
  - Checked `v == curr` guards before touching live hardware registers: `MSR_X2APIC_*` (`msr.c:257,567`), `MSR_AMD64_DR*_ADDRESS_MASK` (`msr.c:355,678`), `MSR_PRED_CMD` (`msr.c:504`), `MSR_FLUSH_CMD` (`msr.c:515`), `MSR_INTEL_MISC_FEATURES_ENABLES` (`msr.c:532`), `MSR_IA32_BNDCFGS` (`msr.c:589`), `MSR_TSC_AUX` (`msr.c:631`), `MSR_VIRT_SPEC_CTRL` (`msr.c:650`).
  - Checked `guest_wrmsr_xen` -> `init_hypercall_page` -> `hvm_latch_shinfo_size` (`hvm.c:3937`): unprotected write to `d->arch.has_32bit_shinfo` when a 64-bit HVM vCPU writes the hypercall-page MSR from non-64-bit mode concurrently with another vCPU; traced `event_2l.c` and `shared.h` and verified that `shared_info` and `vcpu_info` fields fit within the allocated 4 KiB page for all valid 2l ports (`< 1024` or `< 4096`), so toggling `has_32bit_shinfo` only corrupts the guest's own shared-info/event view, not host memory.
- Leads produced: none.

## e. Reference counts
- Audited `guest_wrmsr_xen` (`msr.c:85-109`), the only refcount-taking site in the chunk:
  - `get_page_from_gfn(d, gmfn, &t, P2M_ALLOC)` takes one general page ref (`page`).
  - If `!page`, nothing to release.
  - If `page && !get_page_type(page, PGT_writable_page)`, calls `put_page(page)` (`msr.c:90`) before returning `X86EMUL_RETRY` (if `p2m_is_paging(t)`) or `X86EMUL_EXCEPTION`.
  - On success, holds one page ref + one `PGT_writable_page` type ref across `__map_domain_page` / `init_hypercall_page` / `unmap_domain_page`, then releases both via `put_page_and_type(page)` (`msr.c:108`).
- Note: on line `msr.c:100`, `page_to_mfn(page)` is called after `put_page(page)` at line 90, solely to compute the integer MFN (`page - frame_table`) for a `gdprintk` log message; it does not dereference `*page`.
- No `get_domain`, `rcu_lock_domain_by_id`, or grant refcount operations exist in this chunk.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `init_vcpu_msr_policy` (`msr.c:35-42`): assigns `v->arch.msrs` only if `xzalloc` succeeds.
- Checked `guest_wrmsr_xen` (`msr.c:67-114`): all validation (`page_index > 0`, `get_page_from_gfn`, `get_page_type`) runs before mapping or modifying the page.
- Checked `guest_wrmsr`:
  - `MSR_INTEL_MISC_FEATURES_ENABLES` (`msr.c:523-534`): checks `val & rsvd` before updating `msrs->misc_features_enables.raw` or calling `ctxt_switch_levelling(v)`.
  - `MSR_IA32_BNDCFGS` (`msr.c:575-598`): checks `cp->feat.mpx`, `is_canonical_address(val)`, and reserved bits before touching XCR0 or `GUEST_BNDCFGS`; if the first `handle_xsetbv()` fails, returns `#GP` without modifying `GUEST_BNDCFGS` or `xcr0_accum`.
  - `MSR_TSC_AUX` (`msr.c:625-633`): checks feature and 32-bit range before updating `msrs->tsc_aux` and calling `wrmsr_tsc_aux(val)`.
  - `MSR_AMD64_DR*_ADDRESS_MASK` (`msr.c:670-680`): checks `cp->extd.dbext` and 32-bit range before writing `msrs->dr_mask[]` and hardware MSR.
- Checked `MSR_INTEL_MISC_FEATURES_ENABLES` (`msr.c:532`) on AMD hosts with `X86_FEATURE_CPUID_USER_DIS` (Zen 4/5): the live toggle checks `cpu_has_cpuid_faulting` rather than `(cpu_has_cpuid_faulting || boot_cpu_has(X86_FEATURE_CPUID_USER_DIS))`, while `ctxt_switch_levelling()` (`cpu/common.c:157-191`) uses `amd_set_cpuid_user_dis()` on context switch. For HVM guests, `CPUID` is unconditionally intercepted in SVM anyway (`hvm_vmexit_cpuid()` checks `msrs->misc_features_enables.cpuid_faulting` in software at `hvm.c:3502`), and toggling `K8_HWCR_CPUID_USER_DIS` only affects CPL>0 in guest context; no host or cross-domain impact.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Neither file implements hypercall handlers, loops, or continuation logic.
- Every function in `msr.c` runs in bounded O(1) time (single switch dispatch and at most one page map/init in `guest_wrmsr_xen`).
- `guest_wrmsr_xen` can return `X86EMUL_RETRY` when `p2m_is_paging(t)` is true (`msr.c:95`), which is unreachable under Qubes (`CONFIG_MEM_PAGING` is not set, so `p2m_is_paging(t)` is constant `0`).
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Checked `BUILD_BUG_ON` at `msr.c:179,454`: compile-time only.
- Checked `ASSERT(ret != X86EMUL_UNHANDLEABLE)` in `guest_rdmsr` (`msr.c:377`) and `guest_wrmsr` (`msr.c:690`): compiled out in Qubes release builds (`# CONFIG_DEBUG is not set`), and verified all dispatched helpers (`guest_rdmsr_xen`, `guest_wrmsr_xen`, `guest_rdmsr_x2apic`, `guest_wrmsr_x2apic`, `guest_rdmsr_viridian`, `guest_wrmsr_viridian`) only return `X86EMUL_OKAY`, `X86EMUL_EXCEPTION`, or `X86EMUL_RETRY`.
- Checked `get_reg` / `set_reg` paths (`msr.c:381-386,694-699`): `pv_get_reg`/`pv_set_reg`, `vmx_get_reg`/`vmx_set_reg`, and `svm_get_reg`/`svm_set_reg` call `domain_crash(d)` on unexpected MSRs. Verified each MSR jumping to `get_reg`/`set_reg`:
  - `MSR_SPEC_CTRL` (`msr.c:197,488`): handled in PV, VMX, and SVM.
  - `MSR_PKRS` (`msr.c:251,561`): `X86_FEATURE_PKS` is HVM-only (`/*H*/` in `cpufeatureset.h:244`) and cleared if `!cpu_has_vmx` (`cpu-policy.c:833-834`), so only Intel VMX HVM can reach it; handled in `vmx_{get,set}_reg`.
  - `MSR_IA32_BNDCFGS` (`msr.c:263,574`): `X86_FEATURE_MPX` is HVM-only (`/*s*/`, default off) and cleared if `!cpu_has_vmx_mpx` (`cpu-policy.c:820-821`), so only Intel VMX HVM can reach it; handled in `vmx_{get,set}_reg`.
- Checked bare `rdmsrl`/`wrmsrl` (unprotected `#GP` in Xen -> host panic if hardware MSR is absent):
  - `rdmsrl(MSR_IA32_PLATFORM_ID, *val)` (`msr.c:175`): guarded by `boot_cpu_data.vendor != X86_VENDOR_INTEL`; architectural on Intel P6+ (and already read unconditionally at boot in `cpu/microcode/intel.c:130`).
  - `wrmsrl(MSR_PRED_CMD, val)` (`msr.c:505`): guarded by `cp->feat.ibrsb || cp->extd.ibpb` and `cp->extd.sbpb`, which are bounded by host CPU capabilities in `cpu-policy.c`.
  - `wrmsrl(MSR_FLUSH_CMD, val)` (`msr.c:516`): guarded by `cp->feat.l1d_flush`, bounded by host capability.
  - `rdmsrl`/`wrmsrl` on `MSR_AMD64_DR*_ADDRESS_MASK` (`msr.c:356,679`): guarded by `cp->extd.dbext`, bounded by host `X86_FEATURE_DBEXT`.
  - `wrmsr_tsc_aux(val)` (`msr.c:632`): guarded by `cp->extd.rdtscp || cp->feat.rdpid`, bounded by host `cpu_has_msr_tsc_aux`.
  - `MSR_AMD_PATCHLEVEL`, `MSR_IA32_PERF_{STATUS,CTL}`, `MSR_K8_SYSCFG`..`MSR_K8_TSEG_MASK`, and `MSR_FAM10H_MMIO_CONF_BASE` all use `rdmsr_safe`/`wrmsr_safe`.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked `guest_rdmsr_xen` (`msr.c:54`): sets `*val = 0` before returning `X86EMUL_OKAY`.
- Checked `guest_rdmsr` (`msr.c:117-390`): every path returning `X86EMUL_OKAY` writes a full 64-bit value to `*val`. On `X86EMUL_EXCEPTION` or `X86EMUL_UNHANDLEABLE`, callers (`vmx.c:4630`, `svm.c:2049`, `hvm.c:3638`, `pv/emul-priv-op.c:905`) never expose `*val` to guest registers (and VMX/SVM pre-initialize `msr_content = 0`).
- Checked `init_vcpu_msr_policy` (`msr.c:35`): uses `xzalloc`, zeroing all fields and padding of `struct vcpu_msrs`.
- Checked `MSR_K8_SYSCFG` (`msr.c:309-311`): masks bits, and is restricted to `is_hardware_domain(d)` (dom0).
- Checked `MSR_IA32_PLATFORM_ID` (`msr.c:175`) and `MSR_AMD_PATCHLEVEL` (`msr.c:193`): intentionally expose host platform ID / microcode revision to guests (fixed host boot metadata, not cross-domain secret).
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- Qubes `xen/.config` disables `CONFIG_PV32`, while `CONFIG_COMPAT=y` (for HVM 32-bit compat hypercalls). MSR read/write intercepts pass `uint32_t msr` (zero-extended ECX) and `uint64_t val` (`EDX:EAX`), so 32-bit compat mode inside HVM/PVH guests sees the same interface.
- Checked PV vs HVM/PVH differences:
  - `MSR_AMD_PATCHLOADER` (`msr.c:471`) and `MSR_IA32_UCODE_WRITE` (`msr.c:483`) return `#GP` for PV guests and silently drop writes for HVM guests (Windows pre-IDT boot compatibility).
  - `MSR_X2APIC_FIRST ... MSR_X2APIC_LAST` (`msr.c:257,567`) explicitly require `is_hvm_domain(d) && v == curr` (PV guests cannot access x2APIC MSRs even though `X86_FEATURE_X2APIC` can exist in `pv_max_cpu_policy`).
  - `MSR_K8_SYSCFG`..`MSR_K8_TSEG_MASK` (`msr.c:305`): non-hardware domains return `X86EMUL_UNHANDLEABLE`; checked fallbacks in `svm.c:1815-1821` (RAZ for SYSCFG/TOP_MEM1/TOP_MEM2, `#GP` for IORR/TSEG) and `pv/emul-priv-op.c` (`#GP` unless `msr_relaxed`, which is off for domUs).
  - `MSR_AMD64_DR*_ADDRESS_MASK`: checked PV vs HVM (`msr.c:355` reads hardware when `is_hvm_domain(d) && v->arch.hvm.flag_dr_dirty`; `msr.c:678` writes hardware when `v == curr && (curr->arch.dr7 & DR7_ACTIVE_MASK)`). In SVM HVM, once `flag_dr_dirty` is set via a DR access, `dr_mask` MSR intercepts are cleared (`svm.c:325-328`), so native `WRMSR` executes directly in hardware and is saved back on `svm_save_dr()`. An emulated `WRMSR` on SVM with `flag_dr_dirty == 1` and `arch.dr7 == 0` would skip `wrmsrl()` at `msr.c:678` and later have `msrs->dr_mask[]` overwritten by `svm_save_dr()`, which is at most a minor self-only guest state glitch on AMD HVM, not a security defect.
  - Checked `vmce_rdmsr`/`vmce_wrmsr` (`msr.c:222,542`): these operate on `current` rather than parameter `v`, which is safe because none of the vMCE MSRs are in `msrs_to_send[]` (`hvm.c:1395`, `domctl.c:1151`), so `v == current` holds whenever those cases are entered.
- Checked state of other vCPUs: `guest_rdmsr`/`guest_wrmsr` are only called with `v != current` by dom0 migration/domctl paths (with `v` paused); all guest-triggered traps pass `v == current`.
- Leads produced: none.

## k. XSM / privileged operations reachable by stubdom or driver domain
- Checked all privileged gates in `msr.c` (with `CONFIG_XSM` off under Qubes defaults):
  - `is_cpufreq_controller(d)` (`msr.c:241,557` for `MSR_IA32_PERF_STATUS` and `MSR_IA32_PERF_CTL`): defined as `is_hardware_domain(d) && cpufreq_controller == FREQCTL_dom0_kernel` (`sched.h:1268`), never true for a PVH/HVM AppVM, PV stub domain, or PCI driver domain (`sys-net`/`sys-usb`).
  - `is_hardware_domain(d)` (`msr.c:305,321` for `MSR_K8_SYSCFG`..`MSR_K8_TSEG_MASK` and `MSR_FAM10H_MMIO_CONF_BASE`): true only for dom0, never for stubdoms or driver domains.
  - All other hardware-touching MSRs (`MSR_PRED_CMD`, `MSR_FLUSH_CMD`, `MSR_TSC_AUX`, `MSR_SPEC_CTRL`, `MSR_VIRT_SPEC_CTRL`, `MSR_PKRS`, `MSR_IA32_BNDCFGS`, `MSR_AMD64_DR*_ADDRESS_MASK`) are strictly per-vCPU / context-switched or microarchitectural flush commands explicitly designed for unprivileged guest access.
- Leads produced: none.

## l. Chunk's own XSA history
- `xen/arch/x86/msr.c` XSA history from `xsa-history.tsv`:
  - **XSA-273** (`fd9823faf9df`, L1TF / `MSR_FLUSH_CMD`): checked `msr.c:131` (read -> `#GP`) and `msr.c:508-517` (write requires `cp->feat.l1d_flush`, rejects bits outside `FLUSH_CMD_L1D`, writes only when `v == curr`). Complete.
  - **XSA-305** (`070e8ce9d3ac`, TAA / `MSR_TSX_CTRL`): checked `msr.c:136-137,438-439` (`MSR_TSX_FORCE_ABORT` and `MSR_TSX_CTRL` both inject `#GP` on read and write, never offered to guests). Complete.
  - **XSA-320** (`caab85ab58c0`, SRBDS / `MSR_MCU_OPT_CTRL`): checked `msr.c:138,440` (`MSR_MCU_OPT_CTRL` injects `#GP` on read and write). Complete.
  - **XSA-351** (`d101b417b784`, RAPL / energy counters / unguarded host MSR reads): checked that no RAPL/energy MSRs are exposed in `msr.c` (and `msr_relaxed` is off for domUs); every host-MSR read in `msr.c` is either gated to `is_hardware_domain`/`is_cpufreq_controller`, or limited to static boot-time metadata (`MSR_IA32_PLATFORM_ID`, `MSR_AMD_PATCHLEVEL`). Complete.
  - **XSA-422 / XSA-434** (`2280b0ee2aed`, Retbleed / SRSO / `PRED_CMD_SBPB`): checked `msr.c:494-506` (`MSR_PRED_CMD` checks `cp->feat.ibrsb || cp->extd.ibpb` and gates `PRED_CMD_SBPB` on `cp->extd.sbpb`) and `msr_spec_ctrl_valid_bits()` (`msr.c:397-415`, gates each `SPEC_CTRL_*` bit on the matching policy bit). Complete.
- `xen/arch/x86/x86_emulate.c` XSA history:
  - **XSA-254** (`f9eb74789af7`, partial `cpu_user_regs` frames): only removed a single include in the wrapper file (`xen/arch/x86/x86_emulate.c`). Wrapper remains minimal and clean.
- Leads produced: none.
