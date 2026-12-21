# Bug-Class Checklist — Chunk X44-0019

Scope: `xen/common/kernel.c:1-769` (16 functions) and `xen/common/multicall.c:1-135` (3 functions) in tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue, release config with `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_HYPFS=y`, `CONFIG_PV32=n`, `CONFIG_XSM=n`, `CONFIG_HVM_FEP=n`, `CONFIG_TRACEBUFFER=n`, `CONFIG_DEBUG=n`).

## Scope and Reachability Check

- `scope.tsv` assigns class `G` to both `xen/common/kernel.c` and `xen/common/multicall.c`.
- In `xen/common/kernel.c`, `do_xen_version` (`:566-759`) and `xenver_varbuf_op` (`:508-564`) are directly reachable via `__HYPERVISOR_xen_version` from PV64 stub domains, HVM/PVH qubes, and 32-bit HVM compat callers; `print_tainted` (`:388-406`) is indirectly reachable on guest-triggered `__domain_crash -> show_execution_state -> show_registers -> print_xen_info` (`xen/arch/x86/traps.c:114`). The remaining 13 functions are `__init` boot-only (`parse_params`, `_cmdline_parse`, `cmdline_parse`, `parse_signed_integer`, `do_presmp_initcalls`, `do_initcalls`, `buildinfo_init`, `param_init`), boot/dom0-only via `XSM_PRIV` hypfs (`assign_integer_param`, `parse_bool`, `parse_boolean`, `cmdline_strcmp`), or gated off by `CONFIG_HVM_FEP=n` (`add_taint`).
- In `xen/common/multicall.c`, `do_multicall` (`:36-125`, also compiled as `compat_multicall` via `xen/common/compat/multicall.c:45`) and `trace_multicall_call` (`:28-34`, no-op with `CONFIG_TRACEBUFFER=n`) are directly reachable via `__HYPERVISOR_multicall` from PV64, HVM64/PVH, and HVM32 callers; `__trace_multicall_call` (`:22-25`) is dead-code eliminated (`CONFIG_TRACEBUFFER=n`).

## Class a: Sizes, counts, and indices from a guest

Checked:
- `xenver_varbuf_op` (`xen/common/kernel.c:508-564`): `sz` comes from `xen_build_id_len` (`unsigned int`, `__ro_after_init`) or `strlen()` of static/`__ro_after_init` Xen strings; capped at `sz > KB(64)` (`:547`) before returning or comparing against `user_str.len` (`uint32_t`, `:556`). `copy_to_guest_offset(arg, offsetof(struct xen_varbuf, buf), str, sz)` (`:559-560`) uses `sizeof(*str) == 1` and `offset == 4`; if `arg.p` wraps 64-bit (`0xfffffffffffffffc + 4 == 0`), `raw_copy_to_guest` still validates the resulting destination via `access_ok` (PV64) or guest linear translation (HVM/PVH).
- `do_xen_version` (`xen/common/kernel.c:566-759`): `cmd` (`int`) is switched across explicit enum constants with `default` returning `-ENOSYS` (`:758`) and converted to `uint32_t` in `xsm_xen_version` (`:568`), where negative values hit the `XSM_PRIV` default. `fi.submap_idx` (`uint32_t`) accepts only `0` (`:672-709`). All `XENFEAT_*` bit positions used in `1U << ...` (`:675-705`) are `0..20` (`xen/include/public/features.h:31-130`). `XENVER_commandline` sets `len = strlen(xen_deny()) + 1` (`9`) when `deny` is true and `ARRAY_SIZE(saved_cmdline)` (`1024`) otherwise (`:738-744`).
- `do_multicall` (`xen/common/multicall.c:36-125`):
  - `nr_calls` and loop index `i` are `unsigned long` (`:37, 41`), checked against `guest_handle_okay(call_list, nr_calls)` (`:51`). For PV64, `array_access_ok` bounds `nr_calls < ~0UL / 64`; for HVM/PVH, `paging_mode_external` makes `guest_handle_okay` always true, permitting `nr_calls > UINT_MAX`. At `:123-124`, `hypercall_create_continuation(__HYPERVISOR_multicall, "hi", call_list, nr_calls-i)` passes 64-bit `unsigned long` (`nr_calls - i`) with format `'i'`, which `NEXT_ARG` (`xen/arch/x86/hypercall.c:18`) reads as 32-bit `unsigned int`, truncating remaining counts above `UINT_MAX`.
  - At `:42`, `rc` is declared `int` (32-bit signed) while `do_multicall` returns `ret_t` (`long` on 64-bit, `:19`). On `disp == mc_exit` (`HYPERVISOR_iret` in PV64 multicall), `:92` assigns 64-bit `mcs->call.result` (`iret_saved.rax` from `do_iret`) into `int rc`, truncating to 32 bits and sign-extending on return (`:118`).
