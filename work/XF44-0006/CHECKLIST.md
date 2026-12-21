# Bug-Class Checklist — X44-0006

Chunk: `X44-0006` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` `9b0525df4bcc`) | class `G` | 210 lines | 1 function
File range: `xen/arch/x86/domctl.c:1447-1656` (`arch_get_info_guest` at lines 1457-1646, plus `#ifdef CONFIG_COMPAT` `CHECK_FIELD_` block at lines 1448-1455 and Emacs trailer at lines 1648-1656).

Qubes OS defaults verified in `/srv/lanes/xenwave/trees/r44/xen/.config`:
`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`; `CONFIG_PV32`, `CONFIG_XSM`, `CONFIG_SHADOW_PAGING`, `CONFIG_DEBUG` are unset.

## Scope & Reachability Check (`scope.tsv` vs Code)

`scope.tsv` classifies `xen/arch/x86/domctl.c` as `G` with reachability note `"hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers"`.

- **File-level vs chunk-level accuracy:** The file-level `G` classification is accurate for other functions in `xen/arch/x86/domctl.c` (specifically `arch_do_domctl` cases such as `XEN_DOMCTL_bind_pt_irq`, `XEN_DOMCTL_unbind_pt_irq`, and `XEN_DOMCTL_ioport_mapping` that check `XSM_DM_PRIV` and are reachable from a PV64 stub domain). However, for **chunk X44-0006** (`arch_get_info_guest`, lines 1457-1646), the sole caller in the hypervisor is `do_domctl()` case `XEN_DOMCTL_getvcpucontext` at `xen/common/domctl.c:813`.
- **Direct hypercall reachability:** `XEN_DOMCTL_getvcpucontext` is not in the pre-XSM `do_domctl()` fast-path switch (`xen/common/domctl.c:377-548`), so every call hits `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550`. Under Qubes defaults (`CONFIG_XSM` unset), `xsm_domctl()` (`xen/include/xsm/dummy.h:151-175`) delegates `default:` to `xsm_default_action(XSM_PRIV, current->domain, d)` (`dummy.h:97-100`), which permits only `is_control_domain(current->domain)` (`d->is_privileged`, set only for dom0 in `xen/arch/x86/setup.c:1077`) and returns `-EPERM` to every HVM/PVH qube, PV64 stub domain, and driver domain.
- **Indirect data reachability:** Even though no untrusted domain can invoke `XEN_DOMCTL_getvcpucontext`, dom0 toolstack paths (`xc_vcpu_getcontext()` in `tools/libs/ctrl/xc_domain.c:489`, called by `xg_resume.c`, `xg_core.c`, `xg_sr_save_x86_pv.c`, `xenctx.c`, `gdbsx`) can call `arch_get_info_guest()` targeting an untrusted HVM/PVH or PV64 stubdom vCPU whose register/FPU/control/debug/trap/callback state was shaped by the guest. Every bug class below was therefore checked both for direct reachability and for guest-influenced target-vCPU state during a dom0 call.

## Bug-Class Pass (a-l)

