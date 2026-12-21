# Findings: X44-0089

## LEAD X44-0089-01 | xen/arch/x86/pv/traps.c:163 | set_guest_nmi_trapbounce leaves stale TBF_INTERRUPT in trap_bounce.flags

### Summary of consequences
- Stale `TBF_INTERRUPT` bit remains in `curr->arch.pv.trap_bounce.flags` after returning to a PV64 guest (`shown`).
- Triggers `ASSERT(!curr->arch.pv.trap_bounce.flags)` at `xen/arch/x86/pv/emul-priv-op.c:1411` on any subsequent emulated privileged instruction returning `X86EMUL_OKAY`, crashing a debug (`CONFIG_DEBUG=y`) Xen host (`shown`).
- Identical code in `set_guest_machinecheck_trapbounce()` (`xen/arch/x86/pv/traps.c:148`) produces the same stale flag on an injected MCE (`shown`).
- No host crash or memory corruption occurs in release builds (`# CONFIG_DEBUG is not set`), because `ASSERT` compiles out and every other `trap_bounce.flags` consumer either tests only `TBF_EXCEPTION` (`entry.S:78`) or overwrites `tb->flags` unconditionally before `create_bounce_frame()` (`inferred`, confirmed across all `trap_bounce` references in `r44`).

### Attacker path and call chain
1. PV64 guest invokes `HYPERVISOR_callback_op` (`CALLBACKOP_register`, `CALLBACKTYPE_nmi`, `address = 0`) or `HYPERVISOR_nmi_op` (`XENNMI_register_callback`, `handler_address = 0`):
   - `xen/include/hypercall-defs.c:266,268` -> `xen/arch/x86/pv/callback.c:93,440` -> `register_guest_nmi_callback(0)` (`xen/arch/x86/pv/callback.c:17-31`).
   - `is_canonical_address(0)` (`asm/x86_64/page.h:10`) passes; `trap_ctxt[X86_EXC_NMI]` receives `address = 0` and `TI_SET_IF(t, 1)` (`flags = 4`).
2. PV64 guest invokes `HYPERVISOR_vcpu_op(VCPUOP_send_nmi, vcpuid, NULL)` targeting itself:
   - `xen/include/hypercall-defs.c:260` -> `do_vcpu_op()` (`xen/arch/x86/domain.c:1683-1689`) sets `v->arch.nmi_pending = true`.
3. On hypercall return:
   - `test_all_events` (`xen/arch/x86/x86_64/entry.S:84-85`) -> `process_nmi` (`entry.S:130-137`) clears `nmi_pending` and calls `set_guest_nmi_trapbounce()` (`xen/arch/x86/pv/traps.c:157-166`).
   - `pv_inject_hw_exception(X86_EXC_NMI, X86_EVENT_NO_EC)` (`traps.c:162`) -> `pv_inject_event()` (`traps.c:54-56,87-88`) sets `tb->eip = 0` and `tb->flags = TBF_EXCEPTION | TBF_INTERRUPT`.
   - `traps.c:163` executes `tb->flags &= ~TBF_EXCEPTION;`, leaving `tb->flags == TBF_INTERRUPT` (`8`).
   - `traps.c:165` returns `false` (`null_trap_bounce(curr, tb)` is true because `tb->eip == 0`).
   - `entry.S:136-137` branches back to `test_all_events`, bypassing `create_bounce_frame()` (which zeroes `tb->flags` at `entry.S:637`) and returning to the guest with `tb->flags == TBF_INTERRUPT`.
4. PV64 guest executes an emulated privileged instruction (taking `#GP` in guest kernel mode):
   - `xen/arch/x86/traps.c:1461` -> `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1360,1410-1411`) hits `ASSERT(!curr->arch.pv.trap_bounce.flags)`.

### Guest-controlled inputs and defect
Guest controls the NMI callback `address` (`0`, accepted as canonical) and `VCPUOP_send_nmi`. When `null_trap_bounce(curr, tb)` is true, `set_guest_nmi_trapbounce()` (and `set_guest_machinecheck_trapbounce()`) fails to clear `tb->flags` completely:

```c
/* xen/arch/x86/pv/traps.c:157-166 */
bool asmlinkage set_guest_nmi_trapbounce(void)
{
    struct vcpu *curr = current;
    struct trap_bounce *tb = &curr->arch.pv.trap_bounce;

    pv_inject_hw_exception(X86_EXC_NMI, X86_EVENT_NO_EC);
    tb->flags &= ~TBF_EXCEPTION; /* not needed for NMI delivery path */

    return !null_trap_bounce(curr, tb);
}
```

```c
/* xen/arch/x86/pv/emul-priv-op.c:1410-1411 */
    case X86EMUL_OKAY:
        ASSERT(!curr->arch.pv.trap_bounce.flags);
```

Clearing `tb->flags = 0` when `null_trap_bounce(curr, tb)` is true (or rejecting `address == 0` in `register_guest_nmi_callback()`) restores the invariant.

