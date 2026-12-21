# Bug-Class Checklist: X44-0175 (`xen/xsm/xsm_core.c:1-231`, tree `r44`)

Scope examined: all 231 lines and 7 functions of `xen/xsm/xsm_core.c` in `/srv/lanes/xenwave/trees/r44`, together with its direct callees in `xen/include/xsm/xsm.h` and `xen/include/xsm/dummy.h` and hypercall dispatch in `xen/include/hypercall-defs.c`, `xen/arch/x86/pv/hypercall.c`, and `xen/arch/x86/hvm/hypercall.c`. Under Qubes OS `xen/.config` (`# CONFIG_XSM is not set`, `# CONFIG_PV32 is not set`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_HAS_DEVICE_TREE_DISCOVERY` unset), lines 21-219 (`parse_xsm_param`, `xsm_core_init`, `xsm_multiboot_init`, `xsm_dt_init`, `has_xsm_magic`) are excluded by `#ifdef CONFIG_XSM`, leaving only `do_xsm_op` (lines 221-224) and `compat_xsm_op` (lines 227-230) compiled into `xsm/xsm_core.o` (confirmed in `meta/r44/build/dwarf-functions.tsv:13620-13743`).

## a. Sizes, counts, and indices from a guest
- Checked `do_xsm_op` (`xen/xsm/xsm_core.c:221-224`) and `compat_xsm_op` (`xen/xsm/xsm_core.c:227-230`): neither function receives, parses, or performs arithmetic on any guest-supplied size, count, or index. The sole parameter `op` (`XEN_GUEST_HANDLE_PARAM(void)`) is passed to `xsm_do_xsm_op`/`xsm_do_compat_op`, which inline to `return -ENOSYS;` in `xen/include/xsm/dummy.h:432-441`.
- Checked compiled-out `#ifdef CONFIG_XSM` boot functions (`xen/xsm/xsm_core.c:59-216`): `policy_size` in `xsm_core_init` (lines 80-90), `xsm_multiboot_init` (lines 147-162), and `xsm_dt_init` (lines 174-188) and `sizeof(magic)` in `has_xsm_magic` (line 211) originate from trusted bootloader/FDT modules or built-in policy data during `__init`, never from a guest.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 231 lines of `xen/xsm/xsm_core.c`: the file contains zero array indexing operations (`[...]` does not appear anywhere in `xen/xsm/xsm_core.c`).
- Checked hypercall dispatch into `do_xsm_op` and `compat_xsm_op`: `xen/include/hypercall-defs.c:265` generates `switch`/`if` dispatch in `call_handlers_pv64`, `call_handlers_hvm64`, and `call_handlers_hvm32` (not an unchecked guest-indexed table inside `xsm_core.c`), and both functions return `-ENOSYS` immediately.
- Leads: none.

## c. Guest memory double-fetch and guest copy helpers
- Checked `do_xsm_op` (lines 221-224) and `compat_xsm_op` (lines 227-230) plus inlined `xsm_do_xsm_op` (`xen/include/xsm/dummy.h:432-435`) and `xsm_do_compat_op` (`xen/include/xsm/dummy.h:438-441`): no `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or guest pointer dereference occurs anywhere in `xen/xsm/xsm_core.c`.
- Checked lines 21-219 (`#ifdef CONFIG_XSM`, not built): `copy_from_paddr(&magic, start, sizeof(magic))` at line 211 (`has_xsm_magic`) reads 4 bytes once from a trusted bootloader physical address at `__init` time on device-tree platforms only.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `do_xsm_op` (lines 221-224) and `compat_xsm_op` (lines 227-230): neither accesses shared mutable state, domain/vCPU pointers, locks, or RCU read-side sections.
- Checked static state in lines 34-57 (`xsm_ops`, `xsm_ops_registered`, `xsm_bootparam`, all inside `#ifdef CONFIG_XSM`, not built): `xsm_ops_registered` and `xsm_bootparam` are `__initdata` modified only during single-threaded early boot (`parse_xsm_param`, `xsm_core_init`); `xsm_ops` is `__alt_call_maybe_initdata` populated once before alternative patching in `__init`.
- Leads: none.

## e. Reference counts and leaks/underflows on error paths
- Checked all 231 lines of `xen/xsm/xsm_core.c`: there are no calls to `get_page`, `put_page`, `get_domain`, `put_domain`, `rcu_lock_domain_by_id`, `rcu_unlock_domain`, or grant map helpers.
- Checked resource cleanup in compiled-out boot functions (`xen/xsm/xsm_core.c:143-193`): `xsm_multiboot_init` calls `bootstrap_unmap()` on both the error path (line 156) and normal path (line 163); `xsm_dt_init` calls `xfree(policy_buffer)` on line 190 after `xsm_core_init` (and `policy_buffer` is only allocated when `xsm_dt_policy_init` succeeds).
- Leads: none.

## f. Error paths that leave state half-updated
- Checked `do_xsm_op` (lines 221-224) and `compat_xsm_op` (lines 227-230): no state is mutated before or after returning `-ENOSYS`.
- Checked compiled-out `#ifdef CONFIG_XSM` boot functions (`xen/xsm/xsm_core.c:59-193`):
  - `parse_xsm_param` (lines 59-77) leaves `xsm_bootparam` untouched on invalid strings and returns `-EINVAL`.
  - `xsm_core_init` (lines 80-140) runs `xsm_fixup_ops(&xsm_ops)` (line 129) even when `flask_init`/`silo_init` returns `NULL`, then sets `xsm_ops_registered = XSM_OPS_REG_FAILED` and returns `-EFAULT` (lines 131-137).
  - Non-guest boot observation (not compiled under Qubes because `CONFIG_XSM` is unset, and reachable only from `__start_xen` / ARM `start_xen` on trusted bootloader data): in `xsm_multiboot_init` (lines 153-165), an error from `xsm_multiboot_policy_init` returns `-EINVAL` before calling `xsm_core_init` (which leaves `xsm_ops` unpopulated if the caller continues), and line 162 assigns `ret = xsm_core_init(...)` before returning `0` unconditionally (ignored by `__start_xen` at `xen/arch/x86/setup.c:1966`). The same early return before `xsm_core_init` exists in compiled-out ARM `xsm_dt_init` (lines 180-185). No guest, stub domain, or driver domain can reach these `__init` paths, and neither function is built in Qubes.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked `do_xsm_op` (lines 221-224) and `compat_xsm_op` (lines 227-230): O(1) constant-time return of `-ENOSYS`, no loops, no `hypercall_create_continuation`, and no unbounded work.
- Checked lines 21-219 (`#ifdef CONFIG_XSM`, not built): no loops and no hypercall context.
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked all 231 lines of `xen/xsm/xsm_core.c`:
  - `do_xsm_op` (lines 221-224) and `compat_xsm_op` (lines 227-230) contain no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` calls.
  - Line 114 inside `xsm_core_init` has `ASSERT_UNREACHABLE();` in the `default:` branch of `switch ( xsm_bootparam )`. This function is compiled out (`#ifdef CONFIG_XSM`), runs only at `__init` time, and `xsm_bootparam` is only ever assigned one of the three handled enum values (`XSM_BOOTPARAM_DUMMY`, `XSM_BOOTPARAM_FLASK`, `XSM_BOOTPARAM_SILO`).
- Leads: none.

## i. Uninitialised data copied to a guest
- Checked `do_xsm_op` (lines 221-224) and `compat_xsm_op` (lines 227-230): neither copies any structure or buffer to guest memory; both return the constant `-ENOSYS` in the return register (`rax` / `eax` / multicall `result`).
- Checked `xen/arch/x86/pv/hypercall.c:47-50` and `xen/arch/x86/hvm/hypercall.c:163-180`: returning `-ENOSYS` leaves no uninitialised hypervisor stack or padding bytes exposed to the guest.
- Leads: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Checked `do_xsm_op` (`xen/xsm/xsm_core.c:221-224`, returning `long`) vs `compat_xsm_op` (`xen/xsm/xsm_core.c:227-230`, returning `int` under `#ifdef CONFIG_COMPAT`):
  - `xen/include/hypercall-defs.c:265` maps `__HYPERVISOR_xsm_op` (27) to `do_xsm_op` for `pv64` and `hvm64`, and to `compat_xsm_op` for `hvm32` (and `pv32`, which is compiled out because `# CONFIG_PV32 is not set` in Qubes `xen/.config`).
  - Both 64-bit PV/HVM/PVH (`pv_hypercall`, `pv_do_multicall_call`, `hvm_hypercall`, `hvm_do_multicall_call`) and 32-bit HVM/PVH (`hvm_hypercall` `else` branch at `xen/arch/x86/hvm/hypercall.c:175`, `hvm_do_multicall_call` at line 213) ignore `op` completely and return `-ENOSYS` (`-38L` / `-38` -> `0xffffffda` in 32-bit `regs->eax` and `compat_multicall_entry.result`).
  - Neither path inspects or mutates any other vCPU's state.
- Leads: none.

## k. XSM checks for privileged operations from stub domains or driver domains
- Checked `do_xsm_op` (lines 221-224) and `compat_xsm_op` (lines 227-230): with `CONFIG_XSM` unset in Qubes `xen/.config`, both dispatch directly to the dummy stubs in `xen/include/xsm/dummy.h:432-441` and reject every caller (dom0, stub domain, driver domain, HVM/PVH AppVM) with `-ENOSYS`. No privileged operation is exposed.
- Checked `xsm_core.c` lines 21-219 (`#ifdef CONFIG_XSM`): not compiled when `CONFIG_XSM` is unset, and contains only boot-time framework setup rather than runtime access checks. (Runtime dummy policy enforcement for other hypercalls lives in `xen/include/xsm/dummy.h`, chunk X44-0173, not in `xen/xsm/xsm_core.c`.)
- Leads: none.

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/xsm/xsm_core.c` has one historical XSA entry, `XSA-295` (commit `cb8e0d28e8df`, "xen/arm: Turn on SILO mode by default on Arm").
- Inspected commit `cb8e0d28e8df` in `/srv/qubes-lab/repos/xen`: on `xen/xsm/xsm_core.c`, it changed `xsm_dt_init()`'s final return statement from `return ret;` to `return ret ?: (xsm_bootparam == XSM_BOOTPARAM_SILO);` so ARM `setup.c:406` can detect whether SILO mode is active (mitigating an ARM exclusive load-store atomic DoS on shared pages).
- Verified in r44 `xen/xsm/xsm_core.c:192`: the XSA-295 return expression `return ret ?: (xsm_bootparam == XSM_BOOTPARAM_SILO);` is still present and unchanged. On Qubes x86, `xsm_dt_init` is also compiled out (`CONFIG_XSM` and `CONFIG_HAS_DEVICE_TREE_DISCOVERY` are both unset), and XSA-295's ARM exclusive-atomic issue does not apply to `xsm_core.c` on x86.
- Leads: none.