### a. Sizes, counts, indices, overflow, truncation, signedness, off-by-one, missing upper bounds
- **Checked**:
  - `domctl.c:1470-1471`: `BUILD_BUG_ON(sizeof(c.nat->fpu_ctxt) != sizeof(xsave_area->fpu_sse))` enforces exact 512-byte match for `memcpy(&c.nat->fpu_ctxt, &xsave_area->fpu_sse, sizeof(c.nat->fpu_ctxt))`. Caller (`xen/common/domctl.c:804-805`) enforces `sizeof(struct vcpu_guest_context) >= sizeof(struct compat_vcpu_guest_context)` and `domctl.c:1448-1455` (`CHECK_FIELD_(struct, vcpu_guest_context, fpu_ctxt)`) verifies identical offset/type for `fpu_ctxt.x` in native and compat layouts.
  - `domctl.c:1509-1511`: `memcpy(c.nat->trap_ctxt, v->arch.pv.trap_ctxt, sizeof(c.nat->trap_ctxt))` copies `256 * sizeof(struct trap_info)` (4096 bytes), matching `v->arch.pv.trap_ctxt = xzalloc_array(struct trap_info, X86_IDT_VECTORS)` at `xen/arch/x86/pv/domain.c:353` (`X86_IDT_VECTORS == 256`).
  - `domctl.c:1536-1538` (`#ifdef CONFIG_COMPAT`, dead when `!CONFIG_PV32`): loop `i < ARRAY_SIZE(c.cmp->trap_ctxt)` (256) matches `X86_IDT_VECTORS`.
  - `domctl.c:1543-1547`: `i < ARRAY_SIZE(v->arch.dr)` (4) writes `debugreg[0..3]`, then `debugreg[6]` and `debugreg[7]`, all within `unsigned long debugreg[8]`.
  - `domctl.c:1554-1557`: reads `v->arch.hvm.guest_cr[0,2,3,4]` (array size 5) into `c.nat->ctrlreg[0,2,3,4]` (array size 8).
  - `domctl.c:1589-1596`: `i < ARRAY_SIZE(v->arch.pv.gdt_frames)` (`FIRST_RESERVED_GDT_PAGE == 14`) copies 14 entries and zero-fills `i = 14..15` up to `ARRAY_SIZE(c.nat->gdt_frames)` (16), with `BUILD_BUG_ON(ARRAY_SIZE(c.nat->gdt_frames) != ARRAY_SIZE(c.cmp->gdt_frames))` at line 1592.
  - `domctl.c:1600-1601`: `i < ARRAY_SIZE(v->arch.pv.ctrlreg)` (8) matches `c.nat->ctrlreg[8]` and `c.cmp->ctrlreg[8]`.
  - `domctl.c:1623-1627`: `xen_pfn_to_cr3(pfn)` shifts `unsigned long` left by 12; `v->arch.guest_table{,_user}` holds validated MFNs.
  - Caller `xen/common/domctl.c:794-795`: `op->u.vcpucontext.vcpu` (`uint16_t`) is bounds-checked `< d->max_vcpus` and `d->vcpu[vcpu] != NULL` before calling `arch_get_info_guest`.
- **Leads produced**: None.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- **Checked**:
  - `arch_get_info_guest()` has no guest-controlled array indices; all loops (`dr[4]`, `gdt_frames[14..16]`, `ctrlreg[8]`, `trap_ctxt[256]`) iterate over compile-time fixed array sizes.
  - All `is_pv_domain(d)` and `is_hvm_domain(d)` checks wrap `evaluate_nospec()` (`xen/include/xen/sched.h:1177`), verified as `lfence` instructions in compiled `xen-syms` (`arch_get_info_guest`).
  - Caller `xen/common/domctl.c:794-795` indexes `d->vcpu[op->u.vcpucontext.vcpu]` only after `xsm_domctl(XSM_PRIV)` (dom0-only).
- **Leads produced**: None.

### c. Double fetch, use after check without private copy, guest memory copy helpers
- **Checked**:
  - `arch_get_info_guest()` does not access guest memory at all; it writes strictly into the Xen-heap buffer `c.nat` allocated via `xzalloc(struct vcpu_guest_context)` in `xen/common/domctl.c:808`.
  - In the caller (`xen/common/domctl.c:322,820-825,961`), `op` is copied once with `copy_from_guest(op, u_domctl, 1)` (checked handle), the result `c.nat` is copied out with checked `copy_to_guest()`, and `__copy_to_guest(u_domctl, op, 1)` reuses the handle already checked by `copy_from_guest`.
- **Leads produced**: None.

