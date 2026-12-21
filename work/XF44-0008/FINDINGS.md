# Findings: X44-0008 (`xen/arch/x86/hypercall.c:1-241`, tree `r44`)

## LEAD X44-0008-01 | xen/arch/x86/hypercall.c:41 | hypercall_create_continuation() ignores op inside multicalls, breaking domctl shadow_op continuations (dom0-only)

### Entry point and call chain
1. `pv_hypercall()` (`xen/arch/x86/pv/hypercall.c:192`) or `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:105`) dispatches `__HYPERVISOR_multicall` -> `do_multicall()` (`xen/common/multicall.c:36`) or `compat_multicall()` (`xen/common/compat/multicall.c:30,45`).
2. `do_multicall()` sets `_MCSF_in_multicall` in `mcs->flags` (`xen/common/multicall.c:45`), copies the sub-call entry into `mcs->call` (`multicall.c:59`), and calls `arch_do_multicall_call(mcs)` (`multicall.c:67` -> `xen/arch/x86/hypercall.c:219`).
3. `arch_do_multicall_call()` forwards to `pv_do_multicall_call()` (`xen/arch/x86/pv/hypercall.c:90`) or `hvm_do_multicall_call()` (`xen/arch/x86/hvm/hypercall.c:198`), which dispatches `call->op == __HYPERVISOR_domctl` -> `do_domctl()` (`xen/common/domctl.c:398`).
4. For `op->cmd == XEN_DOMCTL_shadow_op` (sub-ops `XEN_DOMCTL_SHADOW_OP_CLEAN`, `XEN_DOMCTL_SHADOW_OP_PEEK`, or `XEN_DOMCTL_SHADOW_OP_OFF`), after `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`), `do_domctl()` calls `arch_do_domctl()` (`xen/common/domctl.c:580` or `954`), which calls `paging_domctl(d, &domctl->u.shadow_op, u_domctl, 0)` (`xen/arch/x86/domctl.c:227`).
5. Inside `paging_log_dirty_op()` (`xen/arch/x86/mm/paging.c:427,521-527,532-538,556-567`) or `paging_log_dirty_disable()`, when `hypercall_preempt_check()` fires, Xen pauses target domain `d` (for `CLEAN`/`PEEK` at `paging.c:427`), sets `d->arch.paging.preempt.dom = current->domain` and `d->arch.paging.preempt.op = sc->op` (`paging.c:556-557`), and returns `-ERESTART`.
6. `arch_do_domctl()` (`xen/arch/x86/domctl.c:228-230`) calls `hypercall_create_continuation(__HYPERVISOR_paging_domctl_cont, "h", u_domctl)`, reaching `xen/arch/x86/hypercall.c:41-49`.

### What goes wrong
In `hypercall_create_continuation()`, the non-multicall branch updates `regs->rax = op` (`xen/arch/x86/hypercall.c:54`) so the restarted hypercall executes under the new hypercall number `op`. The `MCSF_in_multicall` branch updates `mcs->call.args[]` but never updates `mcs->call.op` (or `mcs->compat_call.op` when `curr->hcall_compat` is set):

```c
// xen/arch/x86/hypercall.c:41-55
    if ( mcs->flags & MCSF_in_multicall )
    {
        for ( i = 0; *p != '\0'; i++ )
        {
            if ( i >= ARRAY_SIZE(mcs->call.args) )
                goto bad_fmt;
            array_access_nospec(mcs->call.args, i) = NEXT_ARG(p, args);
        }
    }
    else
    {
        struct cpu_user_regs *regs = guest_cpu_user_regs();

        regs->rax = op;
```

Meanwhile, `arch_do_domctl()` relies on `hypercall_create_continuation()` switching the hypercall op from `__HYPERVISOR_domctl` to `__HYPERVISOR_paging_domctl_cont` (`xen/arch/x86/domctl.c:227-230`):

```c
// xen/arch/x86/domctl.c:227-230
        ret = paging_domctl(d, &domctl->u.shadow_op, u_domctl, 0);
        if ( ret == -ERESTART )
            return hypercall_create_continuation(
                       __HYPERVISOR_paging_domctl_cont, "h", u_domctl);
```

