# Findings — Chunk X44-0019

Chunk: `X44-0019` (`r44`, class `G`, `xen/common/kernel.c:1-769` and `xen/common/multicall.c:1-135`, 19 functions).

Note on threat-model impact: All four leads below are concrete, code-proven defects in `do_multicall` (`xen/common/multicall.c:36-125`). None of them corrupts Xen memory, leaks Xen or another domain's memory, escalates privileges, or crashes/hangs the host; each produces wrong return/continuation behavior confined to the calling guest itself.

## LEAD X44-0019-01 | xen/common/multicall.c:94 | do_multicall omits hypercall_cancel_continuation() when __copy_field_to_guest() fails after sub-call preemption

### Path from attacker to the line
- HVM / PVH 64-bit: `vmx_vmexit_handler` (`xen/arch/x86/hvm/vmx/vmx.c:4613`) or `svm_vmexit_handler` (`xen/arch/x86/hvm/svm/svm.c:2919`) -> `hvm_hypercall` (`xen/arch/x86/hvm/hypercall.c:163`) -> `call_handlers_hvm64(__HYPERVISOR_multicall)` -> `do_multicall` (`xen/common/multicall.c:36`) -> `arch_do_multicall_call` (`xen/common/multicall.c:67`) -> `hvm_do_multicall_call` (`xen/arch/x86/hvm/hypercall.c:206`) -> preempted sub-call calls `hypercall_create_continuation` (`xen/arch/x86/hypercall.c:37`) -> returns to `xen/common/multicall.c:94`.
- HVM / PVH 32-bit compat: `hvm_hypercall` (`xen/arch/x86/hvm/hypercall.c:175`) -> `call_handlers_hvm32(__HYPERVISOR_multicall)` -> `compat_multicall` (`xen/common/compat/multicall.c:45`, including `xen/common/multicall.c:36-125`) -> `xen/common/multicall.c:94`.
- PV64 stub domain: `_pv_hypercall` (`xen/arch/x86/pv/hypercall.c:47`) -> `call_handlers_pv64(__HYPERVISOR_multicall)` -> `do_multicall` (`xen/common/multicall.c:36`) -> `pv_do_multicall_call` (`xen/arch/x86/pv/hypercall.c:110`) -> preempted sub-call calls `hypercall_create_continuation` (`xen/arch/x86/hypercall.c:37`) -> returns to `xen/common/multicall.c:94`.

### What the attacker controls and what goes wrong
The guest controls `call_list` (which may point to a readable, write-protected/read-only guest page, because `guest_handle_okay` at `:51` only validates address bounds on PV64 and returns true unconditionally on HVM/PVH) and the sub-call inside `call_list[0]` (any preemptible hypercall such as `EVTCHNOP_reset`, `XENMEM_populate_physmap`, `XENMEM_decrease_reservation`, `GNTTABOP_copy`, or `VCPUOP_initialise`).

Quoted code (`xen/common/multicall.c:88-118`):
```c
        if ( unlikely(disp == mc_exit) )
        {
            if ( __copy_field_to_guest(call_list, &mcs->call, result) )
                /* nothing, best effort only */;
            rc = mcs->call.result;
        }
        else if ( unlikely(__copy_field_to_guest(call_list, &mcs->call,
                                                 result)) )
            rc = -EFAULT;
        else if ( curr->hcall_preempted )
        {
            /* Translate sub-call continuation to guest layout */
            xlat_multicall_entry(mcs);

            /* Copy the sub-call continuation. */
            if ( likely(!__copy_to_guest(call_list, &mcs->call, 1)) )
                goto preempted;
            else
                hypercall_cancel_continuation(curr);
            rc = -EFAULT;
        }
        else
            guest_handle_add_offset(call_list, 1);
    }

    if ( unlikely(disp == mc_preempt) && i < nr_calls )
        goto preempted;

    perfc_add(calls_from_multicall, i);
    mcs->flags = 0;
    return rc;
```

