# X44-0009 Findings

No leads.

## Summary of Bug-Class Pass and Cross-Tree Comparison

All 6 functions and all surrounding macros and declarations in `xen/arch/x86/include/asm/hypercall.h:1-82` and `xen/arch/x86/include/asm/uaccess.h:1-428` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue) were audited in source order and across bug classes (a)-(l) with no guest-triggerable security defects found:

1. `xen/arch/x86/include/asm/hypercall.h`:
   - `clobber_regs64` (lines 45-59) and `clobber_regs32` (lines 61-75) compile to empty no-op functions under the Qubes release configuration (`# CONFIG_DEBUG is not set`, which defines `NDEBUG` at `xen/include/xen/config.h:88-90`). Even in debug builds, callers guard `!curr->hcall_preempted && regs->rax/eax != -ENOSYS`, `clobber_regs()` uses `array_access_nospec(t##b, n)` with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, and `gen_hypercall.awk` bounds `nargs <= 5`.
   - `r43` vs `r44` difference: `r44` only added `break;` to `case 1` in `clobber_regs64` and `clobber_regs32` (MISRA C Rule 16.3, commit `c4fe5296e6`), a `SAF-10-safe` comment, parameter rename `ptr -> p`, and removed `#ifdef CONFIG_PV` around the `pv_hypercall` prototype. No behavioral or security difference exists in `r43`.
   - `XSA-273` (`c612481d1c92`) previously fixed a manual compat prototype mismatch in this header; hypercall prototypes are now generated automatically by `xen/scripts/gen_hypercall.awk`.

2. `xen/arch/x86/include/asm/uaccess.h`:
   - `__copy_to_guest_pv` (lines 252-274) and `__copy_from_guest_pv` (lines 293-315) guard their `1/2/4/8`-byte fast paths with `__builtin_constant_p(n) && !((unsigned long)ptr & (n - 1))` (commit `67a8e5721e`, present in both `r43` and `r44`) so misaligned accesses fall through to byte-granular `rep movsb` in `copy_{to,from}_guest_ll`. Both the fast path (`put_guest_size`/`get_guest_size` with `UA_KEEP`) and the `*_ll` path apply `stac()`/`clac()`, `guest_access_mask_ptr` (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`, converting any address in `[1UL<<47, HYPERVISOR_VIRT_END-1]` to a non-canonical address with bit 47 clear), `_ASM_EXTABLE` recovery, and destination zero-padding on read faults. While `n` narrows from `unsigned long` to `unsigned int` in the fallback call to `copy_{to,from}_guest_ll`, no guest-reachable PV64 caller in `r44` can pass a length `>= 4 GiB`.
   - `copy_to_unsafe` (lines 329-351) has zero callers anywhere in `r44` (`built=no`).
   - `copy_from_unsafe` (lines 368-392) is called only from `do_invalid_op()` (`xen/arch/x86/traps.c:1353`) on Xen-mode `#UD` after rejecting `guest_mode(regs)` and checking `is_active_kernel_text(regs->rip)` with constant size `sizeof(uint8_t) == 1`.
   - Non-security observation (not a lead): the doc comment for `get_guest` (`uaccess.h:43`) states that `@x` is set to zero on error, whereas `get_guest_check` (`uaccess.h:144-145`) returns `-EFAULT` without zeroing `x` when `access_ok()` fails. However, `get_guest` / `get_guest_check` has zero callers anywhere in `r44` (and `r43`), so it is dead macro code with no runtime impact.
   - `r43` vs `r44` difference: `r44` only changed `__asm__ __volatile__` to `asm_inline volatile`, `s32` to `int32_t`, and dropped unused `__start___pre_ex_table`/`__stop___pre_ex_table` declarations. No behavioral or security difference exists in `r43`.
   - `XSA-451` (`91f5f7a91549`) added `unsigned long *stub_ra` to `search_exception_table()`; the declaration matches `extable.c:90` and `traps.c:1295`, and all `_ASM_EXTABLE` sites in `uaccess.h` are direct inline `mov` instructions rather than emulation stub `CALL`s.
   - Upstream `QubesOS/xen` (`dev-qubes` at `/srv/qubes-lab/repos/xen` on `aws`): no commits touch `xen/arch/x86/include/asm/hypercall.h` or `xen/arch/x86/include/asm/uaccess.h` after `r44` (`76193ef47d` / `218e06e59a` are the latest).