- Parameter helpers (`assign_integer_param`, `parse_params`, `parse_bool`, `parse_boolean`, `parse_signed_integer`, `cmdline_strcmp`, `xen/common/kernel.c:41-372`): unreachable from untrusted domains; `opt[MAX_PARAM_SIZE]` write in `parse_params` (`:92`) and `slen`/`nlen` checks in `parse_boolean` (`:298`) and `parse_signed_integer` (`:339`) are bounded.

Leads: `X44-0019-02`, `X44-0019-03`.

## Class b: Guest-controlled array indices without nospec

Checked:
- `xen/common/kernel.c`: no guest-controlled array indexing exists anywhere in the file. `do_xen_version` (`:568`) calls `xsm_xen_version` (`xen/include/xsm/dummy.h:752-777`), which uses `block_speculation()` on the fast-path `XENVER_version`/`platform_parameters`/`get_features` cases (`dummy.h:761`) and `is_control_domain()` -> `evaluate_nospec(d->is_privileged)` (`xen/include/xen/sched.h:1169`) on `XSM_PRIV` sub-ops (`XENVER_commandline`, `XENVER_commandline2`, `XENVER_build_id`). `fi.submap_idx` (`:672`) is matched only against constant `0`.
- `xen/common/multicall.c`: `do_multicall` advances `call_list` sequentially via `guest_handle_add_offset(call_list, 1)` (`:110`) without indexing any Xen array by a guest value; `hypercall_create_continuation` uses `array_access_nospec(mcs->call.args, i)` (`xen/arch/x86/hypercall.c:47`).

Leads: none.

## Class c: Double fetches, unchecked handles, and `__copy_*` calls

Checked:
- `xenver_varbuf_op` (`xen/common/kernel.c:553-561`): performs a single checked `copy_from_guest(&user_str, arg, 1)` into stack local `user_str`, validates `sz <= user_str.len` on the private copy, and writes with checked `copy_to_guest_offset`.
- `do_xen_version` (`xen/common/kernel.c:566-759`):
  - `XENVER_get_features` (`:669-712`) validates `arg` via checked `copy_from_guest(&fi, arg, 1)` before writing back the same 8-byte `fi` via `__copy_to_guest(arg, &fi, 1)` (`:711`) without modifying `arg`.
  - All other sub-ops (`:581, 595, 608, 626, 646, 659, 730, 743`) use checked `copy_to_guest`.
- `do_multicall` (`xen/common/multicall.c:51-110`):
  - Validates `guest_handle_okay(call_list, nr_calls)` once at `:51` before entering the loop.
  - Copies each entry once into `mcs->call` via `__copy_from_guest(&mcs->call, call_list, 1)` (`:59`) and executes from `mcs->call`, avoiding double fetch of `op`/`args`.
  - Writes back `result` (`:90, 94`) and continuation entry (`:103`) with `__copy_field_to_guest` / `__copy_to_guest` at the validated handle (incremented at most `nr_calls` times). For PV64, `array_access_ok` ensures `call_list` starts outside Xen VA space and any crossing into the non-canonical hole faults on `__copy_from_guest` before reaching `HYPERVISOR_VIRT_START`. For HVM/PVH, `__copy_*` calls `copy_*_user_hvm` -> `hvm_copy_*_guest_linear`.

