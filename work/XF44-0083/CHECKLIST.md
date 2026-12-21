# Bug-Class Checklist: X44-0083 (`xen/include/xen/lib/x86/cpu-policy.h:1-571`, tree `r44`)

Scope note check (`scope.tsv` vs code):
- `scope.tsv` classifies `xen/include/xen/lib/x86/cpu-policy.h` as class `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default").
- Code verification confirms the header is class `G` because `cpu_policy_xcr0_max()` (lines 413-416) is directly called on guest-triggered VM-exit / emulation / MSR paths via `handle_xsetbv()` (`xen/arch/x86/xstate.c:968`), and `struct cpu_policy` / `struct cpuid_leaf` are read on every guest CPUID exit (`xen/arch/x86/cpuid.c:172-256`).
- However, the other three inline functions in this header (`cpuid_leaf`, `cpuid_count_leaf`, `cpu_policy_xstates`) are only reachable during host boot, CPU hotplug (`psr_cpu_init`), or dom0-only `XSM_PRIV`-gated `platform_op`, `domctl`, and `sysctl` hypercalls (and dom0 tools); no untrusted qube, stub domain, or driver domain can reach them under Qubes defaults.

## Per-Class Review

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked all macro constants (`FEATURESET_*` lines 7-25, `CPUID_GUEST_NR_*` lines 62-70, `CPUID_MAX_SERIALISED_LEAVES` lines 77-84, `MSR_MAX_SERIALISED_ENTRIES` line 87) and all four inline functions (`cpuid_leaf` lines 32-37, `cpuid_count_leaf` lines 39-45, `cpu_policy_xcr0_max` lines 413-416, `cpu_policy_xstates` lines 418-423).
- Checked `CPUID_GUEST_NR_*` bounds against `struct cpu_policy` arrays (`basic.raw[14]`, `cache.raw[6]`, `feat.raw[3]`, `topo.raw[2]`, `xstate.raw[63]`, `extd.raw[34]`) and `CPUID_MAX_SERIALISED_LEAVES` (`14 + 2 + 5 + 1 + 62 + 34 + 2 = 120`, matching all leaves emitted by `x86_cpuid_copy_to_buffer()`).
- Checked `cpu_policy_xcr0_max()` (lines 413-416): widens `uint32_t p->xstate.xcr0_high` to `uint64_t` before `<< 32` and ORs with `uint32_t p->xstate.xcr0_low` (zero-extended via usual arithmetic conversions); no shift UB, sign-extension, or truncation.
- Checked `cpu_policy_xstates()` (lines 418-423): `uint64_t val = p->xstate.xcr0_high | p->xstate.xss_high;` widens to `uint64_t` before `val << 32` and ORs with `uint32_t` low words; no shift UB, sign-extension, or truncation.
- Checked `struct cpu_policy` bitfield widths and union layouts (lines 89-391): all union branches align to 16-byte `struct cpuid_leaf` boundaries and are additionally enforced by `BUILD_BUG_ON` assertions in `xen/arch/x86/cpu-policy.c:1121-1130` (`basic`, `feat`, `xstate`, `extd`) and `cpuid.c:211,281` / `cpu-policy.c:243` (`xstate` size == 63). Checked leaf 6 (`_6a` bitfield positions 0..19, `_6c` bit 0), leaf 4 (`cpuid_cache_leaf`), leaf 0xb (`cpuid_topo_leaf`), leaf 0xd (`xstate_component`), leaf 0x80000021 (`e21a`, `ucode_size`, `rap_size`, `e21c`), `platform_info` (bit 31 matching `_MSR_PLATFORM_INFO_CPUID_FAULTING`), and `arch_caps` (`lo`/`hi` matching `m10Al`/`m10Ah`).
- Checked that none of the four inline functions accepts any guest-controlled size, count, or index.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all four inline functions in `xen/include/xen/lib/x86/cpu-policy.h` (lines 32-37, 39-45, 413-416, 418-423): none performs array indexing.
- Checked guest-reachable callers of `struct cpu_policy` arrays (`guest_cpuid()` in `xen/arch/x86/cpuid.c:189-252` and `x86_cpuid_copy_from_buffer()` in `xen/arch/x86/lib/cpu-policy/copy-from-buffer.c:80-139`): all leaf/subleaf array accesses use `array_access_nospec()`, and `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in Qubes `xen/.config`.
- Leads produced: none.

