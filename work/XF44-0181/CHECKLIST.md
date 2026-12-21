# Bug-Class Checklist: Chunk X44-0181

Files reviewed in `/srv/lanes/xenwave/trees/r44/`:
- `xen/arch/x86/include/asm/system.h:1-259`
- `xen/arch/x86/include/asm/time.h:1-98`
- `xen/arch/x86/include/asm/tsc.h:1-49`

## a. Sizes, counts and indices from a guest
- Checked `xchg()` (`system.h:34-35`), `__xchg()` (`system.h:44-71`), `__cmpxchg()` (`system.h:79-111`), `cmpxchg_local_()` (`system.h:113-143`), `__xadd()` (`system.h:151-180`), and `arch_fetch_and_add()` (`system.h:188-189`).
- Operand `size` is compile-time `sizeof(*(ptr))` for all macro callers (`xchg`, `cmpxchg`, `cmpxchgptr`, `arch_fetch_and_add`), and switched strictly to `{1, 2, 4, 8}` in the sole direct runtime caller `hvmemul_cmpxchg()` (`xen/arch/x86/hvm/emulate.c:1762-1780`).
- Checked sub-register upper-bit behavior on `size == 1` and `size == 2` in `__xchg` (`xchg %b/%w`), `__cmpxchg` (`lock cmpxchg %b/%w`), `cmpxchg_local_` (`cmpxchg %b/%w`), and `__xadd` (`lock xadd %b/%w`). Verified every `bool` `xchg` caller uses `test_and_set_bool`/`test_and_clear_bool` (`true`/`false`, zero upper 56 bits), `hvmemul_cmpxchg` zero-initializes `old`/`new` before `memcpy(..., bytes)` (`hvm/emulate.c:1766-1769`), and all other `cmpxchg`/`arch_fetch_and_add` macros cast back to `__typeof__(*(ptr))` (truncating upper bits for non-`bool` scalars).
- Noted missing `default:` link-time size guards in `__xchg` (`system.h:69-70`) and `__cmpxchg` (`system.h:109-110`), unlike `__xadd` (`system.h:177-178`, `__bad_fetch_and_add_size()`) and `cmpxchg_local_` (`system.h:116`, `prev = ~old`); verified every caller in `r44` uses width 1, 2, 4, or 8.
- Checked 64-bit shift arithmetic `(high << 32) | low` in `rdtsc()` (`tsc.h:13`) and `rdtsc_ordered()` (`tsc.h:35`): both `low` and `high` are `uint64_t` and x86-64 `rdtsc`/`rdtscp` zero-extend `EAX`/`EDX` to 64 bits.
- Checked `PIT_TCW_CH(n)` / `PIT_LTCH_CH(n)` (`time.h:67,91`) and all PIT bitmask constants (`time.h:67-96`) against all callers (`apic.c:943`, `time.c:227-2818`): all pass constant channel numbers `0..3`.
- Leads produced: none.

## b. Guest-controlled array indices without speculation barriers
- Checked all 406 lines across `system.h`, `time.h`, and `tsc.h`. None of the functions or macros perform array indexing or table lookups on guest-supplied indices.
- Leads produced: none.

## c. Guest memory read twice (double fetch) and guest handle access
- Checked `clflush()` (`system.h:19-22`), `clflushopt()` (`system.h:24-27`), `clwb()` (`system.h:29-32`), `__cmpxchg()` (`system.h:79-111`), and `cmpxchg_local_()` (`system.h:113-143`), which are the only functions in the chunk whose `ptr`/`p` argument can point to mapped guest RAM (`hvmemul_cache_op` at `hvm/emulate.c:2484-2488`, `hvmemul_cmpxchg` at `hvm/emulate.c:1771-1773`, `guest_cmpxchg` in `grant_table.c:808,2259`, `set_ad_bits` in `guest_walk.c:41`, `paging_cmpxchg_guest_entry` in `pv/mm.h:52`).
- Verified none of these use `copy_from_guest`/`copy_to_guest`/`guest_handle_*`. Each performs a single hardware cache or atomic compare-exchange instruction on a caller-mapped Xen virtual address with an active page reference (`hvmemul_map_linear_addr` with `IS_ERR_OR_NULL` / `IS_ERR` checks).
- Leads produced: none.

