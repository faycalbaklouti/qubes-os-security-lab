# Bug-Class Checklist — X44-0209 (r44)

Scope: `xen/include/xen/sort.h:1-63`, `xen/include/xen/spinlock.h:1-363`, `xen/include/xen/suspend.h:1-22`, `xen/include/xen/tasklet.h:1-67`, `xen/include/xen/timer.h:1-123`, `xen/include/xen/trace.h:1-90`, `xen/include/xen/unaligned.h:1-87`, `xen/include/xen/vmap.h:1-150`, `xen/include/xen/xmalloc.h:1-186`, `xen/include/xen/xvmalloc.h:1-97`.

This checklist records what was checked and where for each bug class.

## a. Sizes, counts and indices (overflow, truncation, signedness, off-by-one, missing upper bound)
- `xen/include/xen/sort.h:25-61`: Checked `i = (num / 2) * size`, `n = num * size`, `r * 2 + size < n`, `c < n - size`, and `c < i - size`. `n - size` and `i - size` cannot underflow because the loop conditions require `r * 2 + size < n` (or `< i`), implying `n > size` (or `i > size`). `num == 0` and `size == 0` exit immediately; `num == 1` performs one self-swap `swap(base, base)`, checked against both x86 callers (`extable.c:42-52` `swap_ex`, `pdx.c:342-347` `swp_node`), both of which handle `a == b`. Both x86 callers are `__init` boot-only.
- `xen/include/xen/spinlock.h:11-24,194-223`: Checked `spinlock_tickets_t` (`uint16_t head, tail`) against `NR_CPUS <= SPINLOCK_NO_CPU` (`BUILD_BUG_ON` at `xen/common/spinlock.c:488`). Checked `rspinlock_t` `uint8_t recurse_cnt` (`SPINLOCK_MAX_RECURSE = 15`) and all 23 `rspin_lock` callers; nesting depth is statically bounded and not guest-controlled.
- `xen/include/xen/xmalloc.h:86-111`: Checked `_xmalloc_array`, `_xzalloc_array`, and `_xrealloc_array`. All three guard multiplication with `if ( size && num > UINT_MAX / size ) return NULL;`, capping total byte size at `UINT_MAX` so `size * num` cannot overflow 64-bit `unsigned long` or truncate `PFN_ORDER` in `xmalloc_whole_pages()` (`xen/common/xmalloc_tlsf.c:558`). Checked zero-size allocations returning `ZERO_BLOCK_PTR` (`0xBAD0BAD0BAD0BAD0UL`) and verified `xen/arch/x86/lib/memset.S` executes zero memory accesses when count is 0.
- `xen/include/xen/xmalloc.h:45-54` and `xen/include/xen/xvmalloc.h:42-51`: Checked `xzalloc_flex_struct`, `xmalloc_flex_struct`, `xrealloc_flex_struct`, `xvzalloc_flex_struct`, `xvmalloc_flex_struct`, and `xvrealloc_flex_struct`. These macros compute `offsetof(type, field[nr])` without an overflow check. Audited all 9 x86 call sites in `r44`: `vpci/msix.c:728` (`max_entries <= 2048`), `vpmu_amd.c:475` (`2 * num_counters`), `microcode/core.c:646` (dom0-only `XENPF_microcode_update`/`2` with `uint32_t length`, which cannot overflow 64-bit `size_t` or `PFN_ORDER`), `hvm/hvm.c:638` (`nr_gsis`), `hvm/vioapic.c:715` (`nr_pins`), `arch/x86/irq.c:1662` (`max_nr_guests`), `common/sched/core.c:3246` (`sr->granularity - 1`), and `hvm/emulate.c:3073,3086` (constants `235` and `64`). None takes an unbounded or guest-controlled `nr`.
- `xen/include/xen/xvmalloc.h:25-39,79-95`: Checked `DIM_MUL1`, `DIM_MUL2` (`__builtin_umull_overflow(n1, n2, &res_) ? ULONG_MAX : res_`), `_xvmalloc_array`, and `_xvzalloc_array`. Negative signed arguments convert to large `unsigned long` values rejected by `num > UINT_MAX / size` (unless paired with `0`, yielding `0` / `ZERO_BLOCK_PTR`). Audited callers of `xvmalloc_array` (`hvm/emulate.c:2057,2169` bounded to `<= PAGE_SIZE` by `hvmemul_linear_to_phys`; `memory.c:1913` vNUMA) and `xvzalloc_array` (all boot/hardware/dom0 counts). Noted for cross-file context that `vzalloc()` in `xen/common/vmap.c:327` (outside this chunk) uses `int i` in its zeroing loop, which would stop early above `INT_MAX` (2 GiB) while `_xvzalloc_array` caps at `UINT_MAX`, but no caller passes a guest-controlled or `> 2 GiB` count.
- `xen/include/xen/vmap.h:132-137`: Checked `addr & PAGE_MASK` masking in `iounmap()` against `ioremap()` (`xen/arch/x86/mm.c:6236-6257`) and `vunmap()`/`vm_free()` (`xen/common/vmap.c:164-209,263-274`).
- Leads produced: none.