### c. Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest` / `copy_to_guest`
- Checked lines 457-465 (`typedef XEN_GUEST_HANDLE_64(xen_cpuid_leaf_t) cpuid_leaf_buffer_t;`, `typedef XEN_GUEST_HANDLE_64(xen_msr_entry_t) msr_entry_buffer_t;`) and lines 1-571: no guest memory accesses occur inside `cpu-policy.h`.
- Checked all four inline functions: operate only on registers (`cpuid` asm) and hypervisor-internal `const struct cpu_policy *` pointers (`d->arch.cpuid` / `raw_cpu_policy` / system policies).
- Leads produced: none.

### d. Locking, lock order, RCU, races with vCPU or domain teardown, use-after-free
- Checked pointer lifetime and concurrency for `d->arch.cpu_policy` (`d->arch.cpuid`) passed to `cpu_policy_xcr0_max()` in `handle_xsetbv()` (`xen/arch/x86/xstate.c:968`) and `validate_xstate()` (`xstate.c:944`).
- `d->arch.cpu_policy` is allocated in `init_domain_cpu_policy()` (`xen/arch/x86/cpu-policy.c:927-948`) during domain creation, only replaced in `XEN_DOMCTL_set_cpu_policy` (`xen/arch/x86/domctl.c:1410-1429`) while the domain is paused and `!d->creation_finished` (before any guest vCPU can execute), and only freed in `arch_domain_destroy()` (`xen/arch/x86/domain.c:966`) or creation failure (`domain.c:947`) after all vCPUs have stopped.
- Checked `cpuid_leaf` / `cpuid_count_leaf` / `cpu_policy_xstates`: called only on `&raw_cpu_policy` at boot or during dom0 microcode update (on CPU0 after `stop_machine_run`), on stack `struct cpuid_leaf regs` in `psr_cpu_init()`, or on `new` / `d->arch.cpu_policy` / `__ro_after_init` system policies in `XSM_PRIV`-gated domctl/sysctl paths.
- Leads produced: none.

### e. Reference counts (leaks and underflows on error paths)
- Checked lines 1-571: no reference-counted objects (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU locks, grants) are acquired, released, or declared in `cpu-policy.h`.
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked all four inline functions: `cpuid_leaf()` and `cpuid_count_leaf()` execute a single `cpuid` instruction writing four `uint32_t` fields with no error path; `cpu_policy_xcr0_max()` and `cpu_policy_xstates()` are pure `const` readers with no side effects and no error paths.
- Checked non-fatal observation in `cpuid_leaf()` (lines 32-37): unlike `xen/arch/x86/include/asm/processor.h:132-140` (`cpuid()`), `cpuid_leaf()` does not clear `%ecx` on input and does not use `asm volatile`. Checked all call sites (`xen/arch/x86/lib/cpu-policy/cpuid.c:121,132,222,225`): only single-subleaf leaves (0, basic non-{4,7,0xb,0xd}, and 0x80000000+i) are queried on modern 64-bit x86 CPUs at boot/dom0 microcode update, and `asm` without `volatile` still executes whenever its outputs are consumed and cannot be hoisted across `stop_machine_run()` / `ctxt_switch_masking` function calls in `ucode_update_hcall_cont()`. Not guest-reachable and not a security defect.
- Leads produced: none.