When `__copy_from_guest(&mcs->call, call_list, 1)` (`:59`) succeeds on a read-only page and the sub-call calls `hypercall_create_continuation()`, `xen/arch/x86/hypercall.c:37` sets `curr->hcall_preempted = true` while leaving guest registers untouched (because `mcs->flags & MCSF_in_multicall` is set). On return to `do_multicall`:
- **Consequence 1 (`shown`):** `__copy_field_to_guest(call_list, &mcs->call, result)` (`:94-95`) fails on the read-only page, taking `:96` (`rc = -EFAULT;`) and bypassing `:97-108` (`else if ( curr->hcall_preempted )`). Unlike `:106` (which calls `hypercall_cancel_continuation(curr)` when `__copy_to_guest` fails), `:94-96` never calls `hypercall_cancel_continuation(curr)`. `do_multicall` exits the loop, clears `mcs->flags = 0`, and returns `-EFAULT` while `curr->hcall_preempted` remains `true`.
- **Consequence 2 (`shown`):** The outer dispatcher writes `-EFAULT` into `regs->rax` (or `regs->eax` in 32-bit compat) while seeing `curr->hcall_preempted == true`:
  - In `hvm_hypercall` (`xen/arch/x86/hvm/hypercall.c:166,179,195`), it skips `clobber_regs` and returns `HVM_HCALL_preempted`, so `vmx_vmexit_handler` (`vmx.c:4613`) / `svm_vmexit_handler` (`svm.c:2919`) does not advance guest RIP past `vmcall`/`vmmcall`.
  - In `_pv_hypercall` (`xen/arch/x86/pv/hypercall.c:49,84-85`), it skips `clobber_regs` and executes `regs->rip -= 2`, rewinding RIP onto `syscall`/`int $0x82`.
  - On resumption, the guest re-executes the hypercall instruction with `rax = -EFAULT` (not `__HYPERVISOR_multicall`), which dispatches to `default: ret = -ENOSYS`, so the guest observes `-ENOSYS` instead of `-EFAULT`.
- **Consequence 3 (`shown`):** No Xen memory corruption, infoleak, cross-domain access, or host crash occurs; `curr->hcall_preempted` is reset to `false` on the next hypercall entry (`hvm/hypercall.c:156`, `pv/hypercall.c:28`).

### Preconditions under Qubes defaults
- Any unprivileged HVM qube, PVH qube, driver domain (`sys-net`, `sys-usb`), or PV64 stub domain.
- No optional Xen feature, no XSM policy change (`CONFIG_XSM=n`), and no multi-vCPU race required (a single read-only guest page holding `call_list` suffices).
- No unresolved unknowns on reachability; only impact severity is bounded to guest-self wrong return/RIP behavior.