## b. Guest-controlled array indices without array_index_nospec() or evaluate_nospec()
- `xen/include/xen/spinlock.h:241-362`: Checked every lock and trylock primitive against `CONFIG_SPECULATIVE_HARDEN_LOCK=y` in `r44/xen/.config` and `xen/include/xen/nospec.h:74-88` / `xen/arch/x86/include/asm/nospec.h:65-89`. Every acquire wrapper (`spin_lock`, `spin_lock_cb`, `spin_lock_irq`, `spin_lock_irqsave`, `spin_lock_if`, `rspin_lock`, `rspin_lock_irqsave`, `nrspin_lock`, `nrspin_lock_irq`, `nrspin_lock_irqsave`) invokes `block_lock_speculation()`, and every trylock (`spin_trylock`, `spin_trylock_irqsave`, `rspin_trylock`, `nrspin_trylock`) wraps its return value with `lock_evaluate_nospec()`. (`opt_lock_harden` default lives in `xen/arch/x86/spec_ctrl.c`, outside this chunk.)
- `xen/include/xen/tasklet.h:43-51`: Checked `per_cpu(tasklet_work_to_do, cpu)`; every caller passes local `smp_processor_id()`, not a guest index.
- `xen/include/xen/sort.h:35-60`, `xen/include/xen/trace.h:77-85`, `xen/include/xen/unaligned.h:14-85`: Checked all pointer/array indexing; no guest-controlled index reaches any of these headers.
- Leads produced: none.

