# Bug-Class Checklist — X44-0025 (`xen/include/hypercall-defs.c:1-299`)

Tree: `r44` (Xen 4.22.0 + Qubes `main` queue).
Chunk type: special zero-function chunk (`xen/include/hypercall-defs.c`, 299 lines, 0 C functions, 56 prototype lines, 44 table rows).
Qubes r44 build config active macros: `CONFIG_X86=y`, `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_GRANT_TABLE=y`, `CONFIG_IOREQ_SERVER=y`, `CONFIG_SYSCTL=y`, `CONFIG_PAGING=y`, `CONFIG_HYPFS=y`; disabled: `CONFIG_PV32`, `CONFIG_ARGO`, `CONFIG_KEXEC`, `CONFIG_XSM`, `CONFIG_PV_SHIM`, `CONFIG_PV_SHIM_EXCLUSIVE`, `CONFIG_ARM`.
Active generated dispatch macros: `call_handlers_pv64` (40 hypercalls), `call_handlers_hvm64` (21 hypercalls), `call_handlers_hvm32` (21 hypercalls).

## Scope Note Verification (`scope.tsv`)
`scope.tsv` marks `xen/include/hypercall-defs.c` as class `G` ("hypercall table source; scripts/gen_hypercall.awk turns it into the per-guest-type dispatch tables (which hypercalls HVM, PVH and PV64 callers may make, with how many arguments)").
- Class `G` is accurate: HVM, PVH, PV64 stub domains, and driver domains all dispatch hypercalls through the macros generated from this table (`xen/arch/x86/hvm/hypercall.c:163,175,206,213`, `xen/arch/x86/pv/hypercall.c:47,110`).
- Clarification: HVM and PVH guests reach BOTH `call_handlers_hvm64` (in 64-bit mode) and `call_handlers_hvm32` (in 32-bit, 16-bit, or real mode — PVH starts in 32-bit mode and any CPL-0 HVM/PVH kernel can switch modes). `gen_hypercall.awk` also emits the C prototypes included via `xen/include/xen/hypercall.h:25` and the `hypercall_args_*` arrays used by `clobber_regs()` in debug builds.

## Per-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `xen/include/hypercall-defs.c:107-212` (all 56 prototype declarations) and `xen/scripts/gen_hypercall.awk:20-52,250-316` (cast generation, priority bitmask, argument count arrays).
- Checked `uint64_t mask = (num) > 63 ? 0 : 1ULL << (num);` emitted by `gen_hypercall.awk:268`: at all call sites (`hvm_hypercall` `unsigned long eax`, `hvm_do_multicall_call` `xen_ulong_t`/`uint32_t` `call->op`, `_pv_hypercall` `unsigned long eax`, `pv_do_multicall_call` `unsigned long op`), `num` is unsigned, so values `>= 64` safely yield `mask = 0` and fall through to `default: ret = -ENOSYS;` without undefined shift behavior.
- Checked all parameter type casts generated in `call_handlers_{pv64,hvm64,hvm32}` (e.g., `(domid_t)(a1)` for `dm_op`, `(domid_t)(a4)` for `update_va_mapping_otherdomain`, `(unsigned int)(aN)` for counts/cmds, `(s_time_t)(a1)` vs `(uint32_t)(a1), (uint32_t)(a2)` for `set_timer_op`, `(unsigned long)(a2)` for `multicall` `nr_calls`) against every handler definition in `r44`. All 51 directly called handlers and 3 HVM-delegated compat handlers match their C definitions identically; compiler type-checking is enforced because every handler translation unit includes `<xen/hypercall.h>`.
- Checked `hypercall_args_{pv64,hvm64,hvm32}` argument counts (`gen_hypercall.awk:308-314`): every active hypercall has the exact parameter count of its corresponding `do`/`hvm`/`compat` prototype (notably `set_timer_op` has 1 in `pv64`/`hvm64` and 2 in `hvm32`), and `clobber_regs()` is only invoked when `ret != -ENOSYS`, guaranteeing `num` is within the designated-initializer array bounds.
- Checked `multicall` `nr_calls` (`hypercall-defs.c:135,172`): both `do_multicall` and `compat_multicall` take `unsigned long nr_calls` matching `xen/common/multicall.c:37` (the `"hi"` continuation format in `multicall.c:124` belongs to chunk `xen/common/multicall.c`, not this table).
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `xen/include/hypercall-defs.c` and the generated `xen/hypercall-defs.h` dispatch code: dispatch uses `if`/`switch ( num )` (no jump table array indexed directly in `hypercall-defs.h`).
- Checked the `hypercall_args_*` lookup in `xen/arch/x86/include/asm/hypercall.h:76-79`: `clobber_regs` wraps the guest hypercall number `n` in `array_access_nospec(t ## b, n)` (and `clobber_regs64`/`clobber_regs32` bodies are empty in release builds).
- Leads produced: none.

