# Bug-Class Checklist — Chunk X43-0008 (`xen/arch/x86/x86_64/domain.c:1-143`, tree `r43`)

Scope note verification: `scope.tsv` assigns class `G` to `xen/arch/x86/x86_64/domain.c` with the generic G01 hypercall summary. Under Qubes OS 4.3 defaults (`CONFIG_COMPAT=y`, `CONFIG_HVM=y`, `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `# CONFIG_XSM is not set`), class `G` is accurate: HVM and PVH guests (including HVM driver domains such as `sys-net` and `sys-usb`) reach `compat_vcpu_op` and `runstate_area_populate` by issuing `__HYPERVISOR_vcpu_op` (24) from any non-64-bit x86 execution mode (`hvm_hypercall` -> `call_handlers_hvm32`, `xen/arch/x86/hvm/hypercall.c:170,208`). PV64 stub domains cannot reach this file because PV64 dispatches to `do_vcpu_op` and `CONFIG_PV32` is disabled.

## a. Sizes, counts, and indices from a guest
- Checked `vcpuid` (`unsigned int`, `compat_vcpu_op:32`): validated via `domain_vcpu(d, vcpuid)` (`compat_vcpu_op:38` -> `xen/include/xen/sched.h:1045-1051`), comparing `vcpu_id >= d->max_vcpus`.
- Checked `cmd` (`int`, `compat_vcpu_op:32`): handled via explicit `switch ( cmd )`; unrecognized or negative values fall through to `compat_common_vcpu_op` (`compat_vcpu_op:128`) which returns `-ENOSYS`.
- Checked fixed copy counts of `1` at `compat_vcpu_op:51,72,86,106` and fixed mapping size `sizeof(struct compat_vcpu_runstate_info)` (44 bytes) at `compat_vcpu_op:90` passed to `map_guest_area` (`xen/common/domain.c:1554-1571`, which rejects page crossing and 64-bit wrap-around via `gfn != PFN_DOWN(gaddr + size - 1)` after handling `~gaddr == 0` unmap).
- Checked `int rc` return type (`compat_vcpu_op:31,34`) against all callee return values including `hypercall_create_continuation(__HYPERVISOR_vcpu_op, ...)` (`24`) and `do_vcpu_op` (`long` errno / `0` / `1`).
- Checked `area.addr.h.c != area.addr.p` (`compat_vcpu_op:54,109`): because `area.addr.p` is zeroed (`lines 48,102`) and `copy_from_guest(&area.addr.h, arg, 1)` copies only 4 bytes (`compat_ptr_t`), the comparison is always false (vestigial from full-union copies) with no overflow or truncation.
- Leads produced: none.

## b. Guest-controlled array indices without speculation hardening
- Checked all indexing operations in `xen/arch/x86/x86_64/domain.c:1-143`: no direct array indexing exists in the file.
- Checked `domain_vcpu(d, vcpuid)` (`compat_vcpu_op:38`): uses `array_index_nospec(vcpu_id, d->max_vcpus)` at `xen/include/xen/sched.h:1048` (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y`).
- Leads produced: none.

## c. Guest memory copies, double fetches, and handle checks
- Checked `copy_from_guest` at `compat_vcpu_op:51` (`&area.addr.h`, 4 bytes), `:86` (`&area.addr.p`, 8 bytes), and `:106` (`&area.addr.h`, 4 bytes): single fetch from guest memory into stack locals before validation.
- Checked `compat_handle_okay(area.addr.h, 1)` at `compat_vcpu_op:55,110` (`xen/include/xen/compat.h:96-99`) and `__copy_to_guest(v->runstate_guest.compat, &info, 1)` at `compat_vcpu_op:72`.
- Checked cross-mode race where `compat_vcpu_op:72` reloads `v->runstate_guest.compat` after line 59 while another vCPU calls 64-bit `do_vcpu_op(VCPUOP_register_runstate_memory_area)` on the same `v`: for HVM/PVH guests, `__copy_to_guest` executes `copy_to_user_hvm` (`xen/arch/x86/hvm/hvm.c:3480-3492`), which either translates through `current`'s guest page tables (`hvm_copy_to_guest_linear`) or, if the racing 64-bit address matches `is_compat_arg_xlat_range(to, 44)`, writes 44 bytes of `v`'s runstate info into `current`'s own allocated, unused 8 KiB `COMPAT_ARG_XLAT_VIRT_BASE` scratch buffer (`hvm_vcpu_initialise` -> `setup_compat_arg_xlat`).
- Checked NULL handle behavior at `compat_vcpu_op:59-72`: r43 does not include upstream commit `8b0a70ddd2` skipping the best-effort write when `area.addr.h` is NULL; the write targets only the calling guest's own linear address `0`.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `runstate_area_populate` (`lines 16-29`): called exclusively from `map_guest_area` (`xen/common/domain.c:1604-1618`) under `domain_lock(d)` before `SWAP(area->pg, pg); SWAP(area->map, map);`, with `v == current` enforced at `compat_vcpu_op:82`. Prevents concurrent `context_switch` -> `_update_runstate_area(v)` and domain/vCPU teardown (`unmap_guest_area` pauses `v` first).
- Checked `VCPUOP_register_vcpu_time_memory_area` (`lines 100-119`): delegates to `update_vcpu_time_handle(v, h)` (`xen/arch/x86/domain.c:1585-1608`), which takes `d->hypercall_deadlock_mutex` via `spin_trylock` and calls `vcpu_pause(v)` when `v != current`, updating `v->arch.time_info_guest` while `v` is paused and invoking `force_update_vcpu_system_time(v)` only when `v == current`.
- Checked `VCPUOP_register_runstate_memory_area` (`lines 43-75`): writes the linear guest handle `v->runstate_guest.compat` without `domain_lock` or `vcpu_pause`; does not touch `v->runstate_guest_area.map` or any host mapping/page reference. Checked races with `update_runstate_area(v)` (`xen/common/domain.c:1760-1805`): concurrent NULLing or overwriting can only affect guest linear writes via `copy_to_user_hvm`.
- Leads produced: none.

## e. Reference counts and error-path leaks
- Checked lines 1-143: neither `runstate_area_populate` nor `compat_vcpu_op` directly acquires or drops page, domain, RCU, or grant references.
- Checked delegation to `map_guest_area` (`compat_vcpu_op:89-92` -> `xen/common/domain.c:1545-1656`): acquires `pg` + `PGT_writable_page` + global mapping, releases on every error path, and unmaps/puts any replaced page at `unmap:`.
- Leads produced: none.

## f. Error paths leaving half-updated state
- Checked `runstate_area_populate` (`lines 16-29`): void callback invoked only after `map_guest_area` succeeds.
- Checked `VCPUOP_register_runstate_memory_area` (`lines 43-75`): `-EFAULT` breaks (`lines 51-56`) occur before modifying `v->runstate_guest.compat`.
- Checked `VCPUOP_register_runstate_phys_area` (`lines 77-98`): `-EXDEV` and `-EFAULT` breaks (`lines 81-87`) occur before `map_guest_area`; failed `map_guest_area` leaves `v->runstate_guest_area` and `v->runstate_guest_area_compat` unchanged.
- Checked `VCPUOP_register_vcpu_time_memory_area` (`lines 100-119`): `-EFAULT` breaks (`lines 105-111`) occur before `update_vcpu_time_handle`; `-ERESTART` occurs before mutating `v->arch.time_info_guest`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked `compat_vcpu_op:93-95` (`VCPUOP_register_runstate_phys_area`): unreachable after XSA-552 patch 513 added `v != current` rejection (`lines 81-83`), since `map_guest_area` only returns `-ERESTART` when `v != current`.
- Checked `compat_vcpu_op:115-117` (`VCPUOP_register_vcpu_time_memory_area`): invokes `hypercall_create_continuation(__HYPERVISOR_vcpu_op, "iih", cmd, vcpuid, arg)` on `-ERESTART` when `spin_trylock(&d->hypercall_deadlock_mutex)` contends for `v != current`. Verified `hypercall_create_continuation` (`xen/arch/x86/hypercall.c:26-93`) handles `curr->hcall_compat` and multicalls properly.
- Checked for unbounded loops or guest-controlled continuation counters: none exist in this chunk.
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked lines 1-143: zero occurrences of `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- Checked direct callees (`map_guest_area`, `update_vcpu_time_handle`, `vcpu_runstate_get`, `hypercall_create_continuation`, `hvm_translate_get_page`): no guest-reachable `BUG_ON` or `domain_crash` triggered via this chunk (`hypercall_create_continuation`'s `bad_fmt` crash is unreachable with constant `"iih"`).
- Leads produced: none.

## i. Uninitialized data or padding copied to guests
- Checked `struct compat_vcpu_runstate_info` layout: `int state` (4B, offset 0), `uint64_compat_t state_entry_time` (8B, offset 4), `uint64_compat_t time[4]` (32B, offset 12) = 44 bytes with zero padding.
- Checked `runstate_area_populate:27` and `compat_vcpu_op:63,70,72`: `XLAT_vcpu_runstate_info` initializes every field (`state`, `state_entry_time`, `time[0..3]`) from `v->runstate` (or seqcount-read `runstate`), leaving no uninitialized stack or heap bytes.
- Checked `VCPUOP_get_physid` (`compat_vcpu_op:122` -> `do_vcpu_op:1674-1692`): single `uint64_t` field, zero padding, and gated by `is_hwdom_pinned_vcpu(v)`.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and remote vCPU state
- Checked compile-time ABI assertions: `CHECK_vcpu_get_physid` (`xen/arch/x86/x86_64/domain.c:12`), `CHECK_vcpu_time_info` (`xen/common/compat/xlat.c:78`), and `CHECK_*` macros in `xen/common/compat/domain.c:15-38`.
- Checked all 16 `VCPUOP_*` commands (0..15 in `xen/include/public/vcpu.h`) through `compat_vcpu_op` and `compat_common_vcpu_op`: all ABI-divergent commands are translated explicitly; ABI-identical commands delegate safely to `do_vcpu_op` or `common_vcpu_op`.
- Checked interaction of `v->runstate_guest_area_compat` (`runstate_area_populate:21`) with `has_32bit_shinfo(d)` and `update_runstate_area` (`xen/common/domain.c:1728-1755`): `update_runstate_area` uses the per-vCPU `v->runstate_guest_area_compat` flag rather than `has_32bit_shinfo(d)`, so registering a 44-byte compat area at offset `4096-44` (`0xfd4`) and later changing `has_32bit_shinfo(d)` cannot cause a 48-byte out-of-bounds write. (`CONFIG_MEM_SHARING` is unset in Qubes, so `mem_sharing.c:copy_guest_area` is not built.)
- Checked remote vCPU (`v != current`) handling: rejected for `VCPUOP_register_runstate_phys_area` and `VCPUOP_register_vcpu_time_phys_area`, paused for `VCPUOP_register_vcpu_time_memory_area`, and read via seqcount `vcpu_runstate_get` for `VCPUOP_register_runstate_memory_area`.
- Checked `is_pv_vcpu(v)` (`runstate_area_populate:18`): false for all Qubes callers since `CONFIG_PV32` is unset and PV64 does not call `compat_vcpu_op`.
- Leads produced: none.

## k. XSM checks for stub domains and driver domains
- Checked `CONFIG_XSM`: unset in Qubes `xen/.config` (dummy policy).
- Checked domain scoping: `compat_vcpu_op:35,38` operates strictly on `current->domain` (`domain_vcpu(d, vcpuid)`), with no cross-domain target parameter.
- Checked privileged sub-ops: `VCPUOP_get_physid` (`compat_vcpu_op:122` -> `do_vcpu_op:1679`) checks `is_hwdom_pinned_vcpu(v)`, denying all HVM/PVH qubes, stub domains, and driver domains (`-EINVAL`).
- Leads produced: none.

## l. Chunk XSA history (`XSA-552`)
- Checked `xsa-history.tsv` and Qubes patches 513 (`0513-xsa552-4.19-1.patch`) and 514 (`0514-xsa552-4.19-2.patch`) applied in `r43`:
  - Patch 513 added `if ( v != current ) { rc = -EXDEV; break; }` to `VCPUOP_register_runstate_phys_area` (`compat_vcpu_op:81-83`), matching `common_vcpu_op:2052-2054` and `do_vcpu_op:1655-1657` (`VCPUOP_register_vcpu_time_phys_area`, delegated from `compat_vcpu_op:123-124`).
  - Patch 514 replaced direct unlocked `v->arch.time_info_guest` write + remote `force_update_vcpu_system_time(v)` in `VCPUOP_register_vcpu_time_memory_area` (`compat_vcpu_op:103,113-117`) with `update_vcpu_time_handle(v, h)` and `-ERESTART` continuation handling, and guarded `force_update_vcpu_system_time(v)` in `map_guest_area` (`xen/common/domain.c:1641-1642`) with `if ( v == current )`.
- Re-checked all sibling arms in `compat_vcpu_op` for the same guest-physical-area teardown race: `VCPUOP_register_runstate_memory_area` does not access `v->runstate_guest_area.map`, and `VCPUOP_send_nmi`/`VCPUOP_get_physid` touch neither guest-physical area. The XSA-552 fix in `r43` is complete for this chunk.
- Leads produced: none.