## c. Guest memory double fetch and guest handle copies
- Audited all 10 headers line by line (`sort.h`, `spinlock.h`, `suspend.h`, `tasklet.h`, `timer.h`, `trace.h`, `unaligned.h`, `vmap.h`, `xmalloc.h`, `xvmalloc.h`). None calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`, and none dereferences guest pointers directly.
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, and use-after-free
- `xen/include/xen/spinlock.h:241-362`: Checked all inline wrappers and macros against `xen/common/spinlock.c` and `xen/arch/x86/include/asm/spinlock.h`. Verified `spin_trylock_irqsave` (`282-287`) restores saved IRQ flags when trylock fails; `spin_lock_if` (`268-273`) matches `if (locking) spin_unlock(&map_pgdir_lock)` at all 11 sites in `xen/arch/x86/mm.c`; `rspin_lock`/`nrspin_lock` properly distinguish recursive vs non-recursive acquisition on `rspinlock_t`.
- `xen/include/xen/tasklet.h:43-56`: Checked lockless read in `tasklet_work_to_do(cpu)` against `xen/common/tasklet.c:47-51,113-135` and `xen/common/sched/core.c:2259` (both bits cleared only on local `cpu`, remote enqueue sets bit atomically and raises `SCHEDULE_SOFTIRQ`). Checked `tasklet_is_scheduled()` (`not-built`, guarded by `CONFIG_SHADOW_PAGING=n`).
- `xen/include/xen/timer.h:78-89`: Checked `timer_is_active()` locking contract against both callers in `r44`: `xen/common/timer.c:active_timer:291` (always called under `timer_lock_irqsave`) and `xen/arch/x86/irq.c:irq_guest_eoi_timer_fn:1231` (called under `spin_lock_irq(&desc->lock)`, which serializes `set_timer`/`stop_timer` on `action->eoi_timer`).
- `xen/include/xen/vmap.h:132-137`: Checked `iounmap()` callers (`subpage_mmio_map_page` unmaps a private loser mapping; `vpci_make_msix_hole` asserts `spin_is_locked(&pdev->vpci->lock)`; `cleanup_msix` runs during device teardown).
- `xen/include/xen/xmalloc.h:75-79` and `xen/include/xen/xvmalloc.h:73-77`: Checked `XFREE(p)` and `XVFREE(p)`; both copy `p` to a local temporary and NULL `p` before freeing, and checked all call sites in `r44/xen/` for side-effecting argument expressions (only pure `per_cpu(...)` expressions appear).
- Leads produced: none.

## e. Reference counts (pages, domains, RCU, grant map counts)
- Audited all 10 headers line by line. None acquires or releases page, domain, RCU, or grant reference counts.
- Leads produced: none.

## f. Error paths leaving state half-updated
- `xen/include/xen/spinlock.h:282-287`: `spin_trylock_irqsave()` restores `flags` via `local_irq_restore(flags)` before returning `0` on failure.
- `xen/include/xen/xmalloc.h:26-33,61-69,86-111` and `xen/include/xen/xvmalloc.h:17-23,79-95`: Overflow checks return `NULL` before invoking `_xmalloc`/`_xzalloc`/`_xrealloc`/`_xvmalloc`/`_xvzalloc`; `xmemdup`, `xmemdup_bytes`, and `xvmemdup` check allocation return non-NULL before `memcpy`.
- `xen/include/xen/trace.h:49-52`: `tb_control()` returns `-ENOSYS` without modifying `*tbc`.
- `xen/include/xen/vmap.h:132-137`: Checked `iounmap(va)` if passed a low-1 MiB directmap pointer from `ioremap()` (`xen/arch/x86/mm.c:6244`): `vm_index()` returns `0`, `vmap_size()` returns `0`, `map_pages_to_xen()` executes zero iterations (`nr_mfns == 0`), and `vm_free()` returns after `WARN_ON(va != NULL)` without modifying mappings. All existing x86 `iounmap` callers map MMIO above 1 MiB.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Audited all 10 headers. None implements hypercall continuations or guest-bounded loops.
- `xen/include/xen/sort.h:25-61`: Unpreemptible O(n log n) heapsort, called only during boot (`__init`).
- `xen/include/xen/spinlock.h:247-252`: `spin_lock_cb()` is called only from `scrub_free_pages()` in `idle_loop`, allowing progress via callback while waiting for `heap_lock`.
- Leads produced: none.

## h. ASSERT()-only checks and guest-reachable BUG()/BUG_ON()/domain_crash()/panic()
- Audited all 10 headers for `ASSERT`, `BUG`, `BUG_ON`, `BUILD_BUG_ON`, `domain_crash`, and `panic`.
- `xen/include/xen/timer.h:87`: `ASSERT(timer->status <= TIMER_STATUS_in_list)` is compiled out under `CONFIG_DEBUG=n`; `status` is an internal hypervisor state (`uint8_t`, set only to values 1..4 in `xen/common/timer.c`) and cannot be set by a guest.
- `xen/include/xen/spinlock.h:262,336` and `xen/include/xen/trace.h:82`: Only compile-time `BUILD_BUG_ON()` checks.
- `xen/include/xen/spinlock.h:218`: `SPINLOCK_MAX_RECURSE` (15) is enforced only via `ASSERT()` in `xen/common/spinlock.c:504,522` (outside this chunk), but checked all `rspin_lock` callers and confirmed no guest can drive unbounded recursion.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` exists in any of the 10 headers.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- None of the 10 headers copies data to a guest.
- Checked zero-initialization semantics of `_xzalloc_array` (`xmalloc.h:95-102`) and `_xvzalloc_array` (`xvmalloc.h:88-95`), and verified guest-facing callers of non-zeroing `_xmalloc_array` / `_xvmalloc_array` (`memory.c:1913-1915`, `mm.c:4726,4786`, `hvm/emulate.c:2057,2169`) initialize buffers before copying to guests.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM and PVH differences; other vCPUs
- `CONFIG_PV32` is not set in `r44/xen/.config`; none of the 10 headers contains compat translation code.
- Checked architecture/mode conditionals: `suspend.h:6-10` uses the x86 empty fallback because x86 has no `<asm/suspend.h>`; `vmap.h:145` and `xvmalloc.h:53` use the `CONFIG_HAS_VMAP=y` branch (selected by `xen/arch/x86/Kconfig:34`); `trace.h:43-64` uses the `#else` stub branch (`CONFIG_TRACEBUFFER=n`); `tasklet.h:53-56` is unused because `CONFIG_SHADOW_PAGING=n`.
- Cross-vCPU visibility checked across `spinlock.h` (FIFO ticket locks with memory and speculation barriers), `tasklet.h` (local per-CPU status mask), and `timer.h` (caller-locked status predicate).
- Leads produced: none.