### Decisive observation for a lab test
Place a single-entry `multicall_entry_t` invoking a preemptible sub-call (such as a large `XENMEM_populate_physmap` or `EVTCHNOP_reset`) on a read-only guest page and issue `HYPERVISOR_multicall(call_list, 1)`. When the sub-call triggers preemption, observe that Xen returns `-ENOSYS` (after a second hypercall entry with `rax = -14`) rather than completing once with `-EFAULT` (`-14`), whereas without preemption the identical read-only call returns `-EFAULT`.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47a2`, 4.23-unstable): `xen/common/multicall.c` is byte-identical to `r44`; bug is still present. `git blame -L 88,125` and `git show b26c93fb1b` ("xen/multicall: Use the common hcall_preempted boolean", 2017-02-14) show this regression was introduced when `_MCSF_call_preempted` (previously cleared automatically by `mcs->flags = 0`) was replaced with `current->hcall_preempted`: `b26c93fb1b` added `hypercall_cancel_continuation()` only to the `__copy_to_guest` error branch (`:106`) and missed the `__copy_field_to_guest` error branch (`:94-96`).
- `xsa-history.tsv`: `xen/common/multicall.c` lists only `XSA-213` (`22c096c99d8c`), which is unrelated to missing `hypercall_cancel_continuation()`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing finding, advisory, or lane note reports this bug (`EXP-U56-N04` is `:124` `"hi"` truncation; `EXP-U26` and `ENTRY-XEN-20261217` marked `multicall.c` clean).

### Comparison with r43
`r43` (`xen/common/multicall.c:88-118`) has the exact same code and the exact same bug.

### Variants
- `xenidx.py similar r44:xen/common/multicall.c:do_multicall`: checked `hvm_do_multicall_call`, `pv_do_multicall_call`, `arch_do_multicall_call`, `xlat_multicall_entry`, `hypercall_xlat_continuation`, `hypercall_create_continuation`, `_pv_hypercall`, `hvm_hypercall`, `viridian_hypercall`, `continue_hypercall_on_cpu`. None of these leave `curr->hcall_preempted` set on an error return.
- `xenidx.py query --tree r44 "copy to guest fails after hypercall preemption without calling hypercall_cancel_continuation"` and grep of all `hypercall_cancel_continuation` / `hcall_preempted` sites in `r44`:
  - `xen/arch/x86/x86_64/compat/mm.c:88-93` (`compat_arch_memory_op`, `XENMEM_{set,get}_pod_target`): properly calls `hypercall_cancel_continuation(current)` when `__copy_to_guest` fails after `rc == __HYPERVISOR_memory_op`.
  - `xen/common/compat/memory.c:525-532, 586-592, 682-691` (`compat_memory_op`): explicitly handles copy-out failure after preemption (crashes domain on `XENMEM_exchange` and `XENMEM_acquire_resource`, or restarts on `XENMEM_{increase_reservation,populate_physmap}` with comment).
  - No other caller in `r44` copies to guest after a preempted sub-call without handling `hcall_preempted`.

### Optional features / Qubes defaults
- `HYPERVISOR_multicall`: always enabled on x86 PV64, HVM, and PVH domains (`xen/include/hypercall-defs.c:245`); cannot be disabled by config and requires no optional Qubes feature.

### Ratings
- `defect: high` — Clear regression introduced by `b26c93fb1b`; `:106` explicitly calls `hypercall_cancel_continuation(curr)` on copy-out failure, while `:94-96` omits it on the preceding copy-out failure, returning `-EFAULT` with `curr->hcall_preempted == true`.
- `trigger under Qubes defaults: high` — Any unprivileged HVM, PVH, or PV64 stub domain can trigger it deterministically with a read-only `call_list` page and any preemptible sub-call (non-security impact: wrong return code `-ENOSYS` and extra hypercall instruction re-execution for the caller only).

---

## LEAD X44-0019-02 | xen/common/multicall.c:124 | do_multicall truncates 64-bit unsigned long nr_calls - i to 32-bit unsigned int via "hi" continuation format

### Path from attacker to the line
- HVM / PVH 64-bit: `vmx_vmexit_handler` (`xen/arch/x86/hvm/vmx/vmx.c:4613`) or `svm_vmexit_handler` (`xen/arch/x86/hvm/svm/svm.c:2919`) -> `hvm_hypercall` (`xen/arch/x86/hvm/hypercall.c:163`) -> `call_handlers_hvm64(__HYPERVISOR_multicall)` -> `do_multicall` (`xen/common/multicall.c:36`) -> `preempted:` (`xen/common/multicall.c:120-124`) -> `hypercall_create_continuation` (`xen/arch/x86/hypercall.c:26`).
- PV64 stub domain: `_pv_hypercall` (`xen/arch/x86/pv/hypercall.c:47`) -> `call_handlers_pv64(__HYPERVISOR_multicall)` -> `do_multicall` (`xen/common/multicall.c:36`) -> `preempted:` (`xen/common/multicall.c:120-124`).

### What the attacker controls and what goes wrong
A 64-bit guest controls `unsigned long nr_calls` (`%rsi`), which can exceed `UINT_MAX`: on HVM/PVH `guest_handle_okay` (`:51`) is unconditionally true (`paging_mode_external(current->domain)`), and on PV64 `array_access_ok` allows `nr_calls < (~0UL / 64)` (`0x03ffffffffffffff`).

Quoted code (`xen/common/multicall.c:36-41, 120-125`):
```c
ret_t do_multicall(
    XEN_GUEST_HANDLE_PARAM(multicall_entry_t) call_list, unsigned long nr_calls)
{
    struct vcpu *curr = current;
    struct mc_state *mcs = &curr->mc_state;
    unsigned long    i;
...
 preempted:
    perfc_add(calls_from_multicall, i);
    mcs->flags = 0;
    return hypercall_create_continuation(
        __HYPERVISOR_multicall, "hi", call_list, nr_calls-i);
}
```
And `xen/arch/x86/hypercall.c:13-24`:
```c
#define NEXT_ARG(fmt, args)                                                 \
({                                                                          \
    unsigned long __arg;                                                    \
    switch ( *(fmt)++ )                                                     \
    {                                                                       \
    case 'i': __arg = (unsigned long)va_arg(args, unsigned int);  break;    \
    case 'l': __arg = (unsigned long)va_arg(args, unsigned long); break;    \
    case 'h': __arg = (unsigned long)va_arg(args, void *);        break;    \
    default:  goto bad_fmt;                                                 \
    }                                                                       \
    __arg;                                                                  \
})
```

- **Consequence 1 (`shown`):** `nr_calls - i` has type `unsigned long` (64-bit), but the format string `"hi"` instructs `NEXT_ARG` to extract an `unsigned int` (32-bit), truncating bits 32..63 of `nr_calls - i` when saving `regs->rsi` (and violating C variadic argument type matching).
- **Consequence 2 (`shown`):** If a 64-bit guest passes `nr_calls >= (1UL << 32)` and is preempted (either at `:56` for `i >= 1` or via a preempted sub-call at `:104`), the remaining count in `regs->rsi` is reduced modulo `2^32`. In particular, if `nr_calls == (1UL << 32)` and sub-call 0 preempts (`i == 0`), `regs->rsi` becomes `0`, so the resumed `do_multicall` executes zero entries and returns `0` without finishing sub-call 0 or the remaining entries.
- **Consequence 3 (`shown`):** Impact is restricted to the calling guest's own `> 2^32` multicall batch; no Xen corruption, infoleak, or host hang occurs.

### Preconditions under Qubes defaults
- Any 64-bit HVM, PVH, or PV64 stub domain passing `nr_calls > UINT_MAX` (e.g. `1UL << 32`).
- Note: 32-bit `compat_multicall` (`hvm32`) receives a 32-bit `ecx`, so `nr_calls <= UINT_MAX` there.
- No optional Xen feature or XSM privilege required.

### Decisive observation for a lab test
From a 64-bit HVM/PVH or PV64 guest, call `HYPERVISOR_multicall(call_list, (1UL << 32))` where entry 0 is a preemptible sub-call (or pass `(1UL << 32) + 2` with entry 0 preempted or preemption triggered at `i = 1`). Observe that upon preemption, guest `%rsi` holds `0` (or `1`) instead of `(1UL << 32)` (or `(1UL << 32) + 1`), causing the multicall to terminate early with return value `0` instead of completing or reaching an unmapped-page `-EFAULT`.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47a2`, 4.23-unstable): still present; introduced by `commit d2bbb0d4554` ("xen/multicall: Change nr_calls to uniformly be unsigned long", 2024-06-21), which widened `nr_calls` and `i` from `uint32_t` to `unsigned long` without updating `"hi"` at `:124` to `"hl"`.
- `xsa-history.tsv`: no XSA for this issue.
- Tracker grep (`/srv/qubes-lab/tracker`): **duplicate of `EXP-U56-N04`** (`/srv/qubes-lab/tracker/work/EXP-U56-ver/SUMMARY.md:17` and `/srv/qubes-lab/tracker/work/FINDINGS-EXP-U56/SUMMARY.md:39`, confirmed non-security `bug:low`, kept in tracker only).

