# Bug-class checklist: X44-0275 (`xen/arch/x86/debug.c:1-121`, r44)

All 4 functions in `xen/arch/x86/debug.c` were reclassified from `D0` to `G` (directly reachable by PV64 stub domains under Qubes OS defaults) and reviewed against items `a` through `l` of `XEN-FINDER.template.md` step 4.

- **a. Sizes, counts, and indices from a guest:**
  Checked `x86_merge_dr6` (`debug.c:35-52`), `x86_adj_dr6_rsvd` (`debug.c:54-72`), `x86_adj_dr7_rsvd` (`debug.c:74-89`), and `activate_debugregs` (`debug.c:91-121`). None perform variable array indexing or size/count arithmetic. `activate_debugregs()` accesses `curr->arch.dr[0..3]` and `curr->arch.msrs->dr_mask[0..3]` using compile-time constants `0..3`. The DR6/DR7 bit helpers operate strictly on 32-bit `unsigned int` values with unsigned masks (`X86_DR6_DEFAULT`, `X86_DR6_ZEROS`, `X86_DR6_RTM`, `X86_DR6_BLD`, `X86_DR6_BP_MASK`, `X86_DR6_KNOWN_MASK`, `X86_DR7_ZEROS`, `X86_DR7_RTM`, `X86_DR7_DEFAULT`). All callers passing 64-bit guest values reject non-zero upper 32 bits before narrowing (`pv/misc-hypercalls.c:88,105`, `domain.c:1150-1151`, `hvm.c:1074-1075`). No overflow, truncation, signedness, or off-by-one defects found.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  No guest-controlled index is used in `xen/arch/x86/debug.c`. (`set_debugreg()` at `pv/misc-hypercalls.c:68` is outside this chunk and was already noted in `LEAD V-010-03`; `msr.c:360,674` already uses `array_index_nospec()` for `dr_mask[]`.)

- **c. Guest memory double-fetch and unchecked guest handles:**
  None of the 4 functions access guest memory or guest handles; all operate solely on register values and hypervisor structures (`struct cpu_policy`, `struct vcpu`, `struct vcpu_msrs`).

- **d. Locking, RCU, context-switch isolation, and teardown races:**
  - Pointer lifetimes: `d->arch.cpu_policy` is allocated during domain creation (`cpu-policy.c:943`) and outlives all vCPUs; `curr->arch.msrs` is allocated in `arch_vcpu_create()` (`domain.c:529`, `msr.c:35-40`) for every non-idle vCPU and freed only in `arch_vcpu_destroy()`. Idle vCPUs never have `DR7_ACTIVE_MASK` set, so `paravirt_ctxt_switch_to()` never calls `activate_debugregs()` on an idle vCPU. `activate_debugregs()` runs only with `curr == current` (`paravirt_ctxt_switch_to` under `__context_switch` with IRQs disabled, or `set_debugreg` guarded by `v == curr`).
  - **Defect found (`LEAD X44-0275-01`):** `activate_debugregs()` (`debug.c:99`) writes `curr->arch.dr6` into physical CPU `%dr6` (and `set_debugreg()` writes it at `pv/misc-hypercalls.c:95`; Intel VMX HVM/PVH guests write it directly once `flag_dr_dirty == 1` and `vmx_save_dr()` at `vmx.c:937` saves without clearing), while neither `paravirt_ctxt_switch_from()` (`domain.c:1999-2011`) nor `vmx_save_dr()` (`vmx.c:923-940`) resets physical `%dr6` to `X86_DR6_DEFAULT`. When a PV64 vCPU with `!(v->arch.dr7 & DR7_ACTIVE_MASK)` subsequently runs on that pCPU and triggers `#DB` (e.g., via `EFLAGS.TF` or `ICEBP`/`0xf1`) under IDT delivery (`handle_DB_IDT` at `traps.c:2200`), sticky `%dr6` bits from the previous domain (`BD`, `BS`, `BT`, plus `BLD`/`RTM` where supported, plus `B0..B3` on AMD `ICEBP`) survive into `handle_DB()` and are merged into `v->arch.dr6` by `x86_merge_dr6()`.

- **e. Reference counts:**
  None of the 4 functions acquire or drop page, domain, or grant references.

