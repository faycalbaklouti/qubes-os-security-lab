# Findings — X44-0209 (r44)

No leads.

## Why the bug-class pass found nothing

All 10 header files in chunk `X44-0209` (1,248 lines, 37 functions) consist of small core utility inlines, compile-time stubs, and allocation/locking wrappers:

1. **No guest-controlled inputs reach defective logic.** Of the 37 functions, 7 are not compiled in the Qubes r44 x86 configuration (`CONFIG_SHADOW_PAGING=n`, `CONFIG_TRACEBUFFER=n`, `CONFIG_LLC_COLORING` disabled, or unused static inlines), and 14 are unreachable by untrusted HVM/PVH qubes, stub domains, or driver domains (called only from `__init` boot code or behind `XSM_PRIV` dom0-only `sysctl`/`domctl`/`platform_op` hypercalls).
2. **All 16 remaining built functions are safe wrappers or no-op stubs.**
   - `spinlock.h` (7 reachable acquire wrappers): every lock and trylock wrapper delegates to the FIFO ticket lock in `xen/common/spinlock.c` and applies the XSA-453 `block_lock_speculation()` / `lock_evaluate_nospec()` barriers consistently.
   - `tasklet.h` (`tasklet_work_to_do`): reads the local per-CPU status bitmask in `idle_loop` with no guest-controlled index or race.
   - `timer.h` (`timer_is_active`): checks `timer->status >= TIMER_STATUS_in_heap` under `timer_lock` (`xen/common/timer.c`) or `desc->lock` (`xen/arch/x86/irq.c:irq_guest_eoi_timer_fn`).
   - `trace.h` (`trace_will_trace_event`, `trace`): compiled to constant `0` / empty no-op stubs because `CONFIG_TRACEBUFFER` is not set.
   - `vmap.h` (`iounmap`): page-aligns hypervisor `ioremap()` pointers and calls `vunmap()`; no untrusted domain controls `va`, and all live x86 callers map host MMIO above 1 MiB.
   - `xmalloc.h` (`_xmalloc_array`, `_xzalloc_array`) and `xvmalloc.h` (`_xvmalloc_array`, `_xvzalloc_array`): all guard `size * num` against overflow with `if ( size && num > UINT_MAX / size ) return NULL;`, and `xvmalloc_array`/`xvzalloc_array` also guard 2D dimension products with `__builtin_umull_overflow`.
3. **Checked macros and cross-file boundaries.**
   - The `*_flex_struct` macros (`xmalloc.h:45-54`, `xvmalloc.h:42-51`) compute `offsetof(type, field[nr])` without an overflow check, but every x86 call site in `r44` passes a compile-time constant, a small bounded hardware/domain count, or dom0-only `uint32_t` microcode length (which cannot overflow 64-bit `size_t` or `PFN_ORDER`).
   - `XFREE`/`XVFREE` clear the pointer before freeing and have no side-effecting call sites in `r44`.
   - Historical XSAs touching this chunk (`XSA-114`, `XSA-453` on `spinlock.h`; `XSA-273` on `tasklet.h`) are complete in `r44`.

## scope.tsv reachability discrepancies

Three files marked class `G` in `scope.tsv` are not actually reachable by any untrusted guest, stub domain, or driver domain under Qubes OS defaults:

- `xen/include/xen/sort.h` (labeled `G` via `xen/arch/x86/extable.c`): actually **BOOT-only**. Its only x86 callers are `sort_exception_table()` (marked `init_or_livepatch`, which becomes `__init` because `CONFIG_LIVEPATCH` is not set, called only from `xen/arch/x86/setup.c:1164`) and `pfn_pdx_compression_setup()` (`__init` in `xen/common/pdx.c:349`).
- `xen/include/xen/suspend.h` (labeled `G` via `xen/common/domain.c`): actually **D0-only** (and an empty no-op stub on x86). Its sole caller `domain_resume()` (`xen/common/domain.c:1442`) is invoked only from `XEN_DOMCTL_resumedomain` (`domctl.c:671`) and `XEN_DOMCTL_soft_reset`/`soft_reset_cont` (`domctl.c:743`), both restricted to dom0 by `xsm_domctl(XSM_PRIV, d, op)` (`xen/include/xsm/dummy.h:151`).
- `xen/include/xen/unaligned.h` (labeled `G` via `xen/lib/xxhash64.c`): actually **BOOT/D0-only** (with 3 of 12 functions `not-built`). Every caller of `xxhash64.c` in `r44/xen/` is `xen/common/zstd/decompress.c` called exclusively by `__init unzstd()`, and every other built caller is either an `__init` boot decompressor (`unlzo.c`, `lzo.c`, `unlz4.c`, `unxz.c`, `unzstd.c`) or `xen/lib/sha2-256.c` called exclusively from `xen/arch/x86/cpu/microcode/amd.c:144` (boot / dom0-only `XENPF_microcode_update*` behind `xsm_platform_op(XSM_PRIV)`).

Additional per-function scope notes on validly `G`-classified headers:
- `xen/include/xen/spinlock.h`: `nrspin_lock_irq` is D0-only (`read_console_ring` behind `do_sysctl` `XSM_PRIV`).
- `xen/include/xen/trace.h`: `tb_control` is D0-only (`do_sysctl` `XSM_PRIV`), `__trace_hypercall` and `trace_time` are `not-built`, and all 5 functions are no-op/constant stubs because `CONFIG_TRACEBUFFER` is not set.
- `xen/include/xen/vmap.h`: `vm_init` is BOOT-only (`__start_xen`).
- `xen/include/xen/tasklet.h`: `tasklet_is_scheduled` is `not-built` (`CONFIG_SHADOW_PAGING=n`).
- `xen/include/xen/xmalloc.h`: `_xrealloc_array` is `not-built` (`CONFIG_LLC_COLORING` not enabled on x86).