Leads: none.

## Class d: Locking, RCU, and teardown races

Checked:
- `xen/common/kernel.c`:
  - `do_xen_version` and `xenver_varbuf_op` read only compile-time constants (`xen_*()`), `__ro_after_init` data (`xen_cap_info`, `xen_build_id`, `xen_build_id_len`), boot-initialized `saved_cmdline` (never modified after `__start_xen`), immutable `current->domain->handle`, and `current->domain` fields (`vm_assist`, paging mode, `is_hardware_domain`, `has_pirq`) on `current`, requiring no locks.
  - `print_tainted` (`:388-406`) reads global `tainted` into caller stack buffer without locks (benign bitmask read during crash dump).
  - `buildinfo_init` and `param_init` run single-threaded during `__start_xen`.
- `xen/common/multicall.c`:
  - `mcs = &curr->mc_state` (`:40`) is strictly per-vCPU and accessed only by `current` while running on the current pCPU, so non-atomic `__test_and_set_bit(_MCSF_in_multicall, &mcs->flags)` (`:45`) and `mcs->flags = 0` (`:117, 122`) cannot race with another vCPU or domain teardown.
  - `ASSERT_NOT_IN_ATOMIC()` (`:74`) checks that sub-calls do not leak locks or disable preemption (debug builds only; see class h).

Leads: none.

## Class e: Reference counts

Checked:
- `xen/common/kernel.c`: acquires no domain, vCPU, page, or grant references (`current` and `current->domain` are inherently live for the running hypercall).
- `xen/common/multicall.c`: acquires no domain, vCPU, page, or grant references directly (delegated sub-calls manage their own references).

Leads: none.

## Class f: Error paths leaving state half-updated

Checked:
- `xen/common/kernel.c`: all functions are read-only at runtime (except boot-only `__init` code and unreachable `add_taint`); error paths return directly without modifying hypervisor state.
- `xen/common/multicall.c`:
  - Every exit from `do_multicall` after setting `_MCSF_in_multicall` (`:45`) clears `mcs->flags = 0` (`:117, 122`). Reentry at `:45-49` returns `-EINVAL` without clearing the outer multicall's flag.
  - At `:94-108`, if `arch_do_multicall_call(mcs)` was preempted (`curr->hcall_preempted == true`) and `__copy_field_to_guest(call_list, &mcs->call, result)` at `:94` fails (for example because `call_list` is in a read-only guest page), `:96` sets `rc = -EFAULT` and skips the `else if ( curr->hcall_preempted )` block (`:97-108`), so `hypercall_cancel_continuation(curr)` is never called (unlike `:106` when `__copy_to_guest` fails). `do_multicall` then returns `-EFAULT` with `curr->hcall_preempted` still `true`, leaving the outer hypercall dispatcher (`_pv_hypercall` / `hvm_hypercall`) to treat `-EFAULT` as a preemption (rewinding/not advancing guest RIP and skipping `clobber_regs`).
  - At `:113`, `if ( unlikely(disp == mc_preempt) && i < nr_calls ) goto preempted;` does not check `!rc`. If `disp == mc_preempt` occurs together with a write failure (`rc = -EFAULT`) at `:94` or `:107`, the loop increments `i` without advancing `call_list`, exits due to `!rc`, and `:113` discards `-EFAULT` and creates a continuation with un-incremented `call_list` and decremented `nr_calls - i`.

Leads: `X44-0019-01`, `X44-0019-04`.

## Class g: Hypercall continuations and preemption