### Comparison with r43
**Not present in `r43`.** `r43` (`xen/common/multicall.c:37,41`) predates commit `d2bbb0d4554` and declares `uint32_t nr_calls` and `uint32_t i`, which match `"hi"`.

### Variants
- `xenidx.py similar r44:xen/common/multicall.c:do_multicall` and `xenidx.py query --tree r44 "hypercall_create_continuation format string i truncating unsigned long argument"`, plus a full grep of every `hypercall_create_continuation(` call in `r44/xen/{common,arch/x86,drivers}/`:
  - `xen/common/memory.c:774,1533,1628,1723,1764`, `xen/common/mem_access.c:74,85`, `xen/arch/x86/mm.c:4951`, `xen/arch/x86/hvm/hvm.c:5184`, `xen/common/kexec.c:1227`: all correctly use `"lh"` for `unsigned long`.
  - `xen/arch/x86/mm.c:4577,4597`: correctly use `"lll"` / `"llli"` for `unsigned long` / `uint64_t`.
  - `xen/common/compat/memory.c:713,735`, `xen/common/grant_table.c:3876`, `xen/common/compat/grant_table.c:343`, `xen/common/dm.c:44`, `xen/common/event_channel.c:1477`, `xen/drivers/char/console.c:765`: all pass `unsigned int` / `int` arguments matching `'i'`.
  - `xen/common/multicall.c:124` is the only mismatched `'i'` vs `unsigned long` site in `r44`.