### g. Hypercall continuations and preemption (guest-controlled counters, unbounded work)
- Checked lines 1-571: none of the four functions contains loops, continuations, or unbounded work; every function executes in O(1) constant time.
- Leads produced: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` paths reachable by a guest
- Checked lines 1-571: zero `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` calls appear in `cpu-policy.h`.
- Checked `handle_xsetbv()` (`xen/arch/x86/xstate.c:978-986`): calls `domain_crash(curr->domain)` if `cpu_policy_xcr0_max(curr->domain->arch.cpuid) & ~xfeature_mask`. Because `d->arch.cpuid->xstate.xcr0_{low,high}` is computed from the host-bounded featureset in `recalculate_xstate()` (`xen/arch/x86/cpu-policy.c:194-254`) and never modified by an untrusted guest, a guest cannot trigger this `domain_crash()` path.
- Leads produced: none.

### i. Uninitialised data copied to a guest (padding, partial structures)
- Checked `struct cpuid_leaf` (lines 27-30: 4 x `uint32_t`, no padding) and `struct cpu_policy` (lines 89-391): never copied directly to a guest. Guest CPUID reads copy individual 32-bit registers from `struct cpuid_leaf` in `guest_cpuid()` (`xen/arch/x86/cpuid.c:178` initialises `*res = EMPTY_LEAF`), and dom0-only serialisation via `x86_cpuid_copy_to_buffer()` / `x86_msr_copy_to_buffer()` constructs designated-initialised `xen_cpuid_leaf_t` / `xen_msr_entry_t` values field by field.
- Checked `cpuid_leaf()` and `cpuid_count_leaf()`: write all four members (`l->a`, `l->b`, `l->c`, `l->d`) unconditionally via `=a`, `=b`, `=c`, `=d`.
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- Checked lines 457-465: `cpuid_leaf_buffer_t` and `msr_entry_buffer_t` use `XEN_GUEST_HANDLE_64(...)`, which is fixed 64-bit ABI layout for domctl/sysctl (and Qubes `xen/.config` has `CONFIG_PV32` disabled).
- Checked `cpu_policy_xcr0_max()` across PV, HVM, and PVH callers:
  - HVM/PVH XSETBV VM-exit (`vmx.c:4805`, `svm.c:2968` -> `hvm_handle_xsetbv` -> `x86emul_write_xcr` -> `handle_xsetbv`)
  - HVM/PV instruction emulation (`hvmemul_write_xcr` / `pv_emul_ops.write_xcr` -> `x86emul_write_xcr` -> `handle_xsetbv`)
  - HVM CR4.PKE write (`hvm_set_cr4` at `hvm.c:2542,2551` -> `handle_xsetbv`)
  - HVM WRMSR `MSR_IA32_BNDCFGS` (`guest_wrmsr` at `msr.c:589-595` -> `handle_xsetbv`, guarded by `v == curr`)
  - All paths read immutable `curr->domain->arch.cpuid` with no cross-vCPU race and identical `uint64_t` return semantics.
- Leads produced: none.

### k. XSM checks (privileged operations reachable by stub domain or driver domain)
- Checked XSM gates for all callers of `cpuid_leaf()`, `cpuid_count_leaf()`, and `cpu_policy_xstates()`:
  - `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`): `xsm_platform_op(XSM_PRIV, op->cmd)` -> `is_control_domain(src)` (`xen/include/xsm/dummy.h:97-100`).
  - `do_domctl()` (`xen/common/domctl.c:550`): `XEN_DOMCTL_get_cpu_policy` and `XEN_DOMCTL_set_cpu_policy` are not in the pre-XSM whitelist (`domctl.c:490-548`), so both require `xsm_domctl(XSM_PRIV, d, op)` -> `is_control_domain(src)`.
  - `do_sysctl()` (`xen/common/sysctl.c:45`): `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain(src)`.
  - None of these paths accepts `XSM_DM_PRIV` (stub domain) or driver-domain privileges.
- Checked `cpu_policy_xcr0_max()`: legitimately reachable by every unprivileged domain via its own XSETBV/CR4/MSR state transitions, operating solely on `current->domain->arch.cpuid`.
- Leads produced: none.

### l. Chunk XSA history (recurring bug classes and completeness of past fixes)
- `xsa-history.tsv` lists no XSAs directly touching `xen/include/xen/lib/x86/cpu-policy.h` (`-`).
- Checked adjacent `xen/arch/x86/cpu-policy.c` XSA history (`XSA-435`, `XSA-452`, `XSA-456`, `XSA-471`, `XSA-525` — all speculative execution / CPU feature exposure / mitigation bit definitions) and verified the corresponding `FEATURESET_*` indices (`0..18`) and `struct cpu_policy` bitfield placements (`_7b0`, `_7c0`, `_7d0`, `_7a1`, `_7b1`, `_7c1`, `_7d1`, `_7d2`, `e21a`, `e21c`, `arch_caps.lo`/`.hi`) in `cpu-policy.h` match `xen/include/public/arch-x86/cpufeatureset.h` and `xen/arch/x86/lib/cpu-policy/cpuid.c:63-109` with no word-index mismatch or truncation.
- Checked r43 vs r44 diff (`33` lines changed): r44 removed the pre-GCC-5 PIC `%ebx` workaround in `cpuid_leaf`/`cpuid_count_leaf` (commit `a41fdcaf1e`), added leaf 6 bitfield definitions (commits `93b6695bbc`, `615c9f3f82`, `8766915716`), and changed `#include <public/arch-x86/xen.h>` to `#include <public/xen.h>` (commit `ce6c6a697e`); none introduces a guest-reachable defect.
- Leads produced: none.