### Preconditions under Qubes defaults
- Attacker runs kernel-mode code in a PV64 domain (in Qubes OS defaults, HVM stub domains are PV64 Linux domains).
- XSM is disabled (dummy policy allows `callback_op`, `nmi_op`, and `vcpu_op` on self).
- Reaching the host crash specifically requires a debug Xen build (`CONFIG_DEBUG=y`). Qubes OS ships a release build (`# CONFIG_DEBUG is not set` in `r44`/`r43` `xen/.config`), where `ASSERT` is compiled out.
- Could not establish any release-build reader that malfunctions on stale `TBF_INTERRUPT`; all static references in `r44/xen/` either mask `TBF_EXCEPTION` or overwrite `tb->flags`.

### Decisive observation for a lab test
On a debug-enabled Xen build (`CONFIG_DEBUG=y`), after a PV64 guest registers a zero-address NMI callback, delivers a self-NMI via `VCPUOP_send_nmi`, and executes an emulated privileged instruction, Xen logs `Unhandled: vec 2, NMI[ffff]` followed by an assertion failure panic at `xen/arch/x86/pv/emul-priv-op.c:1411` (`!curr->arch.pv.trap_bounce.flags`). On a release build (`CONFIG_DEBUG=n`), only the rate-limited `Unhandled: vec 2, NMI[ffff]` message is logged and execution continues without panic.

### Duplicate search
- Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): `git blame -L 138,167 xen/arch/x86/pv/traps.c` shows lines 148 and 163 unchanged since commit `0142064421f` (2017-06-05), and `register_guest_nmi_callback()` at `pv/callback.c:17-41` still accepts `address == 0` with `TI_SET_IF(t, 1)`.
- `xsa-history.tsv`: lists only `XSA-446` for `xen/arch/x86/pv/traps.c` (unrelated `int80`/`int82` gate fix).
- Tracker grep (`/srv/qubes-lab/tracker` on `aws`): `XF44-0014/LEDGER.tsv` reviewed `process_nmi`/`process_mce` in `entry.S` and marked them clean without noting stale `TBF_INTERRUPT`; no existing advisory, issue, or finding covers this defect.

### Comparison with r43
`r43` (`xen/arch/x86/pv/traps.c:117-126` and `102-111`) has the exact same implementation in both `set_guest_nmi_trapbounce()` and `set_guest_machinecheck_trapbounce()`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/pv/traps.c:set_guest_nmi_trapbounce -k 15`:
  - Rank 2 (`0.8343`): `xen/arch/x86/pv/traps.c:set_guest_machinecheck_trapbounce` (`142-151`) — **confirmed identical variant** (`tb->flags &= ~TBF_EXCEPTION` at line 148; reachable if a PV64 secondary vCPU initializes `trap_ctxt[X86_EXC_MC]` with `address = 0, flags = 4` via `VCPUOP_initialise` and receives an injected MCE from `vmce.c:413`).
  - Ranks 3-15 (`entry.S` handlers, `register_guest_nmi_callback`, `unregister_guest_nmi_callback`, `pv_raise_nmi`): checked; `entry.S` paths either assign `TRAPBOUNCE_flags` before `create_bounce_frame()` or test `TBF_EXCEPTION`, and `unregister_guest_nmi_callback()` zeroes the whole `trap_info` struct.
- `xenidx.py query --tree r44 "set up trap_bounce flags and return false when null_trap_bounce leaves stale flags" -k 15`:
  - Rank 1 (`0.7689`): `set_guest_machinecheck_trapbounce` (same variant).
  - Rank 2 (`0.7672`): `set_guest_nmi_trapbounce` (this lead).
  - Ranks 3-15 (`entry.S` labels): checked, no additional variants.

### Optional features, modes, and parameters
- `CONFIG_PV`: enabled (`CONFIG_PV=y` in `r44`/`r43` `xen/.config`); HVM stub domains run PV64 under Qubes defaults (guest cannot change).
- `CONFIG_DEBUG`: disabled (`# CONFIG_DEBUG is not set` in `r44`/`r43` `xen/.config`); guest cannot enable it. Required for the `ASSERT` crash.
- `CALLBACKTYPE_nmi` / `XENNMI_register_callback` and `VCPUOP_send_nmi`: always enabled for PV64 domains; guest invokes directly.

### Ratings
- `defect: high` — `set_guest_nmi_trapbounce()` (and `set_guest_machinecheck_trapbounce()`) breaks Xen's `trap_bounce.flags == 0` post-condition on a failed bounce, allowing any PV64 guest to trip a host `ASSERT` in `pv_emulate_privileged_op()`.
- `trigger under Qubes defaults: low` — while a PV64 stub domain can unconditionally set the stale `TBF_INTERRUPT` bit under Qubes defaults, Qubes builds Xen with `CONFIG_DEBUG` off (`NDEBUG`), so the `ASSERT` is compiled out and no release-build impact was found.
