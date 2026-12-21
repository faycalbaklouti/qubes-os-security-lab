# Bug-Class Checklist: X44-0008 (`xen/arch/x86/hypercall.c:1-241`, tree `r44`)

Scope note verification: `scope.tsv` classifies `xen/arch/x86/hypercall.c` as class `G`. That classification is accurate for the file overall: untrusted HVM64/HVM32/PVH qubes, PV64 stub domains, and driver domains reach `hypercall_create_continuation()` and `arch_do_multicall_call()`, and 32-bit/16-bit/real-mode HVM/PVH guests reach `hypercall_xlat_continuation()`. One function in the file, `arch_hypercall_tasklet_result()` (lines 108-113), is dom0-only under Qubes OS defaults because all compiled callers of `continue_hypercall_on_cpu()` require `XSM_PRIV` (`CONFIG_KEXEC` and `pv_shim` are off).

## a. Sizes, counts, and indices from a guest
- `hypercall_create_continuation` (`xen/arch/x86/hypercall.c:26-104`): Checked loop index `i` over `format` (`lines 43, 62, 78`). `format` is never guest-controlled; audited all 52 x86/common/driver call sites and verified every caller passes a compile-time string literal of 1-5 characters from `{'i', 'l', 'h'}`. Line 45 bounds `i >= ARRAY_SIZE(mcs->call.args)` (5), and lines 65-73 / 81-89 switch on `0..4` with `default: goto bad_fmt;`. On `bad_fmt:` (line 100), `*p` reads one byte past the unrecognized character because `NEXT_ARG` post-increments `*(fmt)++` (line 16), which is unreachable with valid static format strings.
- `arch_hypercall_tasklet_result` (`xen/arch/x86/hypercall.c:108-113`): No sizes, counts, or indices.
- `hypercall_xlat_continuation` (`xen/arch/x86/hypercall.c:115-217`): Checked `nr`, `mask`, `*id`, and loop index `i` (`lines 126-129, 141, 173`). All 4 call sites (`xen/common/compat/memory.c:496`, `xen/arch/x86/x86_64/compat/mm.c:84,302,310`) pass constant `nr <= 4`, valid `mask` within `nr` bits, and valid `id` (`NULL`, `0`, or `1`). Truncation of 64-bit values to `unsigned int` in `*id = mcs->call.args[i]` (line 156) and `*id = *reg` (line 199) is checked against upper-32-bit non-zero values at lines 164 and 207 (`domain_crash`).
- `arch_do_multicall_call` (`xen/arch/x86/hypercall.c:219-230`): No sizes, counts, or indices.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `hypercall_create_continuation` (`xen/arch/x86/hypercall.c:47`): Uses `array_access_nospec(mcs->call.args, i) = NEXT_ARG(p, args);` (hardened in commit `e81baffaff`), with `i` bounded by `ARRAY_SIZE(mcs->call.args)` at line 45 and driven by a compile-time `format` string.
- `hypercall_xlat_continuation` (`xen/arch/x86/hypercall.c:156,159,161,164,167`): Indexes `mcs->call.args[i]` with `0 <= i < nr` where `nr` is a caller-supplied constant (`2` or `4`), never guest-controlled.
- `arch_hypercall_tasklet_result` (`108-113`) and `arch_do_multicall_call` (`219-230`): No array indexing.
- Leads produced: none.