### d. Locking, lock order, RCU, teardown races, UAF
- **Checked**:
  - Caller `xen/common/domctl.c:370` acquires an RCU reference `d = rcu_lock_domain_by_id(op->domain)` before `xsm_domctl`, acquires global `domctl_lock` at line 591 (serializing against `domain_kill()` at `xen/common/domctl.c:756` and `XEN_DOMCTL_setvcpucontext` at line 602), verifies `v != current` and `v->is_initialised` at lines 796-800, and calls `vcpu_pause(v)` at line 811 (`vcpu_sleep_sync(v)` -> `sync_vcpu_execstate(v)`) before invoking `arch_get_info_guest(v, c)` at line 813, releasing with `vcpu_unpause(v)` at line 816.
  - Because `d` is RCU-locked, `complete_domain_destroy()` (`xen/common/domain.c:1480`), which calls `arch_vcpu_destroy(v)` -> `vcpu_destroy_fpu(v)` (`XVFREE(v->arch.xsave_area)`) and `pv_vcpu_destroy(v)` (`XFREE(v->arch.pv.trap_ctxt)`), cannot run until after `rcu_unlock_domain(d)` at `xen/common/domctl.c:959`.
  - Checked race with `domain_kill()` (`DOMDYING_dying` / `DOMDYING_dead`): `domain_kill()` runs under `domctl_lock`, and while `domain_relinquish_resources()` drops page tables (`vcpu_destroy_pagetables()` sets `v->arch.guest_table = pagetable_null()` for 64-bit PV and empties `l4e` for 32-bit PV without freeing `v->arch.xsave_area`, `v->arch.pv.trap_ctxt`, or VMCS/VMCB), `arch_get_info_guest()` handles `guest_table == pagetable_null()` safely in 64-bit mode (`xen_pfn_to_cr3(0) == 0`, `pagetable_is_null(guest_table_user)` checked at line 1626). For HVM, `vmx_vmcs_try_enter(v)` (`vmx.c:1218`) and `svm_get_segment_register()` (`svm.c:608`) remain valid until `arch_vcpu_destroy()` post-RCU.
  - Checked race with guest-initiated `VCPUOP_initialise` (`domain_lock(d)` only, not `domctl_lock`) and `vcpu_reset()` (`vcpu_pause(v)` + `domain_lock(d)`): `VCPUOP_initialise` refuses already-initialised vCPUs (`v->is_initialised ? -EEXIST`), and `getvcpucontext` requires `v->is_initialised` (`domctl.c:800`); `vcpu_reset()` for HVM AP INIT-SIPI (`vlapic.c:291`) calls `vcpu_pause(v)` and only modifies `async_exception_*` and `pause_flags`/`is_initialised` without freeing `xsave_area` or VMCS/VMCB.
  - Checked `v->arch.xsave_area` lifetime: allocated in `arch_vcpu_create()` (`domain.c:522` -> `vcpu_init_fpu()` -> `xstate_alloc_save_area()`), freed only in `arch_vcpu_destroy()` post-RCU, and synchronized to memory by `vcpu_pause(v)` -> `sync_vcpu_execstate(v)` -> `__context_switch()` -> `vcpu_save_fpu(p)`.
  - Checked `v->arch.pv.trap_ctxt` lifetime: allocated in `pv_vcpu_initialise()` (`pv/domain.c:353`), freed only in `pv_vcpu_destroy()` post-RCU, and guarded by `if ( is_pv_domain(d) )` at lines 1509 and 1534.
  - Checked `VCPU_MAP_XSAVE_AREA` / `VCPU_UNMAP_XSAVE_AREA` pairing at lines 1469-1472: unconditionally paired with no early returns between them.
  - Checked `map_domain_page` / `unmap_domain_page` pairing at lines 1633-1636 (`#ifdef CONFIG_COMPAT`, dead under `!CONFIG_PV32`): paired with no early returns.
- **Leads produced**: None.

### e. Reference counts
- **Checked**:
  - `arch_get_info_guest()` acquires or drops no page, domain, or grant reference counts.
  - Its only mapping operations are `VCPU_MAP_XSAVE_AREA` / `VCPU_UNMAP_XSAVE_AREA` (lines 1469-1472, currently directmap pointer no-ops in `xstate.h:158,172`) and `map_domain_page` / `unmap_domain_page` (lines 1633-1636, dead under `!CONFIG_PV32`), both balanced on every path.
  - Caller `xen/common/domctl.c` balances `rcu_lock_domain_by_id` / `rcu_unlock_domain`, `domctl_lock_acquire` / `domctl_lock_release`, `vcpu_pause` / `vcpu_unpause`, and `xzalloc` / `xfree` on every exit path.