Consequences:
- **shown**: `do_multicall()` copies `mcs->call` (whose `op` is still `__HYPERVISOR_domctl`, not `__HYPERVISOR_paging_domctl_cont`) back into guest memory (`xen/common/multicall.c:103`) and creates an outer `__HYPERVISOR_multicall` continuation (`multicall.c:123`). When the multicall resumes, `arch_do_multicall_call()` re-dispatches `__HYPERVISOR_domctl` (`do_domctl` -> `paging_domctl(..., resuming = 0)`) instead of `do_paging_domctl_cont()` (`resuming = 1`).
- **shown**: On resume, `paging_domctl()` (`xen/arch/x86/mm/paging.c:678-690`) takes the `!resuming` check (`d->arch.paging.preempt.dom && sc->op != XEN_DOMCTL_SHADOW_OP_GET_ALLOCATION`), logs `"Paging op ... with unfinished prior op ..."`, and returns `-EBUSY` instead of resuming the log-dirty operation.
- **shown**: Because `paging_log_dirty_op()` called `domain_pause(d)` on the initial (`!resuming`) call (`paging.c:427`) and only calls `domain_unpause(d)` when `!rv` or on `out:` (`paging.c:578,584`), returning `-EBUSY` from `paging_domctl()` before entering `paging_log_dirty_op()` leaves the target domain `d` paused with `d->arch.paging.preempt.dom` still non-NULL (blocking subsequent paging domctls on `d` until an explicit `HYPERVISOR_paging_domctl_cont` or domain teardown).

Note: `XEN_DOMCTL_shadow_op` is the only caller among all 52 x86/common/driver `hypercall_create_continuation()` call sites that passes an `op` different from the entering hypercall number. No untrusted qube, stub domain, or driver domain can reach it because `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`) restricts `XEN_DOMCTL_shadow_op` to the control domain (dom0). It is recorded here as a clear functional bug in dom0-reachable code, not a guest-triggerable security issue.

### Preconditions under Qubes defaults
- Domain type: dom0 only (`is_control_domain(current->domain)` required by `xsm_domctl(XSM_PRIV, d, op)` with `CONFIG_XSM` unset and dummy policy in `xen/include/xsm/dummy.h:97-100`). Not reachable from HVM/PVH qubes, PV64 stub domains (`XSM_DM_PRIV`), or driver domains.
- Config: `CONFIG_PAGING=y` (default on x86 Qubes Xen), log-dirty enabled on a target domain `d` (for example during live migration/save or VGA dirty-VRAM tracking), and dom0 issuing `XEN_DOMCTL_shadow_op` inside `HYPERVISOR_multicall` such that `hypercall_preempt_check()` triggers during the log-dirty scan or teardown.
- Unknown / not established: whether any dom0 toolstack path in Qubes OS (`libxl`/`libxc`) actually batches `XEN_DOMCTL_shadow_op` inside a `HYPERVISOR_multicall`.

### Decisive observation for a lab test
Invoke a 1-entry `HYPERVISOR_multicall` from dom0 containing `__HYPERVISOR_domctl` with `XEN_DOMCTL_shadow_op` (`XEN_DOMCTL_SHADOW_OP_PEEK` or `CLEAN`) on a guest with a large enough log-dirty bitmap to trigger `hypercall_preempt_check()`. Observe the returned `multicall_entry.result`: instead of completing with `0`, it fails with `-EBUSY` (`-16`), Xen logs `Paging op ... with unfinished prior op ...` (`xen/arch/x86/mm/paging.c:684`), and the target domain remains paused with `d->arch.paging.preempt.dom` non-NULL.