### c. Guest memory read twice (double fetch) / unchecked guest handles
- `xen/include/hypercall-defs.c` performs no guest memory reads directly, but defines pointer-to-handle translations (`handle: uint unsigned int`, `const_void const void`, `const_char const char`, lines 92-94; `defhandle: multicall_entry_compat_t`, `compat_platform_op_t`, lines 96-105) and generates `(XEN_GUEST_HANDLE_PARAM(T)){ _p(aN) }` casts (`gen_hypercall.awk:25-26`).
- Verified every pointer parameter across all 56 prototypes maps to the exact `XEN_GUEST_HANDLE_PARAM(...)` type expected by its handler (`const_trap_info_t`, `const_void`, `const_char`, `uint`, `void`, struct handles).
- Verified 32-bit `hvm32` handle zero-extension (`_p(aN)` on `uint32_t` register/multicall args) cannot collide with `COMPAT_ARG_XLAT_VIRT_BASE` (which lives in high 64-bit Xen VA space).
- Leads produced: none.

### d. Locking, RCU, teardown races, and use-after-free
- `xen/include/hypercall-defs.c` contains no locks, RCU sections, or object lifecycles; it only generates compile-time prototypes and dispatch macros.
- Leads produced: none.

### e. Reference counts
- `xen/include/hypercall-defs.c` performs no reference-count operations (`get_page`/`put_page`/`get_domain`/`put_domain`/grant refs).
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked `gen_hypercall.awk:39-49,250-305` error/default handling: any unmapped hypercall number in `call_handlers_{pv64,hvm64,hvm32}` sets `ret = -ENOSYS` without invoking any handler or mutating state.
- Checked `tmem_op` (line 283, all `-`) and disabled `#ifdef` rows (`kexec_op`, `argo_op`, `#elif CONFIG_PV_SHIM` `grant_table_op`): omitted cleanly from generated switch statements and fall into `-ENOSYS`.
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked every `hypercall_create_continuation()` call site across `r44` against the argument counts and types declared in `xen/include/hypercall-defs.c` (`console_io`, `domctl`, `paging_domctl_cont`, `memory_op`, `mmuext_op`, `mmu_update`, `update_va_mapping`, `update_va_mapping_otherdomain`, `hvm_op`, `dm_op`, `vcpu_op`, `platform_op`, `set_trap_table`, `grant_table_op`, `kexec_op`, `sysctl`, `event_channel_op`, `multicall`): every continuation op matches an entry in the caller's active dispatch table and preserves the expected argument count (noting `multicall.c:124`'s `"hi"` format is outside this chunk and only self-truncates `nr_calls > UINT_MAX`).
- Checked that `hvm_hypercall` sets `curr->hcall_compat = true` before `call_handlers_hvm32` and restores it afterward, so `hypercall_create_continuation` uses 32-bit registers (`ebx..edi`) for `hvm32` and 64-bit registers (`rdi..r8`) for `hvm64`/`pv64`.
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `xen/include/hypercall-defs.c` has no runtime assertions or panic paths.
- Checked `gen_hypercall.awk` build-time checks (`do_err` on invalid syntax, >5 params, invalid priority, missing prototype/prefix): all 44 table rows and 56 prototypes pass preprocessing and generation cleanly under Qubes `r44` config.
- Leads produced: none.

### i. Uninitialised data copied to guest
- `xen/include/hypercall-defs.c` performs no guest copies directly.
- Checked return-value width handling for `hvm32` (`rettype: compat int` at line 78; `do_*` and `hvm_*` returning `long` assigned to 32-bit `regs->eax` or `compat_multicall_entry.result`): no hypervisor pointer/stack data is leaked via return-value conversion.
- Leads produced: none.

