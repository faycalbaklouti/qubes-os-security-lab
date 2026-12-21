# Bug-Class Checklist — Chunk X44-0020 (`xen/common/sched/compat.c:1-56`, tree `r44`)

## Scope and Reachability Check (`scope.tsv` vs Code)

- `scope.tsv` lists `xen/common/sched/compat.c` as class `G` with the generic G01 hypercall-handler reachability note (`hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers`).
- Checked against `r44` (`xen/.config`, `xen/include/hypercall-defs.c:121,134,247,267`, `xen/arch/x86/hvm/hypercall.c:105-218`, `xen/arch/x86/pv/hypercall.c:52-112`):
  - Class `G` matches the code: both `compat_poll` (via `compat_sched_op`) and `compat_set_timer_op` are compiled (`CONFIG_COMPAT=y`, `CONFIG_HVM=y`) and reachable by any HVM or PVH qube kernel running in non-64-bit mode (`X86_MODE_32BIT`, `X86_MODE_16BIT`, `X86_MODE_REAL`) via `hvm_hypercall()` -> `call_handlers_hvm32()` or `compat_multicall()` -> `hvm_do_multicall_call()` -> `call_handlers_hvm32()`.
  - Corrections to the generic `scope.tsv` note: PV64 stub domains do **not** reach `xen/common/sched/compat.c` under Qubes defaults because `CONFIG_PV32` is unset (`xen/.config`), so `pv_hypercall` / `pv_do_multicall_call` dispatch exclusively through `call_handlers_pv64` (`do_sched_op` / `do_set_timer_op`). In addition, `compat_set_timer_op` is dispatched via `__HYPERVISOR_set_timer_op` (15), which is omitted from the generic G01 reachability string.

## Per-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `compat_poll` (`xen/common/sched/compat.c:24-34`) and its callee `do_poll` (`xen/common/sched/core.c:1449-1521`):
  - `compat->nr_ports` (`unsigned int`) is copied unchanged by `XLAT_sched_poll(&native, compat)` and bounded by `if ( sched_poll->nr_ports > 128 ) return -EINVAL;` at `core.c:1458` (`128 * sizeof(evtchn_port_t) = 512`, no multiplication overflow).
  - `compat->ports` (`compat_ptr_t`, 32-bit `uint32_t`) is zero-extended to a 64-bit native handle via `guest_from_compat_handle()` (`compat.c:29`, `xen/include/xen/compat.h:44-46`) with no check that `(uint64_t)compat->ports.c + (uint64_t)compat->nr_ports * sizeof(evtchn_port_t) <= (1ULL << 32)`. Subsequent 64-bit offset arithmetic in `__copy_from_guest_offset()` (`core.c:1493`, `xen/include/xen/guest_access.h:148-155`) and `__hvm_copy()` (`xen/arch/x86/hvm/hvm.c:3401`) passes linear addresses `>= 0x100000000UL` to `guest_walk_tables_3_levels()`, where `guest_l3_table_offset(va)` (`xen/arch/x86/include/asm/guest_pt.h:174`) masks with `L3_PAGETABLE_ENTRIES - 1` (`511`) instead of `GUEST_L3_PAGETABLE_ENTRIES - 1` (`3`), indexing past the 4-entry PAE PDPT.
- Checked `compat_set_timer_op` (`xen/common/sched/compat.c:41-44`):
  - `((uint64_t)hi << 32) | lo` casts `uint32_t hi` to `uint64_t` before shifting by 32 (no shift UB) and ORs zero-extended `uint32_t lo`. `do_set_timer_op` (`core.c:2044-2078`) handles `0`, negative `s_time_t`, and `offset >= 2^50 ns`.
- Checked macro instantiation of `compat_sched_op` (`compat.c:7-22,36-39` -> `core.c:1907-2039`):
  - `CHECK_sched_pin_override`, `CHECK_sched_shutdown`, `CHECK_sched_remote_shutdown` enforce matching 32-bit/64-bit sizes and offsets at build time; `struct sched_watchdog` uses fixed-width `uint32_t` fields (`xen/include/public/sched.h:139-142`).
  - All `ret_t` (`int`) return paths in `compat_poll` (`0`, `-EINVAL`, `-EFAULT`), `compat_set_timer_op` (`0`), and `compat_sched_op` fit in `int` without truncation.
- Leads produced: `X44-0020-01`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `compat_poll` (`compat.c:24-34`) and `compat_set_timer_op` (`compat.c:41-44`): neither function performs direct array indexing itself.
- Traced downstream array indexing reached from `compat_poll`:
  - `do_poll` (`core.c:1490-1503`) indexes guest memory linearly via `i < sched_poll->nr_ports` (bounded to 128) and passes `port` to `evtchn_port_poll()` (`xen/include/xen/event.h:290-307`), which checks `port_is_valid(d, port)` (using `array_index_nospec` in `evtchn_from_port`).
  - `guest_walk_tables_3_levels()` (`xen/arch/x86/mm/guest_walk.c:225`) indexes `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` where the index is architecturally out of bounds (non-speculative OOB read, not merely speculative).