Checked:
- `xen/common/kernel.c`: `xenver_varbuf_op` caps string copy size at `KB(64)` (`:547`) specifically to bound execution time without needing continuation; all other `do_xen_version` sub-ops copy at most 1024 bytes (`XENVER_capabilities`, `XENVER_commandline`). No unbounded guest-controlled loops exist.
- `xen/common/multicall.c`:
  - `do_multicall` checks `if ( i && hypercall_preempt_check() ) goto preempted;` (`:56-57`), guaranteeing forward progress of at least one sub-call (`i == 0`) while preempting long guest-controlled `nr_calls` loops as soon as softirqs or guest events are pending.
  - Sub-call continuation handling (`:94-108`) fails to cancel `curr->hcall_preempted` when `__copy_field_to_guest` fails at `:94` (see class f).
  - Outer continuation creation (`:123-124`) uses format `"hi"` (`unsigned int`) for `unsigned long` `nr_calls - i`, truncating the remaining call count modulo `2^32` on 64-bit guests (see class a); if `(uint32_t)(nr_calls - i) == 0`, the resumed multicall executes zero entries and drops the preempted sub-call and remaining entries.
  - Post-loop preemption (`:113-114`) omits `!rc` when checking `disp == mc_preempt && i < nr_calls` (see class f).

Leads: `X44-0019-01`, `X44-0019-02`, `X44-0019-04`.

## Class h: `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`

Checked:
- `xen/common/kernel.c`:
  - `assign_integer_param` (`:64`): `BUG()` on unsupported `param->len` — unreachable by guests (boot-only, compile-time `struct kernel_param`).
  - `parse_params` (`:184`): `BUG()` on unknown `param->type` — unreachable by guests (`__init`).
  - `parse_bool` (`:237`), `parse_boolean` (`:294`), `parse_signed_integer` (`:332`): `ASSERT(e >= s)` — unreachable by guests (boot/dom0-only).
  - `xenver_varbuf_op` (`:540`): `ASSERT_UNREACHABLE(); return -ENODATA;` — guarded by `do_xen_version` `:748-755` switch cases, so only the 5 handled `XENVER_*` values reach `xenver_varbuf_op`; safe fallback `-ENODATA` in release builds.