### j. 32-bit compat translation and PV/HVM/PVH differences
- Audited every single hypercall row across `pv64` (40 active), `hvm64` (21 active), and `hvm32` (21 active); `pv32` (`CONFIG_PV32=n`) and `arm` (`CONFIG_ARM=n`) are not built.
- Verified all 19 PV-only hypercalls (`set_trap_table`, `mmu_update`, `set_gdt`, `stack_switch`, `set_callbacks`, `fpu_taskswitch`, `sched_op_compat`, `set_debugreg`, `get_debugreg`, `update_descriptor`, `update_va_mapping`, `event_channel_op_compat`, `physdev_op_compat`, `update_va_mapping_otherdomain`, `iret`, `set_segment_base`, `nmi_op`, `callback_op`, `mca`) have `-` in both `hvm32` and `hvm64`.
- Verified all 11 `hvm32` entries that route through compat translation (`platform_op`, `multicall`, `set_timer_op`, `vcpu_op`, `mmuext_op`, `xsm_op`, `sched_op`, `dm_op` directly via `compat_*`; `memory_op`, `grant_table_op`, `physdev_op` via `hvm_*` checking `curr->hcall_compat`).
- Verified all 10 `hvm32` entries that route directly to `do_*` without a separate `compat_*` wrapper:
  1. `xen_version` (`do_xen_version`): checks `curr->hcall_compat` for `XENVER_platform_parameters`; other structs verified via `CHECK_{build_id,compile_info,feature_info,varbuf}`.
  2. `console_io` (`do_console_io`): scalar `unsigned int` args + `char *` handle; gated by `xsm_console_io`.
  3. `vm_assist` (`do_vm_assist`): two `unsigned int` args.
  4. `event_channel_op` (`do_event_channel_op`): all `evtchn_*` structs verified 32/64-identical via `CHECK_evtchn_*` in `xen/common/compat/xlat.c`.
  5. `hvm_op` (`do_hvm_op`): all public structs (`xen_hvm_param`, `xen_hvm_get_mem_type`, `xen_hvm_pagetable_dying`, `xen_hvm_get_time`, `xen_hvm_xentrace`, `xen_hvm_evtchn_upcall_vector`) have identical 32/64 layouts, and `HVMOP_altp2m` explicitly dispatches `current->hcall_compat ? compat_altp2m_op(arg) : do_altp2m_op(arg)`.
  6. `sysctl` (`do_sysctl`), `domctl` (`do_domctl`), `paging_domctl_cont` (`do_paging_domctl_cont`): tools ABI structs use `uint64_aligned_t` and `XEN_GUEST_HANDLE_64` for 32/64 layout invariance.
  7. `xenpmu_op` (`do_xenpmu_op`): verified via `CHECK_pmu_params` (and disabled under Qubes defaults).
  8. `hypfs_op` (`do_hypfs_op`): verified via `CHECK_hypfs_dirlistentry` and gated by `xsm_hypfs_op(XSM_PRIV)`.
- Checked dead/unused declarations generated when `CONFIG_COMPAT=y` and `CONFIG_PV32=n`: `compat_xen_version` (line 119; never defined anywhere in Xen, never referenced in the table), plus `compat_callback_op` (line 123), `compat_iret` (line 128), `compat_nmi_op` (line 129) whose definitions are `#ifdef CONFIG_PV32`. Harmless header declarations only; no dispatch entry references them.
- Leads produced: none.