- Leads produced: `X44-0020-01` (non-speculative OOB index in downstream PAE walker; no speculative-only lead in `compat.c`).

### c. Guest memory read twice (double fetch), unchecked handles, `copy_from_guest` / `__copy_*` / `guest_handle_okay`
- Checked `compat_poll` (`compat.c:24-34`):
  - `compat` points to a private stack copy `struct compat_sched_poll sched_poll` populated once by `copy_from_guest(&sched_poll, arg, 1)` in `compat_sched_op` (`core.c:1966`), so `struct compat_sched_poll` is not double-fetched.
  - `compat->ports` is converted via `guest_from_compat_handle()` (`compat.c:29`) without `compat_handle_okay()` or a 4 GiB upper-bound check; `do_poll` (`core.c:1461`) calls `guest_handle_okay()`, which short-circuits to `true` for `paging_mode_external(current->domain)` (`xen/arch/x86/include/asm/guest_access.h:41-43`) before invoking `__copy_from_guest_offset(&port, sched_poll->ports, i, 1)` (`core.c:1493`), allowing 64-bit linear addresses `>= 0x100000000UL` to reach `copy_from_user_hvm()` -> `hvm_copy_from_guest_linear()`.
  - Checked `is_compat_arg_xlat_range(from, len)` in `copy_from_user_hvm()` (`xen/arch/x86/hvm/hvm.c:3486`, `xen/arch/x86/include/asm/x86_64/uaccess.h:12-24`): `COMPAT_ARG_XLAT_VIRT_BASE` lies in high canonical Xen address space (`PERDOMAIN_ALT_VIRT_START`), unreachable from zero-extended 32-bit handles (`<= 0x1000001fb`).
- Checked `compat_set_timer_op` (`compat.c:41-44`): takes two scalar `uint32_t` registers and performs no guest memory accesses.
- Leads produced: `X44-0020-01`.

### d. Locking, RCU, teardown races, use-after-free
- Checked `compat_poll` (`compat.c:24-34`) and `compat_set_timer_op` (`compat.c:41-44`): neither acquires or drops locks directly.
- Checked callees `do_poll` (`core.c:1464-1520`), `evtchn_port_poll` (`event.h:290-307`), and `do_set_timer_op` (`core.c:2044-2078`): `do_poll` operates on `current` (`v->poll_evtchn`, `d->poll_mask`, `_VPF_blocked`, `v->poll_timer`) with atomic bitops and `evtchn_read_lock`/`unlock`; `do_set_timer_op` operates on `current->singleshot_timer` under `timer_lock_irqsave` inside `stop_timer`/`migrate_timer`/`set_timer`. No locking or teardown defect found in this chunk.
- Leads produced: none.

### e. Reference counts
- Checked `compat_poll` (`compat.c:24-34`) and `compat_set_timer_op` (`compat.c:41-44`): neither takes or releases page, domain, or grant references.
- Checked `compat_sched_op` (`core.c:1974-1995`, instantiated via `compat.c:39`): `SCHEDOP_remote_shutdown` balances `rcu_lock_domain_by_id()` with `rcu_unlock_domain(d)` on all non-NULL paths.
- Checked `__hvm_copy` / `hvm_translate_get_page` (`hvm.c:3293-3405`) and `hap_p2m_ga_to_gfn_3_levels` (`hap/guest_walk.c:49-95`): page references (`top_page`, `page`) are balanced on normal and error paths.
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked `compat_poll` (`compat.c:24-34`): populates stack-local `struct sched_poll native` only; all state mutations happen inside `do_poll`, whose `out:` label (`core.c:1516-1520`) resets `v->poll_evtchn = 0`, clears `d->poll_mask`, and clears `_VPF_blocked` before returning `-EFAULT` or `-EINVAL`.
- Checked `compat_set_timer_op` (`compat.c:41-44`): no error path; delegates directly to `do_set_timer_op`, which returns `0` on every branch.
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked `compat_poll` (`compat.c:24-34`) and `compat_set_timer_op` (`compat.c:41-44`): neither creates continuations. `do_poll` bounds loop iterations to `nr_ports <= 128` (`core.c:1458`). `do_set_timer_op` is O(1) (plus bounded timer heap update).
- Checked `compat_sched_op` (`core.c:1907-2039` via `compat.c:39`): no continuations created; `SCHEDOP_block`/`SCHEDOP_yield`/`SCHEDOP_poll` raise `SCHEDULE_SOFTIRQ`.
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Checked `compat.c:1-56`: contains no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` calls.
- Checked downstream paths from `compat_poll` and `compat_set_timer_op`:
  - `do_poll` and `do_set_timer_op` contain no guest-triggerable `BUG`/`ASSERT`/`domain_crash`.
  - Via `compat_poll` -> `do_poll` -> `guest_walk_tables_3_levels`, an unmapped `top_mfn + 1` in Xen's direct map triggers a fatal supervisor `#PF` (host panic) at `xen/arch/x86/mm/guest_walk.c:225`.
