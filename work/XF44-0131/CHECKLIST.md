# Bug-Class Checklist: X44-0131 (`xen/common/mem_access.c:1-129`, tree `r44`)

## Scope and Reachability Check (`scope.tsv`)

- `scope.tsv` lists `xen/common/mem_access.c` as class `G` with reachability note: *"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"*.
- Against the `r44` source:
  - `xen/common/mem_access.c` is built under `CONFIG_VM_EVENT=y` (`xen/common/Kconfig:179-182`, `default X86`, verified in `meta/r44/build/built-files.tsv` -> `common/mem_access.o`, 1 built function `mem_access_memop` at lines 31-120).
  - `__HYPERVISOR_memory_op` (`XENMEM_access_op = 21`) dispatches to `mem_access_memop()` from `do_memory_op()` (`xen/common/memory.c:1810-1812`) for PV64 stub domains, HVM/PVH 64-bit guests (`xen/arch/x86/hvm/hypercall.c:22-37`), and HVM/PVH 32-bit compat guests (`xen/common/compat/memory.c:338-352`).
  - `scope.tsv`'s note *"XENMEM_access_op only from the stub domain on its target"* is inaccurate in both directions:
    1. Lines 31-52 (`copy_from_guest`, `rcu_lock_live_remote_domain_by_id`, `p2m_mem_access_sanity_check`, `xsm_mem_access`) execute for **any** unprivileged guest (PVH AppVM, HVM qube, driver domain, or stub domain), not only a stub domain on its target.
    2. Lines 54-56 (`vm_event_check_ring(d->vm_event_monitor)`) execute for a stub domain targeting its HVM domain (`xsm_mem_access(XSM_DM_PRIV, d)` passes when `current->domain->target == d`) and for dom0.
    3. Lines 58-115 (`XENMEM_access_op_set_access`, `XENMEM_access_op_set_access_multi`, `XENMEM_access_op_get_access`) require `vm_event_check_ring(d->vm_event_monitor)` to be true (`mem_access.c:55`). Enabling `d->vm_event_monitor` requires `XEN_DOMCTL_vm_event_op` (`XEN_DOMCTL_VM_EVENT_OP_MONITOR` / `XEN_VM_EVENT_ENABLE`), which is gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`, `xen/include/xsm/dummy.h:151-174`) — dom0 only — and is never enabled by Qubes OS under defaults (`qubes-core-admin`, `qubes-core-libvirt`, `qubes-vmm-xen-stubdom-linux`). Thus lines 58-115 are not reached even by a stub domain under Qubes defaults unless dom0 enables VM event monitoring.
  - Class `G` remains appropriate because lines 39-52 are reached by all unprivileged guests and line 55 is reached by stub domains.

## Per-Class Review

### (a) Sizes, counts, and indices from a guest
- Checked `start_iter = cmd & ~MEMOP_CMD_MASK` (`mem_access.c:34`): `MEMOP_CMD_MASK` is `0x3f` (`xen/include/xen/hypercall.h:51-52`), so `start_iter` is an `unsigned long` multiple of 64.
- Checked `XENMEM_access_op_set_access` (`mem_access.c:61-77`):
  - `mao.pfn` (`uint64_t`) and `mao.nr` (`uint32_t`): when `mao.pfn != ~0ULL`, lines 63-66 check `mao.nr < start_iter`, `(mao.pfn + mao.nr - 1) < mao.pfn`, and `(mao.pfn + mao.nr - 1) > domain_get_maximum_gpfn(d)`.
  - Checked `mao.nr == 0`: if `mao.pfn > 0`, `mao.pfn - 1 < mao.pfn` rejects with `-EINVAL`; if `mao.pfn == 0`, `0ULL + 0U - 1 == ~0ULL` exceeds `domain_get_maximum_gpfn(d)` (`p2m->max_mapped_pfn`, bounded by hardware/EPT guest physical address width `< ~0UL`) and rejects with `-EINVAL`.
  - Checked `mao.pfn + mao.nr - 1` 64-bit wraparound: caught by `(mao.pfn + mao.nr - 1) < mao.pfn`.
  - Checked `start_iter > UINT32_MAX` on 64-bit: for `mao.pfn != ~0ULL`, `mao.nr < start_iter` promotes `mao.nr` (`uint32_t`) to `unsigned long`, rejecting with `-EINVAL`; for `mao.pfn == ~0ULL`, `p2m_set_mem_access()` (`xen/arch/x86/mm/mem_access.c:329-333`) sets `p2m->default_access` and returns 0 without using `start_iter` or `mao.nr`.
  - Checked `mao.nr == start_iter`: `p2m_set_mem_access()` loop condition `nr > start` (`xen/arch/x86/mm/mem_access.c:339`) executes 0 iterations and returns 0.
- Checked `XENMEM_access_op_set_access_multi` (`mem_access.c:79-88`):
  - `start_iter` (`unsigned long`) is passed to `uint32_t start` in `p2m_set_mem_access_multi()` without checking `start_iter <= UINT32_MAX`, silently truncating bits 32..63 of guest-supplied `cmd`. If truncated `start >= mao.nr`, the `while (start < nr)` loop (`xen/arch/x86/mm/mem_access.c:385`) exits immediately returning 0.
  - Unlike `set_access` (line 66) and `get_access` (line 99), `set_access_multi` does not bound per-element `gfn_l` against `domain_get_maximum_gpfn(d)`. In `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:824`), `((u64)gfn >> ((ept->wl + 1) * EPT_TABLE_ORDER))` rejects GFNs at or above `2^36` (4-level EPT) with `-EINVAL`; unmapped GFNs below that limit cause `ept_next_level()` to allocate EPT intermediate tables only from `d`'s own HAP pool (`hap_alloc_p2m_page()`), returning `-ENOMEM` when exhausted without updating `p2m->max_mapped_pfn` (`p2m-ept.c:963`).
- Checked `XENMEM_access_op_get_access` (`mem_access.c:90-110`):
  - Line 95 rejects any non-zero `start_iter` with `-ENOSYS`.
  - Line 99 rejects `mao.pfn > domain_get_maximum_gpfn(d) && mao.pfn != ~0ULL` with `-EINVAL`.
  - `mao.access = access` (line 106): `xenmem_access_t` values returned by `_p2m_get_mem_access()` (`0..10`) fit in `uint8_t`.
- Checked return type narrowing (`int mem_access_memop` vs `long rc`, lines 31, 35, 119): positive `rc` values from `p2m_set_mem_access()` / `p2m_set_mem_access_multi()` (`uint32_t start`, up to `0xffffffc0`) remain positive in 64-bit `long rc`, enter `if ( rc > 0 )`, and are replaced by `hypercall_create_continuation()` returning `__HYPERVISOR_memory_op` (`12`). Negative values are standard `-Exxx` errno codes.
- Leads produced: none.

### (b) Guest-controlled array indices without nospec barriers
- Checked all lines of `xen/common/mem_access.c:1-129`: `mem_access_memop()` performs no array indexing itself.
- Checked callees receiving guest values from `mem_access_memop()`:
  - `mao.access` -> `xenmem_access_to_p2m_access()` (`xen/arch/x86/mm/p2m.c:2243-2245`) uses `array_index_nospec(xaccess, ARRAY_SIZE(memaccess))`.
  - `altp2m_idx` is hardcoded to `0` (`mem_access.c:70, 81, 102`).
  - `xsm_default_action(XSM_DM_PRIV, current->domain, d)` (`xen/include/xsm/dummy.h:94`) uses `evaluate_nospec(src->target == target)`.
- Leads produced: none.

### (c) Guest memory access (double fetch, `__copy_*`, `guest_handle_okay`)
- Line 39: `copy_from_guest(&mao, arg, 1)` copies the entire `xen_mem_access_op_t` once into stack-local `mao`; all subsequent reads use `mao` (no double fetch of the outer struct).
- Line 80: `mao.pfn_list` and `mao.access_list` are passed into `p2m_set_mem_access_multi()` (`xen/arch/x86/mm/mem_access.c:391-392`), which copies each entry once via `copy_from_guest_offset()` (checked copy, not `__copy_*`) into local `gfn_l` and `access`.
- Line 107: `__copy_field_to_guest(arg, &mao, access)` uses the unchecked `__copy_*` form without an explicit `guest_handle_okay()` call. Verified against `copy_from_guest(&mao, arg, 1)` at line 39:
  - For PV64 callers, `copy_from_guest_pv()` (`xen/arch/x86/lib/copy-guest.c:135`) calls `access_ok(arg.p, sizeof(mao))` (`xen/arch/x86/include/asm/x86_64/uaccess.h:47-52`), and any non-canonical or wrap-around fault across `sizeof(mao)` fails line 39 with `-EFAULT`. Because `offsetof(xen_mem_access_op_t, access) + sizeof(mao.access)` (`1 + 1 = 2`) lies within `[0, sizeof(mao))`, the target byte was already checked by line 39.
  - For HVM/PVH callers, `__raw_copy_to_guest` calls `copy_to_user_hvm()` (`xen/arch/x86/hvm/hvm.c:3453`), which performs full linear translation (or bounds-checked `is_compat_arg_xlat_range()` when `current->hcall_compat`).
- Leads produced: none.

### (d) Locking, RCU, teardown races, and use-after-free
- Line 42: `rcu_lock_live_remote_domain_by_id(mao.domid, &d)` acquires `rcu_read_lock(&d->rcu_lock)` and verifies `!d->is_dying` once (`xen/common/domain.c:1292-1305`). Every return path after line 44 jumps to `out:` (line 117) and calls `rcu_unlock_domain(d)` (line 118).
- Checked `mem_access.c:55`: `if ( unlikely(!vm_event_check_ring(d->vm_event_monitor)) ) goto out;`
  - `mem_access_memop()` does not hold `domctl_lock`, `d->domain_lock`, or `ved->lock`; it holds only `rcu_read_lock(&d->rcu_lock)`.
  - `vm_event_disable(d, &d->vm_event_monitor)` (`xen/common/vm_event.c:184-224`), called from both `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_DISABLE`, `xen/common/vm_event.c:714`) and `domain_kill(d)` -> `vm_event_cleanup(d)` (`xen/common/domain.c:1346`, `xen/common/vm_event.c:584`), calls `xfree(ved)` immediately at `vm_event.c:220` (not RCU-deferred) and *before* `*p_ved = NULL` at `vm_event.c:221`.
  - `domain_pause(d)` (called in `XEN_VM_EVENT_DISABLE` and `domain_kill`) pauses only `d`'s vCPUs, not `d`'s stub domain (`S->target == d`), which passes `xsm_mem_access(XSM_DM_PRIV, d)` at line 50.
  - Consequently, `mem_access_memop()` line 55 can read `d->vm_event_monitor` and dereference `ved->ring_page` in `vm_event_check_ring()` (`xen/common/vm_event.c:515`) after `xfree(ved)`, and even if line 55 observes a non-NULL ring, `vm_event_disable()` can tear down the ring concurrently while lines 69/80/102 continue running (TOCTOU).
- Checked P2M teardown concurrency (`domain_kill` -> `domain_relinquish_resources` -> `paging_teardown` -> `hap_teardown` -> `p2m_teardown(hostp2m, false, ...)`): `p2m_teardown()` (`xen/arch/x86/mm/p2m-basic.c:160-192`) acquires `p2m_lock(p2m)` and retains the root P2M page (`remove_root = false`) until `p2m_final_teardown()` runs in `complete_domain_destroy()` after an RCU grace period.
- Leads produced: `X44-0131-02`.

### (e) Reference counts
- Checked `rcu_lock_live_remote_domain_by_id(mao.domid, &d)` (line 42) and `rcu_unlock_domain(d)` (line 118):
  - Line 40 returns before acquiring any lock or refcount.
  - Line 43-44 returns if `rcu_lock_live_remote_domain_by_id()` failed (which itself unlocks on `*d == current->domain` and `(*d)->is_dying`, `xen/common/domain.c:1285, 1300`).
  - Lines 48, 52, 56 jump to `out:`; all `switch (mao.op)` cases (`lines 61-115`) `break` to `out:` (including continuation paths at lines 74-76 and 85-87), where `rcu_unlock_domain(d)` runs once.
- No `get_domain`, `get_page`, or grant refcounts are acquired in `xen/common/mem_access.c`.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- Lines 39-56 perform no state mutations before error returns.
- Lines 69-70 (`p2m_set_mem_access`) and 80-81 (`p2m_set_mem_access_multi`): if an error occurs mid-loop (e.g. `-EFAULT` or `-EINVAL` at index `i > 0` in `p2m_set_mem_access_multi`, or `-ENOMEM` in `ept_set_entry`), earlier P2M entries updated before the error remain modified; P2M locks are always released (`xen/arch/x86/mm/mem_access.c:354-356, 417-419`), and `mem_access_memop()` returns the negative error code after `rcu_unlock_domain(d)`.
- Line 107 (`XENMEM_access_op_get_access`): read-only operation; `-EFAULT` on `__copy_field_to_guest` leaves no Xen state modified.
- Leads produced: none.

### (g) Hypercall continuations and preemption
- Checked continuation encoding at lines 34, 71-76, 82-87:
  - `start_iter = cmd & ~MEMOP_CMD_MASK` (`MEMOP_CMD_MASK = 0x3f`).
  - `p2m_set_mem_access()` (`xen/arch/x86/mm/mem_access.c:347-351`) and `p2m_set_mem_access_multi()` (`410-414`) check `!(start & mask) && hypercall_preempt_check()` every 64 iterations (`mask = 0x3f`) and return `rc = start` (guaranteed multiple of 64, strictly increasing: `start` increments before the check and `nr > start`).
  - `mem_access_memop()` checks `if ( rc > 0 )`, asserts `!(rc & MEMOP_CMD_MASK)`, and invokes `hypercall_create_continuation(__HYPERVISOR_memory_op, "lh", XENMEM_access_op | rc, arg)`.
  - Format `"lh"` matches `do_memory_op(unsigned long cmd, XEN_GUEST_HANDLE_PARAM(void) arg)`. `XENMEM_access_op` (`21 = 0x15`) fits in `MEMOP_CMD_MASK` (`0x3f`) and does not collide with `rc` (bits 6..31).
  - Guest supplying arbitrary high bits in `cmd` on initial call: `start_iter` skips ahead in `[0, mao.nr)` (for `set_access`, `mao.nr < start_iter` returns `-EINVAL`; for `set_access_multi`, `start >= mao.nr` executes 0 iterations; for `get_access`, `start_iter != 0` returns `-ENOSYS`). Forward progress is preserved and work per preemption check is bounded to 64 pages.
- Leads produced: none.

### (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked lines 73 and 84: `ASSERT(!(rc & MEMOP_CMD_MASK));` (compiled out in Qubes release builds where `CONFIG_DEBUG` is not set). Even in debug builds, `p2m_set_mem_access()` and `p2m_set_mem_access_multi()` only return positive `rc = start` when `!(start & mask)` with `mask == MEMOP_CMD_MASK`, so the assertion always holds.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls exist in `xen/common/mem_access.c`.
- Leads produced: none.

### (i) Uninitialized data copied to a guest
- Only one copy-to-guest site exists in the chunk: line 107, `__copy_field_to_guest(arg, &mao, access)`.
- `mao.access` is a single `uint8_t` field assigned from `access` at line 106 only when `p2m_get_mem_access()` returned `0` (in which case `_p2m_get_mem_access()` initialized `*access` at `xen/arch/x86/mm/mem_access.c:55` or `69`).
- No struct padding or adjacent fields of `mao` are copied back.
- Leads produced: none.

### (j) 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked `xen/common/compat/memory.c:338-352, 481-501, 606-607` (outside this chunk, caller of `do_memory_op` -> `mem_access_memop` for 32-bit HVM/PVH guests; `CONFIG_PV32` is not set in Qubes):
  - Input translation copies `cmp.mao` into `nat.mao` (`COMPAT_ARG_XLAT_VIRT_BASE`), converting `pfn_list` and `access_list` via `guest_from_compat_handle()`.
  - On preemption, `hypercall_xlat_continuation(&cmd, 2, 0x02, nat.hnd, arg)` restores the guest's 32-bit `arg` handle while keeping `cmd = XENMEM_access_op | rc` (fits in 32 bits since `rc` is `uint32_t`).
  - Observation outside this chunk (`xen/common/compat/memory.c:606-607`): on completion of `XENMEM_access_op_get_access`, `mem_access_memop()` writes `mao.access` to `nat.mao->access` (in `COMPAT_ARG_XLAT_VIRT_BASE`), and `compat_memory_op()`'s post-call `case XENMEM_access_op: break;` never copies `nat.mao->access` back to `cmp.mao` / guest `arg`. (Functional bug in `compat/memory.c`, not in `xen/common/mem_access.c`; Qubes stubdoms are PV64 and do not use `compat_memory_op`.)
- Checked PV vs HVM/PVH differences in `mem_access_memop()`:
  - `p2m_mem_access_sanity_check(d)` (`xen/arch/x86/mm/mem_access.c:468-471`) returns `is_hvm_domain(d) && cpu_has_vmx && hap_enabled(d)`, causing PV targets (dom0, PV64 stubdoms) to return `-EINVAL` at line 47 before `xsm_mem_access()` at line 50, while HVM/PVH targets on Intel VMX reach line 50 (`-EPERM`).
- Checked other vCPUs: `domain_pause(d)` in `vm_event_disable` / `domain_kill` does not pause vCPUs of `d`'s stub domain calling `mem_access_memop()` concurrently (see class (d), `X44-0131-02`).
- Leads produced: `X44-0131-01`, `X44-0131-02`.

### (k) XSM checks and privilege boundaries
- Checked `mem_access.c:42-52`:
  - `rcu_lock_live_remote_domain_by_id(mao.domid, &d)` (line 42) and `p2m_mem_access_sanity_check(d)` (line 47) execute **before** `xsm_mem_access(XSM_DM_PRIV, d)` (line 50).
  - Under Qubes defaults (`CONFIG_XSM` unset), `xsm_mem_access(XSM_DM_PRIV, d)` (`xen/include/xsm/dummy.h:583-587, 93-100`) permits only dom0 (`is_control_domain`) and `d`'s stub domain (`current->domain->target == d`), returning `-EPERM` for all other callers.
  - Because lines 42-48 execute before line 50, any unprivileged domain (AppVM, HVM qube, driver domain, or unrelated stubdom) distinguishes: nonexistent `domid` (`-ESRCH`), own `domid` (`-EPERM`), dying foreign domain (`-EINVAL`), live PV foreign domain (`-EINVAL` on Intel VMX), and live HVM/PVH foreign domain (`-EPERM` on Intel VMX; `-EINVAL` on AMD SVM).
  - Note: after line 50, a stub domain targeting its own HVM domain passes `XSM_DM_PRIV` and reaches line 55 (`vm_event_check_ring(d->vm_event_monitor)`), even though `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_ENABLE`/`DISABLE`) requires `XSM_PRIV` (dom0 only).
- Leads produced: `X44-0131-01`, `X44-0131-02`.

### (l) XSA history for this chunk
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/common/mem_access.c` has no recorded XSA fixes (`-`).
- Checked `xen/common/mem_access.c` git history on newest upstream (`/srv/qubes-lab/repos/xen` `HEAD` `119f9b8f47`):
  - Commit `15e4dd5e86` (2017-08-30) changed `d->vm_event` from a domain-lifetime allocation to per-subsystem pointers freed synchronously in `vm_event_disable()`, updating line 55 to `vm_event_check_ring(d->vm_event_monitor)` without adding synchronization against concurrent `mem_access_memop()` callers -> `X44-0131-02`.
  - Commit `0f5bff46db` (2015-04-09) split `xsm_vm_event_op` into `xsm_mem_access` at line 50 while keeping `rcu_lock_live_remote_domain_by_id()` (line 42) and `p2m_mem_access_sanity_check()` (line 47) ahead of the XSM check -> `X44-0131-01`.
- Leads produced: `X44-0131-01`, `X44-0131-02`.