## d. Locking, memory barriers, RCU, and concurrency races
- Checked all memory barrier and IRQ-control macros in `system.h:191-254`: `mb()`, `rmb()`, `wmb()`, `smp_mb()`, `smp_rmb()`, `smp_wmb()`, `set_mb()`, `set_wmb()`, `smp_mb__before_atomic()`, `smp_mb__after_atomic()`, `local_irq_disable()`, `local_irq_enable()`, `safe_halt()`, `halt()`, `local_save_flags()`, `local_irq_save()`, `local_irq_restore()`, and `local_irq_is_enabled()`.
- Checked `smp_mb()` (`system.h:210`: `lock addl $0, -4(%%rsp)` with `"memory"` clobber) against `-mno-red-zone` in `xen/arch/x86/arch.mk:31` and interrupt stacking semantics.
- Checked `local_irq_restore(x)` (`system.h:238-247`): the inline assembly omits the `"memory"` clobber (removed in commit `e5fc6434d710`), unlike `local_irq_disable()`, `local_irq_enable()`, and the ARM/PPC implementations. Verified with GCC `-O2` that stores inside `local_irq_save()`..`local_irq_restore()` can be sunk past `popfq` or eliminated and loads reused across `popfq`. Inspected all 73 inlined `local_irq_restore` sites in the built `r44` `xen-syms` (`vmx_load_vmcs`, `call_rcu`, `map_domain_page`, `unmap_domain_page`, `dpci_softirq`, `hvm_do_IRQ_dpci`, `switch_cr3_cr4`, `flush_area_local`, `handle_PF`, `_read_unlock_irqrestore`/`_write_unlock_irqrestore`, `_rspin_unlock_irqrestore`, `set_timer`, `stop_timer`, etc.).
- Checked `smp_mb__before_atomic()` and `smp_mb__after_atomic()` (`system.h:217-218`): both are defined as `do { } while (0)` instead of `barrier()`, while x86 non-value-returning atomics in `xen/arch/x86/include/asm/atomic.h` (`atomic_add`, `atomic_sub`, `atomic_inc`, `atomic_dec`, `atomic_and`) omit `"memory"` clobbers. Inspected both callers in `r44` (`xen/common/rcupdate.c:203` `rcu_barrier_action` and `xen/common/sched/core.c:1427` `vcpu_block`) and their compiled code in `build-r44/xen/xen-syms`.
- Checked `rdtsc_ordered()` (`tsc.h:16-36`): uses `alternative_io_2()` (`asm/alternative.h:168-173`), which has no `"memory"` clobber (unlike `r43`'s `alternative("lfence", "mfence", ...)`). Checked all callers in `r44`; the only caller relying on `rdtsc_ordered()` as a load fence (`read_hyperv_timer` in `xen/arch/x86/time.c:889`) is compiled out under Qubes `.config` (`# CONFIG_HYPERV_GUEST is not set`) and applies only to Xen-on-Hyper-V. Built Qubes callers (`get_s_time_fixed`, `time_calibration_*`, `init_percpu_time`, `time_latch_stamps`, `read_pt_and_tsc`, `udelay`, `get_cycles`) do not rely on `rdtsc_ordered()` as a compiler memory barrier.
- Checked `clflush`/`clflushopt`/`clwb` (`system.h:19-32`) against `cache_writeback` (`flushtlb.c:298-317`, out-of-line function with trailing `sfence` + `"memory"` clobber, LTO disabled in `r44/xen/.config`) and `hvmemul_cache_op` (`hvm/emulate.c:2484-2488`).
- Leads produced: `X44-0181-01`, `X44-0181-02`.

## e. Reference counts
- Checked all functions and macros in `system.h`, `time.h`, and `tsc.h`: none acquire or release page, domain, RCU, or grant reference counts directly (`__cmpxchg` and `__xadd` are low-level atomic primitives called by `mm.c` and `domain.c`, whose reference counting logic resides in those callers).
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all control flow in `system.h`, `time.h`, and `tsc.h`. None of the 13 inline functions or macros contain multi-step state mutations with partial-failure error paths.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all functions in `system.h`, `time.h`, and `tsc.h`: none contain loops, hypercall continuation state, or unbounded work. Every function executes a fixed constant sequence of 1-4 instructions.
- Leads produced: none.

## h. ASSERT()-only checks and guest-reachable BUG()/panic() paths
- Checked `write_tsc(val)` (`tsc.h:44-47`): contains `ASSERT(!boot_cpu_has(X86_FEATURE_TSC_RELIABLE));` (compiled out because `CONFIG_DEBUG` is not set in `r44/xen/.config`). Verified all callers (`time.c:1212,2218,2247,2459,2476`, `smpboot.c:179`) are internal host TSC calibration/resume paths unreachable with guest-controlled triggers.
- Checked `local_save_flags(x)` (`system.h:230`) and `local_irq_restore(x)` (`system.h:240`): use compile-time `BUILD_BUG_ON(sizeof(x) != sizeof(long))`, no runtime `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`.
- Checked all 13 functions: none contain `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked all 13 functions and macros: none allocate or copy structures to a guest. In `rdtsc_ordered()` (`tsc.h:18,32`), `aux` is an unused dummy output variable (`"=c" (aux)`) solely to inform the compiler that the `rdtscp` alternative clobbers `%rcx`; `aux` is never read or returned. In `hvmemul_cmpxchg()` (`hvm/emulate.c:1766-1776`), `old`/`new` are zero-initialized before `__cmpxchg()`/`cmpxchg_local_()` and only `bytes` bytes of `cur` are copied back to `p_old`.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPU state
- Checked `r44/xen/.config`: `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_PV32=n`, `CONFIG_SHADOW_PAGING=n`.
- Checked all inline assembly in `system.h` and `tsc.h` for 64-bit x86 assumptions: `local_save_flags` uses `__OS` (`q`), `local_irq_restore` uses explicit `pushfq`/`andq`/`orq`/`popfq`, `__xchg`/`__cmpxchg`/`cmpxchg_local_`/`__xadd` handle 1/2/4/8-byte widths cleanly with `%b`/`%w`/`%k`/`%q`, and `rdtsc`/`rdtsc_ordered` use 64-bit `uint64_t` outputs.
- Checked PV vs HVM/PVH caller differences for `wbinvd`/`wbnoinvd` (`pv/emul-priv-op.c:1243-1252` and `mm.c:3815` vs `vmx.c:1512,3865` and `hvm.c:2388-2392`), `clflush`/`clflushopt`/`clwb` (`hvm/emulate.c:2451-2488`), `__cmpxchg`/`cmpxchg_local_` (`hvm/emulate.c:1771-1773`), and `rdtsc` (`hvm/hvm.c:408,451` vs `pv/emul-priv-op.c:940`).
- Leads produced: none.

## k. XSM checks for stub domains and driver domains
- Checked `r44/xen/.config`: `CONFIG_XSM` is not set (dummy XSM policy applies).
- None of the 13 low-level hardware/atomic inline functions perform XSM checks directly; privilege gating for cache-flush instructions (`wbinvd`, `wbnoinvd`, `clflush`, `clflushopt`, `clwb`) is enforced by callers via `cache_flush_permitted(d)` (`vmx.c:3865`, `mm.c:3815`, `pv/emul-priv-op.c:1243`, `hvm/emulate.c:2451`) or IOMMU + passthrough/IO-cap checks (`hvm.c:2388-2391`), which intentionally allow PCI passthrough driver domains (such as `sys-net` and `sys-usb`) and exclude plain HVM/PVH AppVMs and PV stub domains without passthrough caps.
- Leads produced: none.

## l. Chunk XSA history (`xsa-history.tsv`)
- `xsa-history.tsv` lists `XSA-240` (`b7582acc76d6`) for `xen/arch/x86/include/asm/system.h`, and no XSAs for `time.h` or `tsc.h`.
- XSA-240 (2017, upstream `6987fc7558` and follow-ups `2c458dfcb5`, `e40b0219a8`, `77beba7c92`, `7473efd12f` / XSA-309) limited PV linear page table chaining using `pg->linear_pt_count` (`int16_t`), which required 2-byte atomic fetch-and-add (`arch_fetch_and_add` / `__xadd` in `system.h:149-189`) and 2-byte `cmpxchg` (`system.h:79-111`).
- Checked `__xadd()` (`system.h:151-180`), `arch_fetch_and_add()` (`system.h:188-189`), and `__cmpxchg()` (`system.h:79-111`) for 2-byte (`case 2`) correctness: `lock xadd %w[v], %[ptr]` and `lock cmpxchg %w[new], %[ptr]` use proper `%w` operands, `"+m" (*(volatile uint16_t *)ptr)`, `"memory"` clobber, and `(typeof(*(ptr)))` return casts (`arch_fetch_and_add` also casts `(v)` to `typeof(*(ptr))` and guards unsupported sizes via `__bad_fetch_and_add_size()`). Moreover, `CONFIG_PV_LINEAR_PT` is disabled in Qubes `r44/xen/.config` (`# CONFIG_PV_LINEAR_PT is not set`).
- Leads produced: none.