- Leads produced: `X44-0020-01`.

### i. Uninitialised data copied to a guest
- Checked `compat_poll` (`compat.c:24-34`): stack-local `struct sched_poll native` has 4 bytes of alignment padding between `nr_ports` and `timeout`, and all three members (`ports`, `nr_ports`, `timeout`) are initialized by `XLAT_sched_poll(&native, compat)`. `native` is passed as `const struct sched_poll *` to `do_poll` and never copied back to guest memory.
- Checked `compat_set_timer_op` (`compat.c:41-44`): returns integer `0` only; copies nothing to guest memory.
- Leads produced: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- Checked `compat.c:1-56` and `xen/include/public/sched.h`, `xen/include/xlat.lst:181-184`, `xen/tools/compat-build-header.py`, `xen/tools/compat-xlat-header.py`:
  - `struct compat_sched_poll` layout (16 bytes: `ports` at 0, `nr_ports` at 4, `timeout` at 8) matches 32-bit x86 guest ABI in both `-m32` and `-m64`.
  - `CHECK_sched_pin_override`, `CHECK_sched_shutdown`, `CHECK_sched_remote_shutdown` (`compat.c:12-22`) match `xlat.lst:181,183,184`. `struct sched_watchdog` (`uint32_t id, timeout`) has identical 8-byte layout on 32-bit and 64-bit ABIs.
  - Key PV vs HVM/PVH difference: on HVM/PVH guests, `paging_mode_external(d)` bypasses `guest_handle_okay()` (`core.c:1461`), and `hvm_hypercall()` invokes `call_handlers_hvm32()` -> `compat_sched_op()` -> `compat_poll()` when the vCPU is in 32-bit PAE mode (`hvm_guest_x86_mode(curr) == X86_MODE_32BIT`). Because `compat_poll` converts 32-bit `compat->ports` to a 64-bit `XEN_GUEST_HANDLE` with no 4 GiB boundary check and `do_poll` / `__copy_from_guest_offset` / `__hvm_copy` advance the linear address in 64 bits across `0x100000000UL`, the HVM/PVH 32-bit PAE path hits the missing 2-bit mask in `guest_l3_table_offset()` (`guest_pt.h:174`), reading past `top_mfn`.
  - Checked `compat_set_timer_op` (`compat.c:41-44`): `lo` and `hi` register order matches `hypercall-defs.c:134` (`set_timer_op(uint32_t lo, uint32_t hi)`), where `EBX = lo` and `ECX = hi`.
- Leads produced: `X44-0020-01`.

### k. XSM checks
- Checked `compat_poll` (`compat.c:24-34`) and `compat_set_timer_op` (`compat.c:41-44`): both operate strictly on `current` (`SCHEDOP_poll` and `set_timer_op` are self-vCPU operations available to every domain by design; no XSM hook is expected).
- Checked `compat_sched_op` (`core.c:1907-2039` via `compat.c:39`): `SCHEDOP_remote_shutdown` enforces `xsm_schedop_shutdown(XSM_DM_PRIV, current->domain, d)` (`core.c:1988`); `SCHEDOP_pin_override` enforces `is_hardware_domain(current->domain)` (`core.c:2016`) before `copy_from_guest`.
- Leads produced: none.

### l. Chunk XSA history
- Checked `xsa-history.tsv`:
  - `xen/common/sched/compat.c`: no historical XSAs (`-`).
  - Related files: `xen/common/sched/core.c` (`XSA-9, XSA-221, XSA-342, XSA-343, XSA-453, XSA-492, XSA-499`), `xen/arch/x86/include/asm/guest_pt.h` (`XSA-173`), `xen/arch/x86/mm/guest_walk.c` (`XSA-173, XSA-176`), `xen/arch/x86/mm/hap/guest_walk.c` (`XSA-173`).
  - Checked `compat_set_timer_op` history in upstream Xen (`ae6d4fd8767`, `xen/sched: Fix UB shift in compat_set_timer_op()`): the `((uint64_t)hi << 32) | lo` fix is present and complete in `r44` (`compat.c:43`).
  - Checked PAE `guest_walk_tables_3_levels` / `guest_l3_table_offset`: XSA-173 / XSA-176 did not fix `guest_l3_table_offset(a)` using `l3_table_offset(a)` (mask `511`) instead of `GUEST_L3_PAGETABLE_ENTRIES - 1` (`3`) when a 32-bit PAE guest supplies an address crossing `0x100000000UL` via `compat_poll`.
- Leads produced: `X44-0020-01`.