- **Leads produced**: None.

### f. Error paths that leave state half-updated
- **Checked**:
  - `arch_get_info_guest()` returns `void`, mutates no hypervisor or target-vCPU state (read-only on `v` and `d`, writes only to caller-owned scratch buffer `c`), and has no error return paths.
  - Note on non-security code-quality/UB observation in lines 1504-1507 (and 1529-1532): for an HVM/PVH vCPU, `arch_get_info_guest()` executes lines 1504-1507 reading inactive union members `v->arch.pv.{es,ds,fs,gs}` (which alias `v->arch.hvm.n1asid` padding + `v->arch.hvm.msr_tsc_adjust` in `union { struct pv_vcpu pv; struct hvm_vcpu hvm; }` at `xen/arch/x86/include/asm/domain.h:634-637`) before lines 1562-1570 unconditionally overwrite all four `c.nat->user_regs.{ds,es,fs,gs}` fields from VMCS/VMCB. No wrong value escapes `arch_get_info_guest()` and no state is corrupted here. (Note: the symmetric write in `arch_set_info_guest()` at `xen/arch/x86/domain.c:1278-1281` is outside this chunk—chunk X44-0003—and actually clobbers `v->arch.hvm.msr_tsc_adjust` when dom0 calls `XEN_DOMCTL_setvcpucontext` on an HVM domain.)
- **Leads produced**: None.

### g. Hypercall continuations and preemption
- **Checked**:
  - `arch_get_info_guest()` does fixed, bounded O(1) work (copies 512 B FPU/SSE, ~24 registers, 4 KiB `trap_ctxt`, 6 debugregs, 14 GDT frames, 8 CRs, and up to 6 VMCS/VMCB segment reads + 1 `hvm_get_reg` read). No guest-controlled loop bounds, no preemption needed, no continuation state.
- **Leads produced**: None.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- **Checked**:
  - `domctl.c:1618`: `BUG_ON((c(user_regs.eflags) & X86_EFLAGS_IOPL) != 0);` inside the PV (`else` of `is_hvm_domain(d)`) branch.
  - Exhaustively audited every path that writes `v->arch.user_regs.eflags` / `rflags` for PV64 vCPUs to determine whether a PV64 guest (e.g. a stubdom) could ever leave `X86_EFLAGS_IOPL` non-zero in `v->arch.user_regs.eflags` and trigger this `BUG_ON()` when dom0 later calls `XEN_DOMCTL_getvcpucontext`:
    - `arch_vcpu_regs_init()` (`xen/arch/x86/domain.c:500`): sets `X86_EFLAGS_MBS` (IOPL = 0).
    - `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:1017`): sets `X86_EFLAGS_IF | X86_EFLAGS_MBS` (IOPL = 0).
    - `arch_set_info_guest()` (`xen/arch/x86/domain.c:1275,1335-1336`): copies `rflags` at line 1275, then clears `X86_EFLAGS_IOPL` at line 1336. Even if `arch_set_info_guest()` returned `-EINVAL` at line 1317 (`vm_assist` check, before line 1336), `v->is_initialised` is only set at line 1608 (`VCPUOP_initialise` refuses already-initialised vCPUs at `common/domain.c:2007`, and `XEN_DOMCTL_getvcpucontext` rejects `!v->is_initialised` at `common/domctl.c:800`; only dom0 can call `XEN_DOMCTL_setvcpucontext` on an already-initialised PV vCPU, and even then only dom0 supplies `c.nat->user_regs.rflags` and `vm_assist`).
    - `do_iret()` (`xen/arch/x86/pv/iret.c:83-85`): masks out `X86_EFLAGS_IOPL | X86_EFLAGS_VM`.
    - `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1387-1406`): temporarily ORs `curr->arch.pv.iopl` while running on `current`, then unconditionally masks `regs->eflags &= ~X86_EFLAGS_IOPL` before returning (cannot be context-switched mid-function).
    - `restore_all_guest` / `iret_exit_to_guest` (`xen/arch/x86/x86_64/entry.S:235,268`): masks out `X86_EFLAGS_IOPL | X86_EFLAGS_VM` before returning to Ring 3, so hardware Ring 3 execution always has `RFLAGS.IOPL == 0` and cannot modify IOPL (`popf` ignores IOPL at CPL 3).
    - `create_bounce_frame` / `load_segments` failsafe (`xen/arch/x86/domain.c:1873,1911-1912,1947-1948`; `entry.S:592`): clears `X86_EFLAGS_IOPL`.
    - Therefore no PV64 guest can set `X86_EFLAGS_IOPL` in `v->arch.user_regs.eflags`, and `BUG_ON` at line 1618 is unreachable from an untrusted guest.
  - `hvm_get_segment_register()` (`vmx.c:1258`, `svm.c:644`) and `hvm_get_reg()` (`vmx.c:2784`, `svm.c:2352`): called only with fixed valid constants `x86_seg_{cs,ss,ds,es,fs,gs}` and `MSR_SHADOW_GS_BASE`, so neither `BUG()` nor `domain_crash()` can trigger.