- `xen/common/multicall.c`:
  - `do_multicall` (`:74`): `ASSERT_NOT_IN_ATOMIC()` — compiled out in Qubes release builds (`CONFIG_DEBUG=n`); checks internal hypervisor invariant after sub-calls, not guest input validation.
  - No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` in `xen/common/multicall.c`.

Leads: none.

## Class i: Uninitialised data copied to a guest

Checked:
- `xen/common/kernel.c`:
  - `XENVER_extraversion` (`:579`), `XENVER_compile_info` (`:590`), `XENVER_capabilities` (`:604`), `XENVER_changeset` (`:657`), `XENVER_guest_handle` when `deny` (`:726`): all stack buffers are fully zeroed with `memset` before `safe_strcpy` and `copy_to_guest`.
  - `XENVER_platform_parameters` (`:620, 632`): designated initializer of single-field structs (`uint32_t` / `uint64_t`), no padding.
  - `XENVER_get_features` (`:666-711`): `xen_feature_info_t` consists of two `uint32_t` fields with no padding; `submap_idx` is copied in and `submap` is explicitly overwritten in `case 0`.
  - `XENVER_commandline` (`:738-744`): copies `strlen(xen_deny()) + 1` bytes of string literal `"<denied>"` when `deny`, or full 1024-byte zero-initialized BSS `saved_cmdline` when dom0 (`!deny`).
  - `xenver_varbuf_op` (`:559-560`): copies exact `sz` bytes (`xen_build_id_len` or `strlen(str)`) from `str` to `arg + offsetof(struct xen_varbuf, buf)` without copying stack padding or reading past the source string.
- `xen/common/multicall.c`:
  - `:90, 94`: copies only scalar `mcs->call.result` (`uint64_t` / `uint32_t`).
  - `:100-103`: on sub-call preemption, copies `mcs->call` (64-bit) or `mcs->compat_call` (32-bit, after `xlat_multicall_entry` in `xen/common/compat/multicall.c:15-24`). Traced union overlap in `struct mc_state` (`xen/include/xen/multicall.h:14-22`): `mcs` is zero-initialized on vCPU allocation and only ever populated by `__copy_from_guest` from the same vCPU's guest memory or by `hypercall_create_continuation` / `hypercall_xlat_continuation`. Checked every `hvm32`-reachable continuation (`compat_memory_op`, `compat_arch_memory_op`, `compat_grant_table_op`, `compat_vcpu_op`, `compat_dm_op`, `do_hvm_op`, `do_event_channel_op`, `do_console_io`): every path that passes `COMPAT_ARG_XLAT_VIRT_BASE` translates it back to the 32-bit guest handle via `hypercall_xlat_continuation` before returning, so neither `mcs->compat_call.args[2..4]` nor `mcs->compat_call.unused` (overlapping upper 32 bits of `mcs->call.args[1]`) leaks hypervisor addresses.

Leads: none.

## Class j: 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs

Checked:
- `xen/common/kernel.c`:
  - `CHECK_build_id`, `CHECK_compile_info`, `CHECK_feature_info`, `CHECK_varbuf` (`:24-27`) verify ABI identity between native and compat layouts for all structures used by `do_xen_version` and `xenver_varbuf_op` (called directly from `hvm32` via `hypercall-defs.c:249`).
  - `XENVER_platform_parameters` (`:617-648`) explicitly branches on `curr->hcall_compat` (`compat_platform_parameters_t` vs `xen_platform_parameters_t`) and `is_pv_vcpu(curr)` (returning `0` for HVM/PVH).
  - `XENVER_get_features` (`:680-705`) differentiates PV (`is_pv_domain(d)`), HVM/PVH (`has_pirq(d)`, `paging_mode_translate(d)`), and dom0 (`is_hardware_domain(d)`). Note: in `r44`, `VM_ASSIST(d, pae_extended_cr3)` is checked outside `is_pv_domain(d)` (`:680`, later restricted to PV32 in upstream `8cf4ec7d9e`), which cannot be set by HVM/PVH guests in `do_vm_assist`.
- `xen/common/multicall.c`:
  - Compiled twice: native `do_multicall` (`ret_t = long`, `multicall_entry_t`, used by `pv64` and `hvm64`) and `compat_multicall` via `xen/common/compat/multicall.c` (`ret_t = int`, `multicall_entry_compat_t`, used by `hvm32`; `CONFIG_PV32` is unset).
  - `X44-0019-01` and `X44-0019-04` apply to both `do_multicall` and `compat_multicall` (`xen/common/multicall.c` compiled for PV64, HVM64/PVH, and HVM32).
  - `X44-0019-02` (`"hi"` truncation of `nr_calls - i`) affects 64-bit callers (`pv64`, `hvm64`/PVH); 32-bit `hvm32` passes a 32-bit `ecx` anyway.
  - `X44-0019-03` (`int rc` truncation of `mcs->call.result` on `mc_exit`) affects `pv64` only (`hvm_do_multicall_call` never returns `mc_exit`, and `CONFIG_PV32` is unset).
  - Neither file reads or modifies other vCPUs' state.

Leads: `X44-0019-01`, `X44-0019-02`, `X44-0019-03`, `X44-0019-04`.

## Class k: XSM checks for stub domains and driver domains

Checked:
- `xen/common/kernel.c`:
  - `do_xen_version` (`:568`) invokes `xsm_xen_version(XSM_OTHER, cmd)`. Under Qubes defaults (`CONFIG_XSM=n`), `xen/include/xsm/dummy.h:752-777` permits `version`, `platform_parameters`, `get_features`, `extraversion{,2}`, `compile_info`, `capabilities{,2}`, `changeset{,2}`, `pagesize`, and `guest_handle` to all domains (`XSM_HOOK` / unconditional), and enforces `XSM_PRIV` (`is_control_domain(current->domain)`) for `XENVER_commandline`, `XENVER_commandline2`, `XENVER_build_id`, and all unknown sub-ops. Neither stub domains (`XSM_DM_PRIV`) nor driver domains (`sys-net`/`sys-usb`) pass `XSM_PRIV`.
  - Denied `XENVER_commandline` returns `"<denied>"` (`:740-744`); denied `XENVER_commandline2` and `XENVER_build_id` return `-EPERM` (`:753-754`) before calling `xenver_varbuf_op`.
  - Runtime hypfs parameter writes (calling `parse_bool` / `parse_boolean`) are gated by `xsm_hypfs_op(XSM_PRIV)` at `xen/common/hypfs.c:687`.
- `xen/common/multicall.c`:
  - `do_multicall` / `compat_multicall` dispatches each sub-call through the exact same `call_handlers_{pv64,hvm64,hvm32}` tables (`pv_do_multicall_call` / `hvm_do_multicall_call`) as direct hypercalls, so every sub-call enforces its own XSM check.

Leads: none.

## Class l: Chunk XSA history (XSA-122, XSA-254, XSA-213)

Checked:
- **XSA-122** (`fe2e079f642e`, `xen/common/kernel.c`): added `memset(..., 0, sizeof(...))` to `XENVER_extraversion`, `XENVER_compile_info`, and `XENVER_changeset` to prevent leaking uninitialized stack bytes to guests. Rechecked all `do_xen_version` and new `xenver_varbuf_op` copy-out paths (`:559, 579, 590, 604, 620, 632, 657, 711, 726, 743`): every stack struct/buffer is fully initialized or zeroed, and `xenver_varbuf_op` copies only `sz` bytes from static/`__ro_after_init` buffers. Fix is complete.
- **XSA-254** (`7850b1c00749`, `xen/common/kernel.c`): introduced `parse_boolean()` for command-line Spectre mitigation options. Rechecked `parse_boolean` (`:286-323`) and `do_xen_version` speculation barriers (`xsm_xen_version` uses `block_speculation()` and `evaluate_nospec(d->is_privileged)`). No missing `nospec` barrier found in `kernel.c`.
- **XSA-213** (`22c096c99d8c`, `xen/common/multicall.c`): added `enum mc_disposition disp` (`mc_continue`, `mc_exit`, `mc_preempt`) to stop executing multicall entries after `HYPERVISOR_iret` or privilege-level drop. Rechecking the XSA-213 fix site in `do_multicall` (`:42, 88-115`):
  - The security property (halting further sub-calls after `mc_exit` or `mc_preempt`) holds: the loop condition `!rc && disp == mc_continue && i < nr_calls` (`:54`) terminates immediately whenever `disp != mc_continue`.
  - However, the XSA-213 patch introduced two defects at the fix site: (1) `:92` stores 64-bit `mcs->call.result` into 32-bit `int rc` (`:42`), truncating the restored `%rax` for `HYPERVISOR_iret` in a PV64 multicall (`X44-0019-03`), and (2) `:113` checks `if ( unlikely(disp == mc_preempt) && i < nr_calls )` without checking `!rc`, so a copy-out failure (`rc = -EFAULT`) alongside `mc_preempt` drops `-EFAULT` and creates a misaligned continuation (`X44-0019-04`). In addition, the earlier refactor `b26c93fb1b` omitted `hypercall_cancel_continuation(curr)` on the `__copy_field_to_guest` failure path at `:94-96` (`X44-0019-01`).

Leads: `X44-0019-01`, `X44-0019-03`, `X44-0019-04`.
