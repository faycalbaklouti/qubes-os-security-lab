# Bug-Class Checklist: X44-0128 (`xen/arch/x86/x86_64/compat/mm.c:1-337`)

Chunk: `X44-0128` | tree `r44` (Xen `RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | class `G` | 337 lines | 2 functions:
- `compat_arch_memory_op` (`xen/arch/x86/x86_64/compat/mm.c:12-175`, `built=yes`)
- `compat_mmuext_op` (`xen/arch/x86/x86_64/compat/mm.c:180-326`, `built=yes`, inside `#ifdef CONFIG_PV` at lines 177-327)
Non-function lines checked: `#include` directives (`1-10`), `DEFINE_XEN_GUEST_HANDLE(mmuext_op_compat_t)` (`178`), `#endif /* CONFIG_PV */` (`327`), Emacs local-variables comment (`329-337`).

Qubes OS build configuration checked in `/srv/lanes/xenwave/trees/r44/xen/.config`:
`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`; `CONFIG_PV32`, `CONFIG_XSM`, `CONFIG_MEM_PAGING`, `CONFIG_MEM_SHARING`, `CONFIG_SHADOW_PAGING`, and `CONFIG_DEBUG` are unset.

## Scope & Reachability Check (`scope.tsv` vs Code)

`scope.tsv` places `xen/arch/x86/x86_64/compat/mm.c` in class `G` with the generic `G06` note: `"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"`.

- **Where `scope.tsv` matches the code**: Class `G` holds because any HVM or PVH qube (including PCI driver domains such as `sys-net` and `sys-usb`) executing a hypercall or `compat_multicall` at CPL 0 in non-64-bit mode (`X86_MODE_32BIT`, `X86_MODE_16BIT`, or `X86_MODE_REAL`) dispatches through `call_handlers_hvm32` (`xen/arch/x86/hvm/hypercall.c:175, 213`) to `hvm_memory_op` -> `compat_memory_op` -> `compat_arch_memory_op` (`xen/arch/x86/hvm/hypercall.c:35`, `xen/common/compat/memory.c:478`) and directly to `compat_mmuext_op` (`xen/include/hypercall-defs.c:263`).
- **Where `scope.tsv` differs from the code**:
  1. PV64 domains (including Qubes' PV64 Linux stub domains and any non-default `virt_mode=pv` 64-bit qubes) cannot reach this file: `CONFIG_PV32` is unset, so `call_handlers_pv32` is compiled out (`xen/arch/x86/pv/hypercall.c:52-77, 95-105`), and PV64 hypercalls always use native `do_memory_op` / `do_mmuext_op`.
  2. `XENMEM_access_op` is handled in `compat_memory_op` (`xen/common/compat/memory.c:383-399`) rather than `compat_arch_memory_op`, and this file contains no `p2m`, `HAP`, `altp2m`, `nested p2m`, or direct page-reference code.
  3. In `compat_mmuext_op`, unprivileged HVM/PVH callers reach the compat argument translation loop (`lines 205-280`) for at most one batch of `341` entries, after which `do_mmuext_op` (`xen/arch/x86/mm.c:3495-3509`) rejects every non-PV target (`!is_pv_domain(pg_owner)` -> `-EINVAL`) and every foreign PV target without `XSM_TARGET` privilege (`xsm_mmuext_op` -> `-EPERM`).

## Bug-Class Pass (`a` through `l`)

### a. Sizes, counts, and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bounds
- **Checked**:
  - `compat_arch_memory_op` (`mm.c:12, 21`): `cmd` arrives from `compat_memory_op(unsigned int cmd, ...)` (`xen/common/compat/memory.c:57, 478`) as a zero-extended 32-bit `unsigned int`. `switch ( cmd )` matches exact `XENMEM_*` constants without masking `MEMOP_CMD_MASK`, so any non-zero `start_extent` (`cmd >> MEMOP_EXTENT_SHIFT`) falls into `default: rc = -ENOSYS` (`mm.c:169-171`).
  - `XENMEM_set_memory_map` (`mm.c:23-39`): `XLAT_foreign_memory_map` widens `cmp.domid` (`uint16_t`) and `cmp.map.nr_entries` (`unsigned int`) into `nat` at `COMPAT_ARG_XLAT_VIRT_BASE` (`sizeof(*nat) == 24 <= COMPAT_ARG_XLAT_SIZE == 8192`). Downstream `arch_memory_op` (`xen/arch/x86/mm.c:4772`) enforces `fmap.map.nr_entries <= E820MAX` (`1024`) before `xmalloc_array(e820entry_t, fmap.map.nr_entries)`.
  - `XENMEM_memory_map` / `XENMEM_machine_memory_map` (`mm.c:41-66`): `cmp.nr_entries` (`unsigned int`) is widened without truncation into `nat->nr_entries` (`sizeof(*nat) == 16 <= 8192`) and clamped by `min(map.nr_entries, d->arch.nr_e820)` in `arch_memory_op` (`xen/arch/x86/mm.c:4827`), while `XENMEM_machine_memory_map` rejects non-dom0 callers at `xsm_machine_memory_map(XSM_PRIV)` (`xen/arch/x86/mm.c:4846`).
  - `XENMEM_set_pod_target` / `XENMEM_get_pod_target` (`mm.c:68-96`): `XLAT_pod_target` copies 64-bit `uint64_t` fields and `domid_t` (`sizeof(*nat) == 40 <= 8192`) without narrowing; `arch_memory_op` (`xen/arch/x86/mm.c:4938, 4947`) checks `XSM_PRIV` before using `target.target_pages`.
  - `XENMEM_machphys_mfn_list` / `XENMEM_machphys_compat_mfn_list` (`mm.c:116-151`): unreachable because `!opt_pv32` (`opt_pv32` is `false` at `xen/arch/x86/include/asm/pv/domain.h:18` when `CONFIG_PV32` is unset) returns `-EOPNOTSUPP` at line 123. Even if `CONFIG_PV32` were enabled, `v` steps by `1 << L2_PAGETABLE_SHIFT` (2 MiB) from `RDWR_COMPAT_MPT_VIRT_START` to `limit <= RDWR_COMPAT_MPT_VIRT_END` (+1 GiB, at most 512 iterations), bounding `i <= 512` regardless of `xmml.max_extents` and keeping `l2_table_offset(v)` in `[0, 511]`.
  - `XENMEM_get_sharing_freed_pages` / `XENMEM_get_sharing_shared_pages` (`mm.c:153-157`): `mem_sharing_get_nr_{saved,shared}_mfns()` return `unsigned int` `0` (`xen/arch/x86/include/asm/mem_sharing.h:110-118`, `CONFIG_MEM_SHARING` unset), converted to `int` `0` without sign overflow.
  - `compat_mmuext_op` (`mm.c:180-212, 274-281`): `count` (`unsigned int`) has `MMU_UPDATE_PREEMPTED` (`1U << 31`) split into `preempt_mask` (`lines 197-198`), leaving `count <= 0x7fffffffU`. `limit = COMPAT_ARG_XLAT_SIZE / sizeof(*nat_op)` = `8192 / 24` = `341` (`341 * 24 = 8184 <= 8192`). Inner loop `for ( i = 0; i < min(limit, count); ++i )` (`line 211`) bounds `i <= 341` and `i <= count`, so outer subtraction `count -= i` (`line 205`) cannot underflow and `nat_op` never writes past `COMPAT_ARG_XLAT_VIRT_BASE + 8184`. If `count == MMU_UPDATE_PREEMPTED` with non-NULL `arg`, `count` becomes `0` at line 198, the outer loop executes zero times, and `0` is returned (`line 325`).
  - `compat_mmuext_op` `foreigndom` (`mm.c:182, 194, 281`): passed as `unsigned int` to `do_mmuext_op` (`xen/arch/x86/mm.c:3454`), where `get_pg_owner(foreigndom)` (`mm.c:3495`, prototype `domid_t` = `uint16_t` at `xen/include/xen/sched.h:824`) truncates the upper 16 bits, matching native `do_mmuext_op`. On the `count == MMU_UPDATE_PREEMPTED && guest_handle_is_null(cmp_uops)` fast path (`mm.c:190-195`), `do_mmuext_op` returns `(int)foreigndom` back to the caller's own return register or multicall `result` slot without affecting hypervisor state.
- **Leads produced**: none.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- **Checked**:
  - `compat_arch_memory_op` (`mm.c:135`): the only array subscript in the chunk is `compat_idle_pg_table_l2[l2_table_offset(v)]`, where `v` is hypervisor-controlled (`RDWR_COMPAT_MPT_VIRT_START + i * 2 MiB`) and the block is dead under `!CONFIG_PV32` (`line 122`).
  - `compat_mmuext_op` (`mm.c:207-279`): `nat_op` advances sequentially across `[0, 340]` inside the per-vCPU xlat buffer; `cmp_op.cmd` is used only in `switch` statements (`lines 223, 252`), never as an array index.
  - Downstream XSM and domain-type checks (`is_pv_domain`, `is_hvm_domain`, `xsm_default_action` in `xen/include/xsm/dummy.h:85, 90, 94`) use `evaluate_nospec()`.
- **Leads produced**: none.

### c. Double fetch, use after check without private copy, guest memory copy helpers, `guest_handle_okay`
- **Checked**:
  - `compat_arch_memory_op`:
    - `XENMEM_set_memory_map` (`mm.c:28-36`), `XENMEM_{machine_,}memory_map` (`mm.c:47-63`), `XENMEM_{set,get}_pod_target` (`mm.c:74-93`): each copies the compat struct once from `arg` into a stack-local `cmp` via checked `copy_from_guest(&cmp, arg, 1)`, translates `cmp` into per-vCPU `COMPAT_ARG_XLAT_VIRT_BASE`, passes `nat` to `arch_memory_op`, and writes results back via `__copy_to_guest(arg, &cmp, 1)` on the same `arg` handle already validated by `copy_from_guest`.
    - Embedded `cmp.buffer` / `cmp.map.buffer` compat handles are zero-extended to 64-bit guest handles by `guest_from_compat_handle` (`xen/include/xen/compat.h:44-46`) and copied/validated once inside `arch_memory_op` (`copy_from_guest` at `xen/arch/x86/mm.c:4793`; `copy_to_guest` at `4828`; `guest_handle_okay` + `__copy_to_guest_offset` at `4859, 4880`). Because 32-bit compat handles zero-extend into `[0, 0xffffffff]`, they cannot overlap `COMPAT_ARG_XLAT_VIRT_BASE` at `PERDOMAIN_ALT_VIRT_START` (`PML4_ADDR(4)` = `0x0000020000000000`, `xen/arch/x86/include/asm/config.h:162`), so `is_compat_arg_xlat_range()` in `copy_{to,from}_user_hvm` (`xen/arch/x86/hvm/hvm.c:3457, 3486`) is never matched by a guest-supplied pointer.
    - `XENMEM_machphys_mapping` (`mm.c:110`, dead under `hvm_memory_op:28` and `!opt_pv32:107`) uses checked `copy_to_guest`. `XENMEM_machphys_{compat_,}mfn_list` (`mm.c:125, 141, 147`, dead under `!opt_pv32:122`) uses checked `copy_from_guest`, checked `copy_to_compat_offset`, and `__copy_to_guest` on `arg`.
  - `compat_mmuext_op` (`mm.c:200, 217`): calls `guest_handle_okay(cmp_uops, count)` before using `__copy_from_guest(&cmp_op, cmp_uops, 1)` into stack-local `cmp_op`. `cmp_op.cmd` is inspected from the private stack copy (`lines 223, 252`), translated into `COMPAT_ARG_XLAT_VIRT_BASE` (`line 271`), and `do_mmuext_op` reads `op` from `COMPAT_ARG_XLAT_VIRT_BASE`, preventing any guest double-fetch race on `cmp_op`.
- **Leads produced**: none.

### d. Locking: missing locks, wrong lock order, dropped locks, RCU, vCPU/domain teardown races, UAF
- **Checked**:
  - Neither `compat_arch_memory_op` nor `compat_mmuext_op` acquires or drops any spinlock, rwlock, or RCU lock directly.
  - `COMPAT_ARG_XLAT_VIRT_BASE` (`xen/arch/x86/include/asm/x86_64/uaccess.h:12-15`) resolves via `ARG_XLAT_START(current)` (`xen/arch/x86/include/asm/config.h:269`) to a dedicated 2-page region per vCPU, allocated in `hvm_vcpu_initialise` (`xen/arch/x86/hvm/hvm.c:1643` -> `setup_compat_arg_xlat`) and mirrored at L4 slot 4 (`PERDOMAIN_ALT_VIRT_START`) for every `!is_pv_64bit_domain(d)` domain (`xen/arch/x86/mm.c:1688-1690`), with teardown deferred until post-RCU `hvm_vcpu_destroy` (`hvm.c:1700`). Because `current` only runs on one pCPU at a time and hypercalls run synchronously on `current`, concurrent vCPUs of the same domain do not share `COMPAT_ARG_XLAT_VIRT_BASE`.
  - Downstream `arch_memory_op` protects `d->arch.e820` / `d->arch.nr_e820` with `d->arch.e820_lock` and domain lookups with `rcu_lock_domain_by_any_id` (`xen/arch/x86/mm.c:4775-4836, 4930-4962`); downstream `do_mmuext_op` protects `pg_owner` with `get_pg_owner` / `put_pg_owner` (`rcu_unlock_domain`, `xen/arch/x86/mm.c:3495-3509, 3972`).
- **Leads produced**: none.

### e. Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant map counts
- **Checked**:
  - Neither function in `compat/mm.c` manipulates page, domain, RCU, or grant reference counts directly.
  - Checked error returns after calling `arch_memory_op` (`mm.c:56-64, 80-94`) and `do_mmuext_op` (`mm.c:281-319`): both downstream functions release their RCU domain lock (`rcu_unlock_domain(d)` / `put_pg_owner(pg_owner)`) before returning to `compat/mm.c`, including when a subsequent `__copy_to_guest` fails in `compat_arch_memory_op` (`lines 62, 88`).
- **Leads produced**: none.

### f. Error paths that leave state half-updated
- **Checked**:
  - `compat_arch_memory_op`:
    - `XENMEM_memory_map` (`mm.c:55-64`): if `arch_memory_op` succeeds in copying entries to `cmp.buffer` (`xen/arch/x86/mm.c:4828`) and `__copy_to_guest(arg, &cmp, 1)` at `compat/mm.c:62` faults (e.g. concurrent vCPU unmapped `arg`), `rc = -EFAULT` is returned with only the guest's own buffer written.
    - `XENMEM_{set,get}_pod_target` (`mm.c:83-94`, dom0-only via `XSM_PRIV`): if `rc == __HYPERVISOR_memory_op`, `hypercall_xlat_continuation` translates the continuation handle from `nat` back to `arg`, and if `__copy_to_guest(arg, &cmp, 1)` fails at line 88, `hypercall_cancel_continuation(current)` (`line 91`) clears `current->hcall_preempted = false` before returning `-EFAULT`, preventing `compat_multicall` or `hvm_hypercall` from restarting a failed hypercall.
  - `compat_mmuext_op` (`mm.c:217-282`):
    - If `__copy_from_guest` fails (`rc = -EFAULT`, line 219) or `cmp_op.cmd == MMUEXT_NEW_USER_BASEPTR` (`rc = -EINVAL`, line 239) at index `i` (`0 <= i < 341`), the inner loop breaks and line 281 still invokes `do_mmuext_op(nat_ops, i | preempt_mask, pdone, foreigndom)` on the `i` already-translated valid entries before returning `rc` (unless `do_mmuext_op` itself fails or preempts, in which case `rc = err` at line 315 overrides `rc`). For all untrusted callers under Qubes defaults, `do_mmuext_op` rejects at `mm.c:3495-3509` without executing any entries or writing `pdone`.
- **Leads produced**: none.

### g. Hypercall continuations and preemption: guest-controlled counters, progress, unbounded work
- **Checked**:
  - Loop bounds without preemption in `compat/mm.c`:
    - `compat_arch_memory_op` `XENMEM_machphys_{compat_,}mfn_list` (`mm.c:131-144`): dead (`!opt_pv32`), bounded to `<= 512` iterations.
    - `compat_mmuext_op` (`mm.c:205-323`): inner translation loop runs `<= 341` iterations per batch. For untrusted HVM/PVH callers, `do_mmuext_op` returns a negative error (`-ESRCH`, `-EINVAL`, or `-EPERM`) on the first batch, setting `rc = err` (`line 315`) and breaking out of the outer `for ( ; count; count -= i )` loop at line 318 after translating at most 341 entries (4,092 guest bytes), even if the guest supplies `count = 0x7fffffffU`.
  - Continuation handling in `compat_arch_memory_op` (`mm.c:83-93`): `XENMEM_set_pod_target` (`XSM_PRIV`, dom0-only) passes `(NULL, 2, 0x2, nat, arg)` to `hypercall_xlat_continuation`, matching `hypercall_create_continuation(__HYPERVISOR_memory_op, "lh", cmd, arg)` at `xen/arch/x86/mm.c:4951-4952` (2 args, arg index 1 = `arg`), and cancels continuation on copy-out fault.
  - Continuation handling in `compat_mmuext_op` (`mm.c:190-195, 286-312`): unreachable by any untrusted qube, stub domain, or driver domain under Qubes defaults because `put_old_guest_table(curr)` (`xen/arch/x86/mm.c:3462`) is a no-op (`old_guest_table == NULL`) for HVM/PVH vCPUs and `do_mmuext_op` rejects all untrusted HVM/PVH callers at `mm.c:3495-3509` before any `hypercall_create_continuation` call (`mm.c:3953, 3967`), while `CONFIG_PV32` is unset. Inspected lines `286-312` in full and identified two clear non-security continuation bugs reachable only by a 32-bit HVM/PVH control domain (`dom0`) or in non-Qubes `CONFIG_PV32=y` builds:
    1. `mm.c:307` increments `mcs->compat_call.args[1] += count - i` instead of `mcs->call.args[1] += count - i` in the `struct mc_state` union (`xen/include/xen/multicall.h:16-21`), which `xlat_multicall_entry(mcs)` (`xen/common/compat/multicall.c:15-24`) then overwrites with `mcs->call.args[1]`, dropping `count - i` remaining entries on mid-batch preemption inside `compat_multicall` when `count > 341`.
    2. `mm.c:300-310` takes `else BUG_ON(hypercall_xlat_continuation(&left, 4, 0));` whenever `arg1 == MMU_UPDATE_PREEMPTED`, dropping `count - i` remaining entries when `count > 341` and the 341st entry of a batch sets `curr->arch.old_guest_table != NULL` with `rc == 0` (`xen/arch/x86/mm.c:3956-3970`), and triggering `domain_crash(current->domain)` inside `hypercall_xlat_continuation` (`xen/arch/x86/hypercall.c:165, 208`) if `i == 0` with caller-set `MMU_UPDATE_PREEMPTED` when a pre-existing `curr->arch.old_guest_table` preempts in `put_old_guest_table(curr)` (`xen/arch/x86/mm.c:3466-3470`). Documented in `FINDINGS.md` as non-security code notes.
- **Leads produced**: none.

### h. Checks only as `ASSERT()`, and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`
- **Checked**:
  - `mm.c:140`: `ASSERT(mfn)` inside `XENMEM_machphys_{compat_,}mfn_list` — unreachable under Qubes defaults (`!opt_pv32` at line 122).
  - `mm.c:285`: `BUILD_BUG_ON(__HYPERVISOR_mmuext_op <= 0)` — compile-time assertion only.
  - `mm.c:295, 296, 302, 310, 311`: five `BUG_ON(...)` statements inside `if ( err == __HYPERVISOR_mmuext_op )` (`line 286`), plus `domain_crash(current->domain, ...)` inside `hypercall_xlat_continuation` (`xen/arch/x86/hypercall.c:150, 165, 193, 208`, also called from `mm.c:84` for `XSM_PRIV`-gated PoD). Untrusted domains under Qubes defaults cannot reach `err == __HYPERVISOR_mmuext_op` (`mm.c:286`) or `rc == __HYPERVISOR_memory_op` (`mm.c:83`), and even for privileged callers all five `BUG_ON` invariants hold (`left <= i <= count`, `hypercall_xlat_continuation` returns `1` for `mask = 0x01` when `arg0 == nat_ops` and `0` for `mask = 0`, and updates `left` to `arg1`).
  - `mm.c:314`: `BUG_ON(err > 0)` when `err != __HYPERVISOR_mmuext_op`. Checked every return statement of `do_mmuext_op` (`xen/arch/x86/mm.c:3450-3984`): for all callers entering via line 281 (`uops = nat_ops != NULL`, since `COMPAT_ARG_XLAT_VIRT_BASE` is non-NULL), line 3473 (`guest_handle_is_null(uops)`) is skipped, and every remaining path returns `0`, a negative `-E*` errno, or `__HYPERVISOR_mmuext_op` (`26`), so `err > 0 && err != __HYPERVISOR_mmuext_op` is impossible. (The fast path at `compat/mm.c:190-195` returns `do_mmuext_op(...)` directly at line 194 without reaching line 314.)
- **Leads produced**: none.

### i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- **Checked**:
  - `XENMEM_memory_map` / `XENMEM_machine_memory_map` (`mm.c:44-63`): `cmp` (`struct compat_memory_map`: 4-byte `nr_entries` + 4-byte `compat_ptr_t buffer`, 8 bytes total, zero padding) is fully initialized from the guest by `copy_from_guest(&cmp, arg, 1)` at line 47 before `XLAT_memory_map(&cmp, nat)` updates `cmp.nr_entries` and `__copy_to_guest(arg, &cmp, 1)` writes it back. The `e820entry` records written to `cmp.buffer` are packed 20-byte structs (`uint64_t addr, uint64_t size, uint32_t type`, no padding).
  - `XENMEM_{set,get}_pod_target` (`mm.c:71-93`, dom0-only): `cmp` (`struct compat_pod_target`) is fully initialized from the guest by `copy_from_guest(&cmp, arg, 1)` at line 74 before `XLAT_pod_target(&cmp, nat)` and `__copy_to_guest(arg, &cmp, 1)` at line 88, so any trailing 2-byte alignment padding after `domid` (`uint16_t`) echoes only the caller's own input bytes.
  - `XENMEM_machphys_mapping` (`mm.c:101-111`, dead under `hvm_memory_op:28` and `!opt_pv32:107`): designated initializer initializes all three `compat_ulong_t` fields (`12` bytes, no padding).
  - `XENMEM_machphys_{compat_,}mfn_list` (`mm.c:125-148`, dead under `!opt_pv32:122`): `xmml` (`12` bytes, three 4-byte fields, no padding) is initialized from guest via `copy_from_guest` before `__copy_to_guest`.
  - `compat_mmuext_op` (`mm.c:213-272`): `nat_op` lives inside `COMPAT_ARG_XLAT_VIRT_BASE` and is never copied back to the guest; `pdone` copies only `unsigned int done` (`4` bytes, initialized to `0` at `xen/arch/x86/mm.c:3458`).
- **Leads produced**: none.

### j. 32-bit compat translation; differences between PV, HVM, and PVH paths; state of other vCPUs
- **Checked**:
  - Verified `XLAT_foreign_memory_map`, `XLAT_memory_map`, `XLAT_pod_target`, and `XLAT_mmuext_op` against `xen/include/xlat.lst:26,135,139,141` and `xen/tools/compat-xlat-header.py`:
    - `struct e820entry` is `__packed` (20 bytes in both 32-bit and 64-bit ABIs), so translating only the outer `memory_map` / `foreign_memory_map` descriptor and forwarding the guest `buffer` pointer directly to `arch_memory_op` matches both ABIs.
    - `compat_mmuext_op` (`mm.c:223-272`): checked every `MMUEXT_*` command selector (`0..20` in `xen/include/public/xen.h:415-437`) against the `arg1` (`lines 223-247`) and `arg2` (`lines 252-267`) union discriminators:
      - `arg1`: `mfn` (`uint32_t` zero-extended to `uint64_t`) for `PIN_L1..L4_TABLE`, `UNPIN_TABLE`, `NEW_BASEPTR`, `CLEAR_PAGE`, `COPY_PAGE`; rejected with `-EINVAL` for `NEW_USER_BASEPTR` (`lines 238-240`, 64-bit-only PV operation); omitted (`-1`) for `TLB_FLUSH_{LOCAL,MULTI,ALL}` and `FLUSH_CACHE`; `linear_addr` (`uint32_t` zero-extended to `unsigned long`) for `INVLPG_{LOCAL,ALL,MULTI}`, `SET_LDT`, `FLUSH_CACHE_GLOBAL`, `MARK_SUPER`, `UNMARK_SUPER`, and unknown commands (all either use `linear_addr`, ignore `arg1`, or return `-EOPNOTSUPP`/`-ENOSYS` in `do_mmuext_op`).
      - `arg2`: `nr_ents` for `SET_LDT`; `vcpumask` compat handle (`guest_from_compat_handle`) for `TLB_FLUSH_MULTI` and `INVLPG_MULTI`; `src_mfn` for `COPY_PAGE`; omitted (`-1`) for all others.
  - Checked PV vs HVM/PVH differences:
    - Notice `hvm_memory_op` (`xen/arch/x86/hvm/hypercall.c:26-30`) blocks `XENMEM_machphys_mapping`, while for 32-bit HVM/PVH callers `compat_arch_memory_op` (`mm.c:116-123`) ALSO blocks `XENMEM_machphys_mfn_list` (`5`) and `XENMEM_machphys_compat_mfn_list` (`25`) with `if ( !opt_pv32 ) return -EOPNOTSUPP;` (unlike 64-bit native `subarch_memory_op` at `xen/arch/x86/x86_64/mm.c:942-987`, which omitted `!opt_pv32` / `is_pv_domain` on `XENMEM_machphys_mfn_list`, already tracked in chunk `X44-0007`). Thus the 32-bit compat path is strictly tighter here than the 64-bit native path.
    - Checked mode-switch interactions on HVM/PVH vCPUs (switching between 64-bit mode and 32-bit mode across hypercalls or continuations): `hvm_hypercall` (`xen/arch/x86/hvm/hypercall.c:174-177`) brackets `call_handlers_hvm32` with `curr->hcall_compat = true` / `false`, and VMX/SVM hypercall entry zeroes upper 32 bits of 32-bit GPRs (`XSA-111` / `XSA-454`).
- **Leads produced**: none.

### k. XSM: privileged operations reached by a stub domain or driver domain without the right `xsm_*` check
- **Checked**:
  - Every reachable sub-op in `compat_arch_memory_op`:
    - `XENMEM_set_memory_map` (`mm.c:36` -> `xen/arch/x86/mm.c:4779`): enforces `xsm_domain_memory_map(XSM_TARGET, d)` (`dummy.h:639-644`), allowing a domain on itself or a PV64 stub domain on its target HVM domain (`d->arch.e820` is only the guest's advisory pseudo-physical E820 table returned by `XENMEM_memory_map`, bounded to `E820MAX = 1024` entries, with no effect on Xen page tables, P2M, or IOMMU mappings).
    - `XENMEM_memory_map` (`mm.c:55` -> `xen/arch/x86/mm.c:4813`): reads only `current->domain->arch.e820`.
    - `XENMEM_machine_memory_map` (`mm.c:55` -> `xen/arch/x86/mm.c:4846`): enforces `xsm_machine_memory_map(XSM_PRIV)` (`dummy.h:633-637`, `dom0` only), rejecting stub domains and driver domains with `-EPERM` before copying guest arguments in `arch_memory_op`.
    - `XENMEM_set_pod_target` / `XENMEM_get_pod_target` (`mm.c:79` -> `xen/arch/x86/mm.c:4938, 4947`): enforces `xsm_{set,get}_pod_target(XSM_PRIV, d)` (`dummy.h:363-375`, `dom0` only), rejecting stub domains and driver domains with `-EPERM`.
    - `XENMEM_get_sharing_{freed,shared}_pages` (`mm.c:153-157`): compiled to `return 0;` (`CONFIG_MEM_SHARING` unset), leaking no host metrics.
  - `compat_mmuext_op` (`mm.c:281` -> `xen/arch/x86/mm.c:3498-3509`): enforces `is_pv_domain(pg_owner)` and `xsm_mmuext_op(XSM_TARGET, currd, pg_owner)` (`dummy.h:659-664`), rejecting all 32-bit HVM/PVH qubes and HVM driver domains (`-ESRCH`, `-EINVAL`, or `-EPERM`).
- **Leads produced**: none.

### l. Chunk's own XSA history: completeness of past fixes and same bug class elsewhere in the chunk
- **Checked** all three XSAs in `xsa-history.tsv` for `xen/arch/x86/x86_64/compat/mm.c`:
  - **XSA-45 / CVE-2013-1918** (`6cdc9be2a5f2` and `a3e049f8e86f`): added `count == MMU_UPDATE_PREEMPTED && guest_handle_is_null(cmp_uops)` fast path (`mm.c:190-195`), relaxed `BUG_ON(left == arg1 && left != i)` (`mm.c:295`), and added `if ( arg1 != MMU_UPDATE_PREEMPTED ) ... else BUG_ON(hypercall_xlat_continuation(&left, 4, 0));` (`mm.c:300-310`). Auditing completeness at this exact site confirmed no host hang or unpreempted page-table teardown remains, and uncovered the non-security batch-truncation defect when `count > 341` and the 341st entry sets `curr->arch.old_guest_table != NULL` (`arg1 == MMU_UPDATE_PREEMPTED` abandons the remaining `count - 341` entries; unreachable under Qubes defaults because `CONFIG_PV32` is unset and untrusted HVM/PVH callers fail `is_pv_domain` / `xsm_mmuext_op`).
  - **XSA-111 / CVE-2014-8866** (`0ad715304b04`): added explicit `nr` argument count (`2` at `mm.c:84`; `4` at `mm.c:302, 310`) to every `hypercall_xlat_continuation` call in this file so unused higher registers with non-zero upper 32 bits cannot trigger `BUG_ON` / `domain_crash`. Verified all three `hypercall_xlat_continuation` call sites in `compat/mm.c` pass the exact argument count of their hypercall (`2` for `memory_op`, `4` for `mmuext_op`) and valid `mask` / `id` values.
  - **XSA-273 / CVE-2018-3620** (`c612481d1c92`): removed `compat_update_va_mapping` and `compat_update_va_mapping_otherdomain` from `compat/mm.c` (moving them to `xen/arch/x86/pv/mm.c` / `mm.c` to support L1e continuations). Verified no other `update_va_mapping` or uncontinuable PTE wrapper remains in `compat/mm.c`.
- **Leads produced**: none.