- **Leads produced**: None.

### i. Uninitialised data copied to guest (padding, partial structures)
- **Checked**:
  - Caller `xen/common/domctl.c:808` allocates `c.nat` via `xzalloc(struct vcpu_guest_context)`, pre-zeroing the entire structure including all padding bytes (`_pad0.._pad6`, `error_code`, `entry_vector`, `saved_upcall_mask`, `ctrlreg[1,5..7]` for HVM, `debugreg[4..5]`, `gdt_frames[14..15]`, etc.). This was fixed in commit `3b2eeb7412` ("xen/domctl: Fix Xen heap leak via XEN_DOMCTL_getvcpucontext").
  - `xsave_area` is zero-allocated via `_xvzalloc()` (`xstate.c:548`) and updated only by hardware `XSAVE`/`FXSAVE` or `vcpu_setup_fpu`/`vcpu_reset_fpu`; `v->arch.pv.trap_ctxt` is zero-allocated via `xzalloc_array()` (`pv/domain.c:353`) and populated from validated guest `trap_info` entries.
  - For HVM vCPUs, the temporary read of inactive union members `v->arch.pv.{es,ds,fs,gs}` at lines 1504-1507 is unconditionally overwritten at lines 1562-1570 (`c.nat->user_regs.{ds,es,fs,gs} = sreg.sel`) before `arch_get_info_guest()` returns, so no union bytes leak to the caller.
  - Even if any data were leaked, the sole caller under Qubes defaults is dom0 (`XSM_PRIV`).
- **Leads produced**: None.

### j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- **Checked**:
  - `CONFIG_COMPAT=y` is enabled in Qubes `xen/.config`, while `CONFIG_PV32` is unset. `is_pv_32bit_domain(d)` (`xen/include/xen/sched.h:1185-1192`) is statically `return false;` under `!CONFIG_PV32`, so the compiler constant-folds `bool compat = false` and eliminates every `else` (`c.cmp->...`) branch in `arch_get_info_guest()` (verified in `objdump` of `build-r44/xen/xen-syms`: no compat code exists in compiled `arch_get_info_guest`).
  - Checked HVM/PVH vs PV64 paths:
    - PV64 (`!is_hvm_domain(d)`): copies `v->arch.pv.vgc_flags & ~VGCF_in_kernel`, `user_regs`, `v->arch.pv.{es,ds,fs,gs}`, `trap_ctxt`, `dr[0..3]/dr6/dr7|dr7_emul`, `ldt_*`, `gdt_*`, `kernel_ss/sp`, `ctrlreg[0..7]` (with `ctrlreg[3]` and `ctrlreg[1]` overwritten from `guest_table{,_user}`), callbacks, `fs_base`/`gs_base_*`, merges `v->arch.pv.iopl` into `eflags`, sets `VGCF_in_kernel` via `guest_kernel_mode()`, and sets `vm_assist`.
    - HVM/PVH (`is_hvm_domain(d)`): sets `flags = VGCF_i387_valid | (online ? VGCF_online : 0)`, copies `user_regs` GPRs/`rip`/`rflags`/`rsp`, `dr[0..3]/dr6/dr7`, `guest_cr[0,2,3,4]`, overwrites `cs,ss,ds,es,fs,gs` selectors and `fs_base` from VMCS/VMCB via `hvm_get_segment_register()`, fetches `MSR_SHADOW_GS_BASE` via `hvm_get_reg()`, assigns `gs_base_kernel`/`gs_base_user` based on `ring_0(&c.nat->user_regs)`, and sets `vm_assist`.
    - Minor note on HVM `ring_0(&c.nat->user_regs)` (line 1574): checks `(cs.sel & 3) == 0` rather than `hvm_get_cpl(v) == 0` (which can differ in real/unrestricted-guest mode if a real-mode CS selector has low bits non-zero, e.g., `0xf000` vs `0x0003`), swapping `gs_base_kernel`/`gs_base_user` in the returned `vcpu_guest_context` for dom0. That has no security impact (dom0-only read; HVM migration uses `hvm_save_cpu_ctxt`, not `getvcpucontext`).
  - State of other vCPUs: only `v` is read, after `vcpu_pause(v)` synchronizes `v`'s execution state (including FPU/XSAVE, segment registers, and VMCS/VMCB) to memory.