- **f. Error paths leaving state half-updated:**
  None of the 4 functions have error returns or partial-failure paths. Checked register load ordering in `activate_debugregs()` (`debug.c:95-120`): `DR0..3` are loaded before `DR7`, preventing stale `DR0..3` from firing on activation. `DR7` (line 107) is loaded before `MSR_AMD64_DR{0..3}_ADDRESS_MASK` (lines 116-119), leaving a 4-`wrmsrl` window where hardware still holds a prior domain's 32-bit `DR_MASK` (as opposed to `svm.c:316-337`, which loads `DR_MASK` first). Verified mathematically that with `CONFIG_BIGMEM` disabled in Qubes's `xen/.config` and `breakpoint_addr_ok()` (`__addr_ok`) rejecting `[0x0000800000000000, 0xffff880000000000)`, all Xen virtual mappings (slots 256..271, upper 32 bits `0xffff8000..0xffff87ff`) are disjoint in bits 63:32 from every permitted PV `DR0..3` address, so a stale 32-bit `DR_MASK` (masking bits 31:0 only) cannot match any Xen linear address during lines 114-120.

- **g. Hypercall continuations and preemption:**
  All 4 functions are constant-time straight-line code with no loops.

- **h. `ASSERT()`-only checks, `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`, and hardware faults:**
  - `x86_merge_dr6()` (`debug.c:42-43`): `ASSERT(!(dr6 & ~X86_DR6_KNOWN_MASK))` and `ASSERT(!(new & ~X86_DR6_KNOWN_MASK))` compile out in Qubes release builds (`# CONFIG_DEBUG is not set`); line 51 unconditionally restores all reserved bits via `x86_adj_dr6_rsvd(p, dr6)`. All writes to PV `v->arch.dr6` go through `arch_vcpu_regs_init()` or `x86_adj_dr6_rsvd()`, keeping `dr6 ^ X86_DR6_DEFAULT` inside `X86_DR6_KNOWN_MASK`. All current x86 hardware DR6 status bits (`B0..B3`, `BLD`, `BD`, `BS`, `BT`, `RTM`) are in `X86_DR6_KNOWN_MASK`.
  - `activate_debugregs()` (`debug.c:93`): `ASSERT(curr == current)` holds for both callers.
  - Checked fault conditions of `write_debugreg()` and `wrmsrl()`: `DR0..3` accept any 64-bit value; `curr->arch.dr6` and `curr->arch.dr7` are `unsigned int` (bits 63:32 always 0, so `mov %reg, %db6/%db7` cannot `#GP`); `MSR_AMD64_DR{0..3}_ADDRESS_MASK` writes are gated on host `boot_cpu_has(X86_FEATURE_DBEXT)` and take `uint32_t dr_mask[]` (bits 63:32 always 0, so `wrmsrl` cannot `#GP`).
  - No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` in this chunk.

- **i. Uninitialized data copied to a guest:**
  No structures are copied to guest memory. All 32 bits returned by `x86_merge_dr6()`, `x86_adj_dr6_rsvd()`, and `x86_adj_dr7_rsvd()` are explicitly set or masked. Stale cross-domain hardware `%dr6` bit leakage into `v->arch.dr6` is recorded as `LEAD X44-0275-01`.

- **j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs:**
  `CONFIG_PV32` is off in Qubes. On Intel VMX, HVM/PVH domains share physical CPU `%dr6` with PV64 domains because VMCS has no `GUEST_DR6` field; on AMD SVM, HVM/PVH domains use `vmcb->_dr6` while PV64 domains (dom0 and stub domains) still share physical CPU `%dr6` with each other (`LEAD X44-0275-01`). Foreign-vCPU `set_debugreg()` (`arch_set_info_guest`) skips `activate_debugregs()` via `v == curr`; its `curr->domain->arch.cpu_policy` mismatch (`pv/misc-hypercalls.c:60`) is outside this chunk and already recorded in `LEAD X44-0088-01`.

- **k. XSM:**
  `CONFIG_XSM` is disabled under Qubes defaults (dummy policy). `do_set_debugreg` and `VCPUOP_initialise` (on self) are unprivileged for PV64 stub domains; `XEN_DOMCTL_setvcpucontext` and `XEN_DOMCTL_sethvmcontext` remain `XSM_PRIV` (dom0-only).

- **l. XSA history:**
  `xsa-history.tsv` lists `-` for `xen/arch/x86/debug.c` because the file was recreated in 2023 (`aa39130d2b`) and `activate_debugregs()` moved from `xen/arch/x86/traps.c` in 2025 (`90ebf9905b`). Tracing the ancestors of this code in `traps.c` and `debugreg.h` shows direct lineage to **XSA-260** (`f7d457524c`, resetting hardware `%dr6` to `X86_DR6_DEFAULT` in `do_debug` so hypervisor debug state does not leak into guests) and **XSA-444** (`5d54282f984b`, syncing stale AMD `DR_MASK` MSRs left in hardware across context switches in `activate_debugregs()` / `svm.c`). Checking completeness of those two fixes exposed `LEAD X44-0275-01`: physical `%dr6` is still dirtied by `activate_debugregs()` / `set_debugreg()` / Intel VMX guests and left stale across context switches into PV64 domains with inactive `DR7`.