### k. XSM checks (stub domain / driver domain / unprivileged guest exposure)
- Checked every hypercall exposed to PV64 stub domains (40 active in `pv64`) and to HVM/PVH/driver domains (21 active in `hvm64`/`hvm32`) under Qubes defaults (`CONFIG_XSM=n`, dummy policy in `xen/include/xsm/dummy.h`):
  - Dom0-only hypercalls exposed in `pv64`/`hvm64`/`hvm32` (required because PVH dom0 uses the HVM tables):
    - `platform_op`: gated by `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:254`).
    - `sysctl`: gated by `xsm_sysctl(XSM_PRIV)` (`xen/common/sysctl.c:45`).
    - `hypfs_op`: gated at entry by `xsm_hypfs_op(XSM_PRIV)` (`xen/common/hypfs.c:687`).
    - `mca` (`pv64` only): gated at entry by `xsm_do_mca(XSM_PRIV)` (`xen/arch/x86/cpu/mcheck/mce.c:1362`).
    - `paging_domctl_cont`: gated by `xsm_domctl(XSM_PRIV)` (`xen/arch/x86/mm/paging.c:746`). Note: `paging.c:742-744` calls `rcu_lock_domain_by_id(op.domain)` and returns `-ESRCH` before `xsm_domctl` (unlike `do_domctl` which masks `!d` to `-EPERM` for non-control callers since commit `a89ca78901`), creating a minor domid-existence oracle; that check sits in `xen/arch/x86/mm/paging.c` (chunk `X44-0126`), not in `hypercall-defs.c`, and the same `-ESRCH` pattern exists in several guest-reachable hypercalls (`hvm_op`, `mmuext_op`, `memory_op`, `event_channel_op`).
  - `mmuext_op` exposed in `hvm32`/`hvm64` (`#ifdef CONFIG_PV`, line 263): needed for PVH dom0 to pin/unpin PV guest page tables; `do_mmuext_op` enforces `is_pv_domain(pg_owner)` (line 3498), `xsm_mmuext_op(XSM_TARGET, currd, pg_owner)` (line 3504), and restricts HVM callers to `PIN_L{1..4}_TABLE`/`UNPIN_TABLE` (lines 3525-3539), so no unprivileged HVM/PVH/driver domain can pass both checks.
  - `hvm_op` exposed in `pv64` (line 272): needed by PV64 dom0 and PV64 stub domains (`XSM_TARGET` -> `XSM_DM_PRIV`) to access target HVM params/mem_type; HVM-only subops (`set_evtchn_upcall_vector`, `flush_tlbs`, `pagetable_dying`, `altp2m`) verify `is_hvm_domain`, and `monitor_guest_request` is a no-op when `guest_request_enabled` is false.
  - `domctl` (line 278), `dm_op` (line 289), `physdev_op` (line 270), `physdev_op_compat` (line 251), `memory_op` (line 244), `grant_table_op` (line 253), `sched_op` (line 267): legitimately needed by PV64 stub domains (`XSM_DM_PRIV`/`XSM_TARGET` for their target HVM domain) and/or HVM/PVH guests; privileged sub-ops enforce `XSM_PRIV` or `is_hardware_domain`.
  - `xsm_op` (line 265): with `CONFIG_XSM=n`, `do_xsm_op`/`compat_xsm_op` return `-ENOSYS` immediately (upstream 4.23 commit `7f659ae00a` subsequently wrapped `xsm_op` in `#ifdef CONFIG_XSM`).
  - `console_io` (line 250): blocked for non-console unprivileged guests by `xsm_console_io` (`CONFIG_VERBOSE_DEBUG=n`).
  - `xenpmu_op` (line 287): unconditionally returns `-EOPNOTSUPP` under Qubes defaults (`opt_vpmu_enabled=0`).
- Leads produced: none.

### l. Chunk's own XSA history
- `xsa-history.tsv` lists no XSAs directly touching `xen/include/hypercall-defs.c`.
- Checked related hypercall-dispatch XSAs in `xsa-history.tsv` (`XSA-213` multicall early exit, `XSA-273` PTE update `-ERESTART`, `XSA-296` `hypercall_create_continuation` format `BUG()`, `XSA-444` PV debugreg audit, `XSA-454` `hypercall_xlat_continuation` `BUG_ON`, `XSA-499` `platform_op` XSM placement): none recur in `xen/include/hypercall-defs.c` or `gen_hypercall.awk`.
- Also compared `r44` vs `r43` (`xen/include/hypercall-defs.c` and `xen/scripts/gen_hypercall.awk`) and newest upstream `dev-qubes` (4.23-unstable): `r44` dropped `xenoprof_op`, unified `multicall` `nr_calls` to `unsigned long`, changed `do_update_descriptor`'s `desc` from `seg_desc_t` to `uint64_t`, and added `#ifdef CONFIG_SYSCTL` and `CONFIG_PAGING` guards. Upstream 4.23 only added build-cleanup `#ifdef CONFIG_PV` around `mmuext_op` prototypes (`5db702e3b2`) and `#ifdef CONFIG_XSM` around `xsm_op` (`7f659ae00a`); neither represents a security defect in `r44`.
- Leads produced: none.