## c. Guest memory reads/writes (double fetch, `copy_*_guest`, `guest_handle_okay`)
- Checked all 241 lines of `xen/arch/x86/hypercall.c`: none of the 4 functions reads or writes guest memory directly (no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`). They operate solely on `current->mc_state` (already copied from guest in `xen/common/multicall.c:59`) and `guest_cpu_user_regs()` / `v->arch.user_regs`.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- `hypercall_create_continuation` (`26-104`), `hypercall_xlat_continuation` (`115-217`), `arch_do_multicall_call` (`219-230`): Access only vCPU-local state on `current` (`current->hcall_preempted`, `current->hcall_compat`, `current->mc_state`, `guest_cpu_user_regs()`, `current->domain`) in active hypercall context on the executing pCPU; no shared locks are needed and `current` cannot be freed while executing.
- `arch_hypercall_tasklet_result` (`108-113`): Writes `v->arch.user_regs.rax = res`. Verified sole caller `continue_hypercall_tasklet_handler` (`xen/common/domain.c:2444-2468`): `continue_hypercall_on_cpu` acquires a domain reference (`get_knownalive_domain`, `domain.c:2494`) and pauses `v` (`vcpu_pause_nosync`, `domain.c:2495`); the tasklet waits with `vcpu_sleep_sync(v)` (`domain.c:2451`) before calling `arch_hypercall_tasklet_result(v, res)` (`domain.c:2458`) and only afterward unpauses `v` and calls `put_domain` (`domain.c:2465-2466`).
- Leads produced: none.

## e. Reference counts
- Checked all 4 functions in `xen/arch/x86/hypercall.c:1-241`: no page, domain, RCU, or grant references are acquired or released.
- Leads produced: none.

## f. Error paths leaving state half-updated
- `hypercall_create_continuation` (`26-104`): Sets `curr->hcall_preempted = true` (line 37) before parsing `format`; on `bad_fmt:` (lines 98-103) it calls `va_end(args)`, `ASSERT_UNREACHABLE()`, and `domain_crash(curr->domain)`, returning `0`. All 52 callers pass static valid formats, and `domain_crash()` destroys the caller on failure.
- `hypercall_xlat_continuation` (`115-217`): On error (`lines 150, 165, 193, 208`), calls `domain_crash(current->domain, ...)` and continues the loop instead of returning immediately. Checked callers (`xen/common/compat/memory.c:496`, `xen/arch/x86/x86_64/compat/mm.c:84,302,310`): `domain_crash()` marks `d->is_shutting_down = 1` and pauses the domain; none of the `domain_crash` branches can be reached with valid callers and sanitized HVM32 registers (verified against all 4 call sites and VMX/SVM `hvm_sanitize_regs_fields`).
- `arch_hypercall_tasklet_result` (`108-113`) and `arch_do_multicall_call` (`219-230`): No multi-step state updates or error paths.
- Leads produced: none.

## g. Hypercall continuations and preemption
- `hypercall_create_continuation` (`26-104`): Checked both the non-multicall branch (`lines 50-92`, which sets `regs->rax = op` at line 54 and updates registers `0..4`) and the multicall branch (`lines 41-49`, which updates `mcs->call.args[0..k-1]`).
  - Found that the `MCSF_in_multicall` branch (`lines 41-49`) never updates `mcs->call.op` (or `mcs->compat_call.op` in compat multicalls) with `op`. Audited all 52 x86/common/driver callers of `hypercall_create_continuation`: one caller (`xen/arch/x86/domctl.c:229`, `XEN_DOMCTL_shadow_op`) changes the hypercall op from `__HYPERVISOR_domctl` to `__HYPERVISOR_paging_domctl_cont`. When invoked inside a multicall, the resumed entry re-enters `do_domctl` (`resuming=0`) instead of `do_paging_domctl_cont` (`resuming=1`), hits `d->arch.paging.preempt.dom != NULL` (`xen/arch/x86/mm/paging.c:678-690`), returns `-EBUSY`, and leaves the target domain paused with `d->arch.paging.preempt.dom` stuck set. Recorded as `X44-0008-01` (dom0-only under Qubes defaults because `XEN_DOMCTL_shadow_op` requires `XSM_PRIV` at `xen/common/domctl.c:550`).
- `hypercall_xlat_continuation` (`115-217`): Checked interaction with `compat_memory_op`, `compat_arch_memory_op`, and `compat_mmuext_op` on both preempted and non-preempted returns, in both multicall (`!current->hcall_preempted` guard at line 135) and non-multicall paths (relies on `hvm_sanitize_regs_fields` zeroing upper 32 bits of HVM32 GPRs so guest values cannot match `COMPAT_ARG_XLAT_VIRT_BASE` at `0x00000200_...`).
- `arch_do_multicall_call` (`219-230`): Dispatches to `pv_do_multicall_call` or `hvm_do_multicall_call`; preemption checks happen in `do_multicall` (`xen/common/multicall.c:56,97,113`) and inside sub-call handlers.
- Leads produced: `X44-0008-01`.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `hypercall_create_continuation` (`98-103`): `ASSERT_UNREACHABLE()` + `domain_crash(curr->domain)` on `bad_fmt:`. Unreachable for all current callers (static valid format strings of length <= 5).
- `hypercall_xlat_continuation`:
  - `lines 126-129`: `ASSERT(nr <= ARRAY_SIZE(mcs->call.args))`, `ASSERT(!(mask >> nr))`, `ASSERT(!id || *id < nr)`, `ASSERT(!id || !(mask & (1U << *id)))`. Compiled out in Qubes release builds (`# CONFIG_DEBUG is not set`), but all 4 callers pass compile-time constants (`nr` is 2 or 4) satisfying every invariant.
  - `line 184`: `default: BUG(); reg = NULL; break;` in `switch ( i )` for `i < nr`. Unreachable since all callers pass constant `nr <= 4`.
  - `lines 150, 165, 193, 208`: `domain_crash(current->domain, ...)` (replacing `BUG_ON` per XSA-454). Cannot crash the host.
- `arch_hypercall_tasklet_result` (`108-113`) and `arch_do_multicall_call` (`219-230`): None.
- Leads produced: none.

## i. Data copied to a guest not fully initialised
- Checked `hypercall_create_continuation` (`41-49`) + `xlat_multicall_entry` (`xen/common/compat/multicall.c:15-24`) + `do_multicall`/`compat_multicall` (`xen/common/multicall.c:59-108`) for uninitialized or leaked host bytes in the `union { struct multicall_entry call; struct compat_multicall_entry compat_call; }` of `v->mc_state`.
- Verified `struct vcpu` is zero-initialized on allocation (`clear_page(v)` in `xen/common/domain.c:355`). Only guest multicall entries from the same vCPU, continuation arguments from `hypercall_create_continuation`, and translated values from `hypercall_xlat_continuation` ever write `v->mc_state.{call,compat_call}`. Verified every caller that passes `COMPAT_ARG_XLAT_VIRT_BASE` into a native handler (`compat_memory_op`, `compat_arch_memory_op`, `compat_mmuext_op`) calls `hypercall_xlat_continuation` to overwrite the 64-bit `mcs->call.args[]` slot with the 32-bit guest handle (zeroing its upper 32 bits, which overlap `compat_call.unused`) before `compat_multicall` runs `xlat_multicall_entry` and `__copy_to_guest`. No Xen pointer or cross-domain memory leaks to the guest.
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs
- Verified Qubes `xen/.config`: `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`. Thus PV32 is off, while 32-bit/16-bit/real-mode HVM/PVH guests reach compat paths (`curr->hcall_compat == true`).
- `hypercall_create_continuation` (`56-91`): Correctly maps native args `0..4` to `rdi, rsi, rdx, r10, r8` and compat args `0..4` to `rbx, rcx, rdx, rsi, rdi` matching `hvm_hypercall` (`xen/arch/x86/hvm/hypercall.c:163,175`). In `compat_multicall`, `mcs->flags = 0` precedes the outer continuation call (`xen/common/multicall.c:122-124`) while `curr->hcall_compat` remains `true`, so outer multicall continuations write `rbx, rcx`.
- `hypercall_xlat_continuation` (`115-217`): On the multicall path (`lines 152, 167`), the `domain_crash` log prints `mcs->call.op` (64-bit union member covering `compat_call.op` and `compat_call.result`) instead of `mcs->compat_call.op`; purely cosmetic log formatting on an error path. Checked `hvm_do_multicall_call` (`xen/arch/x86/hvm/hypercall.c:198-218`): no HVM-callable hypercall can change `current` vCPU's 32/64-bit mode mid-multicall, and CPL changes return `mc_preempt`.
- `arch_hypercall_tasklet_result` (`108-113`): Only writes `v->arch.user_regs.rax` on paused vCPU `v` for dom0-only tasklets.
- `arch_do_multicall_call` (`219-230`): Correctly distinguishes `is_pv_domain(currd)` vs `is_hvm_domain(currd)`.
- Leads produced: none (the `MCSF_in_multicall` op-preservation omission in `X44-0008-01` affects both native and compat multicalls).

## k. XSM checks
- None of the 4 functions performs XSM checks directly; each individual hypercall handler enforces XSM.
- Checked `arch_hypercall_tasklet_result` reachability: all compiled `continue_hypercall_on_cpu` call sites are dom0-only (`XSM_PRIV` in `platform_op`, `sysctl`, `microcode`, `acpi/power`, `cpupool`; `CONFIG_KEXEC` and `pv_shim` are off).
- Checked `XEN_DOMCTL_shadow_op` (the sole caller triggering `X44-0008-01`): gated by `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550`, so neither stub domains (`XSM_DM_PRIV`) nor unprivileged/driver domains can reach it under Qubes defaults (`CONFIG_XSM` off, dummy policy in `xen/include/xsm/dummy.h:97-100`).
- Leads produced: none (confirms `X44-0008-01` is dom0-only).

## l. Chunk's XSA history (`XSA-213`, `XSA-296`, `XSA-454`)
- `XSA-213` (`22c096c99d`, multicall early exit on privilege-level change / `iret`): `arch_do_multicall_call()` (`219-230`) propagates `enum mc_disposition` from `pv_do_multicall_call` (checks `op == __HYPERVISOR_iret` -> `mc_exit` and `guest_kernel_mode` -> `mc_continue`/`mc_preempt`) and `hvm_do_multicall_call` (checks `!hvm_get_cpl(curr)` -> `mc_continue`/`mc_preempt`). Fix is complete in this file.
- `XSA-296` (`0bf9f8d3e3`, `df7a19338a`, replace `BUG()` in `NEXT_ARG` and add missing `va_end()` in `hypercall_create_continuation`): `bad_fmt:` (`98-103`) calls `va_end(args)`, `gprintk`, `ASSERT_UNREACHABLE()`, `domain_crash(curr->domain)`. Commit `e81baffaff` further closed the `i >= 5` argument-count checks (`lines 45, 72, 88`) with `goto bad_fmt;` instead of out-of-bounds access. Fix is complete.
- `XSA-454` (`9926e692c4`, `6a98383b08`, replace `BUG_ON` with `domain_crash` in `hypercall_xlat_continuation` and clear HVM32 GPR upper halves on VMEXIT): All four `BUG_ON` sites in `hypercall_xlat_continuation` (`149-152, 164-167, 192-195, 207-210`) are replaced with `domain_crash()`, and `hvm_sanitize_regs_fields()` runs on both VMX (`xen/arch/x86/hvm/vmx/vmx.c:4191`) and SVM (`xen/arch/x86/hvm/svm/svm.c:2516`) VMEXITs when `!CS.L || !EFER.LMA`, clearing the upper 32 bits of `rax, rbx, rcx, rdx, rsi, rdi, rbp, rsp, rip, rflags`. Note that `hypercall_xlat_continuation:184` retains `default: BUG();` for `i >= 5`, which is unreachable because all callers pass compile-time `nr <= 4`. Fix is complete.
- Leads produced: none.