### Optional features / Qubes defaults
- `HYPERVISOR_multicall` on 64-bit guests (HVM, PVH, PV64): always enabled under Qubes defaults (`xen/include/hypercall-defs.c:245`); requires no optional feature.

### Ratings
- `defect: high` — Unambiguous type/format mismatch (`unsigned long` passed to `'i'` / `va_arg(..., unsigned int)`) left behind by commit `d2bbb0d4554`.
- `trigger under Qubes defaults: high` — Any 64-bit HVM, PVH, or PV64 guest can pass `nr_calls >= (1UL << 32)` and hit preemption (non-security, already recorded in tracker as `EXP-U56-N04`, affects only the caller's own `> 2^32` batch).

---

## LEAD X44-0019-03 | xen/common/multicall.c:42 | do_multicall declares rc as 32-bit int, truncating 64-bit mcs->call.result on mc_exit (HYPERVISOR_iret)

### Path from attacker to the line
- PV64 stub domain (or dom0): `_pv_hypercall` (`xen/arch/x86/pv/hypercall.c:47`) -> `call_handlers_pv64(__HYPERVISOR_multicall)` -> `do_multicall` (`xen/common/multicall.c:36`) -> `arch_do_multicall_call` (`xen/common/multicall.c:67`) -> `pv_do_multicall_call` (`xen/arch/x86/pv/hypercall.c:110-115`) -> `do_iret` (`xen/arch/x86/pv/iret.c:52-102`) returns `long` (`iret_saved.rax`) into `mcs->call.result` (`uint64_t`) -> `pv_do_multicall_call` returns `mc_exit` -> `do_multicall` (`xen/common/multicall.c:88-93, 118`).

### What the attacker controls and what goes wrong
A PV64 guest controls the 64-bit `iret_context.rax` value placed on its stack for `__HYPERVISOR_iret` invoked inside a multicall entry.

Quoted code (`xen/common/multicall.c:19, 36-43, 88-93, 116-118`):
```c
typedef long ret_t;
...
ret_t do_multicall(
    XEN_GUEST_HANDLE_PARAM(multicall_entry_t) call_list, unsigned long nr_calls)
{
    struct vcpu *curr = current;
    struct mc_state *mcs = &curr->mc_state;
    unsigned long    i;
    int              rc = 0;
    enum mc_disposition disp = mc_continue;
...
        if ( unlikely(disp == mc_exit) )
        {
            if ( __copy_field_to_guest(call_list, &mcs->call, result) )
                /* nothing, best effort only */;
            rc = mcs->call.result;
        }
...
    perfc_add(calls_from_multicall, i);
    mcs->flags = 0;
    return rc;
```

- **Consequence 1 (`shown`):** `do_iret()` (`xen/arch/x86/pv/iret.c:102`) returns the full 64-bit `iret_saved.rax` (`long`), which `call_handlers_pv64` stores into 64-bit `mcs->call.result`. At `:92`, `rc = mcs->call.result;` narrows that 64-bit value into 32-bit signed `int rc` (`:42`), and `:118` (`return rc;`) widens it back to `ret_t` (`long`) with sign extension from bit 31. Any `iret_saved.rax` outside `[INT32_MIN, INT32_MAX]` has its upper 32 bits corrupted in `regs->rax` upon return to the PV64 guest.
- **Consequence 2 (`shown`):** Affects only the calling PV64 domain's own `%rax` register; no Xen memory corruption, infoleak, or cross-domain impact occurs.

### Preconditions under Qubes defaults
- Requires a PV64 domain (in Qubes defaults: PV64 Linux stub domains for HVM qubes, or dom0; HVM/PVH domains do not expose `__HYPERVISOR_iret` and `hvm_do_multicall_call` never returns `mc_exit`).
- `CONFIG_PV=y` in `r44/xen/.config` (enabled by default in Qubes).

### Decisive observation for a lab test
In a PV64 guest (such as a PV64 stub domain), issue `HYPERVISOR_multicall` containing a `__HYPERVISOR_iret` entry with an `iret_context` whose saved `rax` has non-zero upper 32 bits (for example `0x1122334455667788` or `0x0000000180000000`). Observe that execution resumes at `iret_saved.rip` with `%rax` truncated and sign-extended to 32 bits (`0x0000000055667788` or `0xffffffff80000000`) instead of the saved 64-bit value, whereas a direct `HYPERVISOR_iret` preserves all 64 bits of `%rax`.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47a2`, 4.23-unstable): still present; introduced by `commit 22c096c99d8` (XSA-213, 2017-05-02), which added `rc = mcs->call.result;` for `disp == mc_exit` while leaving `int rc = 0;` (from `3d4e3e903e3`, 2011) instead of `ret_t rc = 0;`.
- `xsa-history.tsv`: `XSA-213` (`22c096c99d8c`) is the commit that introduced this truncation.
- Tracker grep (`/srv/qubes-lab/tracker`): briefly noted as an out-of-chunk parenthetical in `/srv/qubes-lab/tracker/work/XF44-0012/CHECKLIST.md:71`; no dedicated finding or issue exists.

### Comparison with r43
`r43` (`xen/common/multicall.c:42, 92, 118`) has the exact same code and the exact same bug.

### Variants
- `xenidx.py similar r44:xen/common/multicall.c:do_multicall` and `xenidx.py query --tree r44 "store 64-bit long hypercall return value in 32-bit int variable truncating upper bits"`:
  - `xen/arch/x86/pv/hypercall.c:_pv_hypercall` (`:47`): writes `call_handlers_pv64` result directly into 64-bit `regs->rax` — clean.
  - `xen/arch/x86/hypercall.c:arch_hypercall_tasklet_result` (`:108-113`): takes `long res` and writes `regs->rax = res` — clean.
  - `xen/common/compat/multicall.c` (`compat_multicall`): `typedef int ret_t;` and 32-bit `compat_iret` returns `int` (and `CONFIG_PV32=n`) — unaffected.

### Optional features / Qubes defaults
- PV64 domains: Qubes OS defaults run HVM device-model stub domains as PV64 (`xen/.config` has `CONFIG_PV=y`, `CONFIG_PV32=n`; Qubes `libvirt`/stubdom config launches Linux stubdoms in PV mode).

### Ratings
- `defect: medium` — Directly contradicts XSA-213's commit message ("properly handle the return value in the HYPERVISOR_iret case (which should be the guest specified value)"), though `HYPERVISOR_iret` inside a multicall is uncommon in practice.
- `trigger under Qubes defaults: high` — Any PV64 stub domain can issue `HYPERVISOR_multicall` with `__HYPERVISOR_iret` under Qubes defaults (non-security impact: corrupts only the caller's own restored `%rax`).

---

## LEAD X44-0019-04 | xen/common/multicall.c:113 | do_multicall jumps to preempted on disp == mc_preempt without checking !rc, discarding -EFAULT and misaligning call_list

### Path from attacker to the line
- HVM / PVH: `hvm_hypercall` (`xen/arch/x86/hvm/hypercall.c:163,175`) -> `do_multicall` / `compat_multicall` (`xen/common/multicall.c:36`) -> `hvm_do_multicall_call` (`xen/arch/x86/hvm/hypercall.c:217`: returns `!hvm_get_cpl(curr) ? mc_continue : mc_preempt`) -> `xen/common/multicall.c:94-114`.
- PV64: `_pv_hypercall` (`xen/arch/x86/pv/hypercall.c:47`) -> `do_multicall` (`xen/common/multicall.c:36`) -> `pv_do_multicall_call` (`xen/arch/x86/pv/hypercall.c:116-117`: returns `guest_kernel_mode(curr, guest_cpu_user_regs()) ? mc_continue : mc_preempt`) -> `xen/common/multicall.c:94-114`.

### What the attacker controls and what goes wrong
Quoted code (`xen/common/multicall.c:54, 94-115, 120-125`):
```c
    for ( i = 0; !rc && disp == mc_continue && i < nr_calls; i++ )
    {
        ...
        else if ( unlikely(__copy_field_to_guest(call_list, &mcs->call,
                                                 result)) )
            rc = -EFAULT;
        else if ( curr->hcall_preempted )
        {
            /* Translate sub-call continuation to guest layout */
            xlat_multicall_entry(mcs);

            /* Copy the sub-call continuation. */
            if ( likely(!__copy_to_guest(call_list, &mcs->call, 1)) )
                goto preempted;
            else
                hypercall_cancel_continuation(curr);
            rc = -EFAULT;
        }
        else
            guest_handle_add_offset(call_list, 1);
    }

    if ( unlikely(disp == mc_preempt) && i < nr_calls )
        goto preempted;
```

If a sub-call causes `arch_do_multicall_call(mcs)` to return `disp == mc_preempt` AND writing back to `call_list` fails at `:94` (`__copy_field_to_guest`) or `:103` (`__copy_to_guest`), with at least one more entry remaining (`i + 1 < nr_calls`):
- **Consequence 1 (`shown`):** `:96` or `:107` sets `rc = -EFAULT` and skips `:110` (`guest_handle_add_offset(call_list, 1)`), so `call_list` still points to the entry that just executed. The `for` loop then executes `i++` and terminates because `!rc` and `disp == mc_continue` are both false.
- **Consequence 2 (`shown`):** `:113` checks `if ( unlikely(disp == mc_preempt) && i < nr_calls )` without checking `!rc`. Since `i < nr_calls`, execution jumps to `preempted:` (`:120-124`), discarding `-EFAULT` (and undoing `:106`'s `hypercall_cancel_continuation(curr)` if entered from `:107`) and creating a continuation with the un-advanced `call_list` and decremented `nr_calls - i`, which causes the already-executed entry to be re-run (if the guest later returns to kernel mode/CPL 0) while silently dropping the last entry of the multicall array.
- **Consequence 3 (`shown`):** No Xen memory corruption, infoleak, cross-domain impact, or host crash occurs.

### Preconditions under Qubes defaults
- Reaching `disp == mc_preempt` from an untrusted guest under Qubes defaults is tightly constrained:
  - In PV64 (`pv_do_multicall_call`, `xen/arch/x86/pv/hypercall.c:114-117`), `guest_kernel_mode(curr, regs)` tests `TF_kernel_mode`, which is cleared on `current` only by `toggle_guest_mode` inside `do_iret` (`xen/arch/x86/pv/iret.c:75`), and `op == __HYPERVISOR_iret` returns `mc_exit`, not `mc_preempt`.
  - In HVM/PVH (`hvm_do_multicall_call`, `xen/arch/x86/hvm/hypercall.c:217`), `hvm_hypercall` (`:126`) already requires `!hvm_get_cpl(curr)` for 64/32/16-bit modes; only `X86_MODE_REAL` (`:132-133`) skips the CPL check in `hvm_hypercall`. On VMX CPUs without `unrestricted_guest`, Xen emulates real mode via VM86 where `vmx_get_cpl()` reads `GUEST_SS_AR_BYTES` DPL = 3, causing `hvm_do_multicall_call` to return `mc_preempt` in real mode. Modern Intel CPUs used with Qubes OS 4.3/4.4 support VMX `unrestricted_guest` (where real mode has CPL = 0), and AMD SVM has native real mode with CPL = 0; whether an HVM guest can reach `hvm_get_cpl(curr) != 0` inside `hvm_do_multicall_call` on unrestricted-guest/SVM hardware was not established (no sub-call changes `current`'s CPL directly).

### Decisive observation for a lab test
On an HVM host where `hvm_do_multicall_call` returns `mc_preempt` (for example VMX with `unrestricted_guest` disabled and an HVM guest issuing `HYPERVISOR_multicall(call_list, 2)` in real mode with `call_list` in read-only memory or unmapped on write), observe that Xen returns a continuation (`regs->eax = __HYPERVISOR_multicall`, `regs->ebx = call_list`, `regs->ecx = 1`) instead of `-EFAULT`.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47a2`, 4.23-unstable): still present; introduced by `commit 22c096c99d8` (XSA-213, 2017-05-02).
- `xsa-history.tsv`: `XSA-213` (`22c096c99d8c`) introduced `:113-114`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing finding or lane note reports missing `!rc` at `xen/common/multicall.c:113`.