### Duplicate search
- `git log -n 5 -L 26,104:xen/arch/x86/hypercall.c` in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`): latest commit touching `hypercall_create_continuation()` is `e81baffaff` (`{hyper,multi}call: further limit arguments to just 5`, May 2025). The `MCSF_in_multicall` branch in `HEAD:xen/arch/x86/hypercall.c:41-49` is byte-identical to `r44` and still does not update `mcs->call.op` or `mcs->compat_call.op`.
- `xsa-history.tsv`: lists `XSA-213`, `XSA-296`, `XSA-454` for `xen/arch/x86/hypercall.c`; none addresses `op` updates in multicall continuations.
- Tracker grep (`/srv/qubes-lab/tracker` for `hypercall_create_continuation`, `hypercall_xlat_continuation`, `arch_do_multicall_call`, `arch_hypercall_tasklet_result`): no existing advisory, issue, or lead mentions this defect (`EXP-U26/covered-clean.md:155` marked `xen/arch/x86/hypercall.c` clean).

### Comparison with `r43`
Present in `r43` as well (`trees/r43/xen/arch/x86/hypercall.c:41-45`): `r43` has the same `if ( mcs->flags & MCSF_in_multicall )` loop writing only `mcs->call.args[i]` and ignoring `op`. (The only difference between `r43` and `r44` is commit `e81baffaff` adding the `i >= ARRAY_SIZE(mcs->call.args)` check and `array_access_nospec()`.)

### Variants
- Ran `xenidx.py similar r44:xen/arch/x86/hypercall.c:hypercall_create_continuation -k 15` and `xenidx.py query --tree r44 "hypercall continuation in multicall updates arguments without updating hypercall op" -k 15`.
- Checked hits:
  - `xen/arch/arm/domain.c:356` (`hypercall_create_continuation`, NB on x86): same pattern at lines 371-381 (`if ( mcs->flags & MCSF_in_multicall )` writes `mcs->call.args[i]` and does not update `mcs->call.op`), though ARM has no `paging_domctl_cont` op switch.
  - `xen/common/multicall.c:36` (`do_multicall`) and `xen/common/compat/multicall.c:15` (`xlat_multicall_entry`): `xlat_multicall_entry()` translates only `mcs->call.args[]` -> `mcs->compat_call.args[]`, leaving `mcs->compat_call.op` untouched; if `hypercall_create_continuation()` were updated to write `op`, it would need to write `mcs->compat_call.op = op` when `curr->hcall_compat` is set and `mcs->call.op = op` otherwise so `compat_call.result` (at bytes 4..7) is not clobbered.
  - `xen/arch/x86/hypercall.c:115` (`hypercall_xlat_continuation`): checked; operates on `mcs->call.args[]`, does not alter `op` (and logs 64-bit `mcs->call.op` on `domain_crash` messages at lines 152, 167, which is cosmetic).
  - `xen/arch/x86/pv/hypercall.c:90` (`pv_do_multicall_call`) and `xen/arch/x86/hvm/hypercall.c:198` (`hvm_do_multicall_call`): checked; both dispatch using `call->op` directly, so they re-enter the old `op` when `hypercall_create_continuation()` does not update it.

### Optional features / modes / Qubes defaults
- `CONFIG_PAGING=y`: enabled by default in Qubes `xen/.config` (implicit on x86 HVM/HAP). Guest cannot change it.
- `XSM`: `# CONFIG_XSM is not set` in Qubes `xen/.config` (dummy policy in `xen/include/xsm/dummy.h`); `XEN_DOMCTL_shadow_op` requires `XSM_PRIV` (dom0 only). Guest cannot change it.
- Toolstack use of `HYPERVISOR_multicall` for `XEN_DOMCTL_shadow_op`: `unknown` (standard `libxc` issues `xc_domctl` directly via `privcmd`, not via multicall).

### Ratings
- `defect: medium` — clear code defect in `hypercall_create_continuation()` where `op` is written to `regs->rax` for direct hypercalls but dropped inside multicalls, breaking `XEN_DOMCTL_shadow_op` -> `__HYPERVISOR_paging_domctl_cont` continuations and leaving the target domain paused with stale `paging.preempt.dom`.
- `trigger under Qubes defaults: low` — not triggerable by any untrusted domain in the threat model (HVM/PVH qube, stub domain, or driver domain) because `XEN_DOMCTL_shadow_op` requires `XSM_PRIV` (dom0 only), and standard dom0 toolstack calls do not wrap `XEN_DOMCTL_shadow_op` in a multicall.