## k. XSM checks on privileged operations reachable by stub domains or driver domains
- None of the 10 headers defines hypercalls or XSM hooks directly.
- Checked upstream XSM gates for every dom0-only path reaching functions in this chunk under Qubes defaults (`CONFIG_XSM=n`, `xen/include/xsm/dummy.h`):
  - `nrspin_lock_irq` -> `read_console_ring` -> `do_sysctl(XEN_SYSCTL_readconsole)` -> `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`, `dummy.h:177`).
  - `tb_control` -> `do_sysctl(XEN_SYSCTL_tbuf_op)` -> `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`, `dummy.h:177`).
  - `arch_domain_resume` -> `domain_resume` -> `do_domctl(XEN_DOMCTL_resumedomain / soft_reset)` -> `xsm_domctl(XSM_PRIV, d, op)` (`dummy.h:151`).
  - `get_unaligned_be32`/`put_unaligned_be32`/`put_unaligned_be64` -> `sha2_256` -> `microcode/amd.c:144` -> `do_platform_op(XENPF_microcode_update*)` -> `xsm_platform_op(XSM_PRIV)` (`dummy.h:606`).
- Leads produced: none.

## l. Chunk XSA history re-check
- `XSA-114` (`2a549b9c8aa4`, `xen/include/xen/spinlock.h`): Write-biased rwlocks to prevent reader starvation. Rwlock primitives were subsequently moved out of `spinlock.h` to `xen/include/xen/rwlock.h`; the ticket spinlocks remaining in `spinlock.h` are FIFO-ordered and non-starving.
- `XSA-453` (`03cf7ca23e0e`, `xen/include/xen/spinlock.h`): Speculative lock bypass (GhostRace) mitigation adding `spin_lock_if()` and `block_lock_speculation()` / `lock_evaluate_nospec()`. Verified every lock acquire and trylock primitive in `spinlock.h:241-362` carries `block_lock_speculation()` or `lock_evaluate_nospec()`; `spin_barrier`/`rspin_barrier` delegate to `spin_barrier_common` which executes `smp_mb()` (`lock addl $0, -4(%rsp)` at `xen/arch/x86/include/asm/system.h:210`).
- `XSA-273` (`06e8b622d3f3`, `xen/include/xen/tasklet.h`): Added `tasklet_is_scheduled()` (`53-56`) for `pv_l1tf_check_pte()` in `xen/arch/x86/include/asm/shadow.h:206`. Verified that under Qubes defaults (`CONFIG_SHADOW_PAGING=n`), `pv_l1tf_check_pte()` takes the `#else` branch (`shadow.h:208-213`) and calls `domain_crash(d)` directly, so `tasklet_is_scheduled()` is not compiled (`built=no`).
- Leads produced: none.