- **Leads produced**: None.

### k. XSM checks (stub domain / driver domain privilege boundaries)
- **Checked**:
  - `xen/common/domctl.c:550`: `xsm_domctl(XSM_PRIV, d, op)` executes before `case XEN_DOMCTL_getvcpucontext` at line 788.
  - `xen/include/xsm/dummy.h:151-175`: `XEN_DOMCTL_getvcpucontext` falls into `default: return xsm_default_action(XSM_PRIV, current->domain, d);`, which strictly requires `is_control_domain(current->domain)` (`dummy.h:97-100`). Neither `XSM_DM_PRIV` (stub domain) nor a driver domain (`sys-net`/`sys-usb`) can pass this check.
  - No other entry point reaches `arch_get_info_guest()`.
- **Leads produced**: None.

### l. Chunk's own XSA history (`xsa-history.tsv`)
- **Checked**:
  - `xsa-history.tsv` lists 12 XSAs for `xen/arch/x86/domctl.c`: `XSA-7`, `XSA-46`, `XSA-72`, `XSA-74`, `XSA-77`, `XSA-97`, `XSA-125`, `XSA-127`, `XSA-132`, `XSA-273`, `XSA-491`, `XSA-492`, plus non-XSA security hardening commit `3b2eeb7412` (`xen/domctl: Fix Xen heap leak via XEN_DOMCTL_getvcpucontext`, citing XSA-77).
  - None of the 12 XSAs were in `arch_get_info_guest()` itself (they affected `arch_do_domctl` / `common/domctl.c`: non-canonical callbacks, IRQ handling, `gethvmcontext` info leak, `getmemlist`, ext context pausing, log-dirty preemption, `domain_pause` self-deadlock, stack leaks in domctl/sysctl, `MSR_FLUSH_CMD`, `ioport_mapping` locking, and `domctl_lock` bypasses).
  - Checked the relevant XSA classes against `arch_get_info_guest()` and its `XEN_DOMCTL_getvcpucontext` caller:
    - **XSA-72 / XSA-132 / `3b2eeb7412` (uninitialised heap/stack leak to caller):** fixed by `xzalloc()` in `xen/common/domctl.c:808`; `arch_get_info_guest()` writes no uninitialised stack data and `gdt_frames[14..15]` are explicitly zeroed at lines 1595-1596.
    - **XSA-77 (disaggregation / XSM enforcement on domctls):** `XEN_DOMCTL_getvcpucontext` remains strictly `XSM_PRIV` (dom0-only).
    - **XSA-127 (self-pause deadlock):** caller checks `v == current` at `xen/common/domctl.c:796` before `vcpu_pause(v)`.
    - **XSA-491 / XSA-492 (locking without `domctl_lock` for DM-reachable domctls):** `XEN_DOMCTL_getvcpucontext` is not DM-reachable and still executes under `domctl_lock` + `vcpu_pause(v)`.
- **Leads produced**: None.