### Comparison with r43
`r43` (`xen/common/multicall.c:113-114`) has the exact same code and the exact same defect.

### Variants
- `xenidx.py similar r44:xen/common/multicall.c:do_multicall` and `xenidx.py query --tree r44 "goto preempted after error sets rc to -EFAULT ignoring error code"`: `do_multicall` is the only loop using `enum mc_disposition` and post-loop `goto preempted`; no other variant exists in `r44`.

### Optional features / Qubes defaults
- VMX `unrestricted_guest`: enabled by default by Xen whenever hardware supports it (Intel Westmere+ / all Qubes-supported Intel CPUs; Xen cmdline default `ept=...`, `opt_unrestricted_guest = true` in `xen/arch/x86/hvm/vmx/vmcs.c`), and guests cannot disable it. On such hardware, `X86_MODE_REAL` runs with CPL 0, so reaching `disp == mc_preempt` under Qubes defaults is `low`.

### Ratings
- `defect: medium` — Missing `!rc` guard on `:113` clearly contradicts the error handling at `:96` and `:106-107`, misaligning `call_list` vs `nr_calls - i` if `mc_preempt` coincides with `-EFAULT`.
- `trigger under Qubes defaults: low` — No PV64 sub-call other than `iret` (`mc_exit`) drops `guest_kernel_mode`, and modern Intel/AMD HVM CPUs with `unrestricted_guest`/SVM run real mode at CPL 0, so `disp == mc_preempt` is not normally reachable under Qubes defaults.
