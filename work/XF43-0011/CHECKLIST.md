# Bug-Class Checklist — X43-0011 (`xen/common/domain.c:1471-2223`, tree `r43`)

## Scope and `scope.tsv` Reachability Check

`scope.tsv` assigns `xen/common/domain.c` class `G` with the generic `G01` group note:
> hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers

Checking that note against `xen/common/domain.c:1471-2223` in `r43`:
- Class `G` matches the code: unprivileged HVM/PVH qubes, PV64 stub domains, and driver domains directly reach `common_vcpu_op`, `map_guest_area`, `vcpu_info_populate`, `runstate_area_populate`, `default_initialise_vcpu` (PV64), `update_runstate_area`, `do_vm_assist`, `vcpu_reset` (HVM INIT IPI via `vlapic_init_sipi_one`, stubdom `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE)` via `hvm_s3_suspend`), and `pirq_get_info` / `free_pirq_struct` / `_free_pirq_struct` (via `EVTCHNOP_bind_pirq`, `PHYSDEVOP_get_free_pirq`, `PHYSDEVOP_map_pirq`, and stubdom `XEN_DOMCTL_bind_pt_irq`).
- Where the `scope.tsv` note is inaccurate for this chunk: `xen/common/domain.c:1471-2223` does **not** contain hypercall entry/dispatch, `sched_op`, `xen_version`, `multicall`, or guest-memory copy helpers, and the note **omits** `do_vm_assist` (`__HYPERVISOR_vm_assist`, hypercall #21, directly callable by HVM, PVH, PV64 stubdom, and driver domains), `vcpu_reset` (HVM INIT IPI / stubdom S3 suspend), and `pirq_get_info` (via `evtchn_op`, `physdev_op`, and `bind_pt_irq`). Meanwhile, `domain_soft_reset`, `unmap_guest_area`, `continue_hypercall_on_cpu`, and `continue_hypercall_tasklet_handler` are dom0-only (`XSM_PRIV`) under Qubes defaults (`CONFIG_PV_SHIM` is off).

---

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked `map_guest_area()` (`1554-1570`): `gaddr` (`paddr_t`, `uint64_t`), `gfn = PFN_DOWN(gaddr)`, `gfn != PFN_DOWN(gaddr + size - 1)` catches both page-crossing and 64-bit wrap-around (`size` is 32/44/48/64 bytes, `unsigned int`, cannot wrap back to the same `gfn`); `IS_ALIGNED(gaddr, align)` checks 4- or 8-byte alignment; `~gaddr == 0` (`~0ULL`) requests unmap and is excluded for `VCPUOP_register_vcpu_info` at `1997`.
- Checked `common_vcpu_op()` (`1849-2077`):
  - `vcpuid` checked in `do_vcpu_op()` (`xen/arch/x86/domain.c:1616`) and `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:38`) via `domain_vcpu(d, vcpuid)` (`xen/include/xen/sched.h:1045-1051`).
  - `VCPUOP_register_vcpu_info` (`1996-1999`): `gaddr = gfn_to_gaddr(_gfn(info.mfn)) + info.offset`; `!~gaddr || gfn_x(gaddr_to_gfn(gaddr)) != info.mfn` rejects `mfn >= 2^52`, `offset >= PAGE_SIZE`, and `gaddr == ~0ULL`.
  - `VCPUOP_set_periodic_timer` (`1936-1942`): checks `set.period_ns < MILLISECS(1)` and `set.period_ns > STIME_DELTA_MAX` (`0x3fffffffffffffff`, `2^62 - 1`). That upper bound still allows `periodic_next_event = now + period_ns` to reach values that overflow `scale_delta()` (`delta << sys_to_tsc.shift`) in `stime2tsc()` on CPUs with TSC frequency > 2 GHz (or wrap `local_tsc + scale_delta`), or overflow `bus_scale * expire` in non-TDT `reprogram_timer()`.
  - `VCPUOP_set_singleshot_timer` (`1961-1973`): compares `uint64_t set.timeout_abs_ns < NOW()` (`s_time_t`, signed 64-bit) as unsigned, with no upper bound at all. Values `>= (1ULL << 63)` bypass line `1961` and pass negative `s_time_t` to `set_timer()` (which immediately expires in `timer_softirq_action()`); large positive values up to `STIME_MAX - 1` (`0x7ffffffffffffffeULL`) arm `v->singleshot_timer` far in the future and overflow `scale_delta()` / `stime2tsc()` (or `bus_scale * expire` in non-TDT mode) inside `reprogram_timer()`.
- Checked `do_vm_assist()` (`2085`): `type >= BITS_PER_LONG` checks `unsigned int type` against 64 before `test_bit`/`set_bit`/`clear_bit` (see class (b) for speculative bypass).
- Checked `pirq_get_info()` (`2105-2120`): `int pirq` is bounds-checked (`0 <= pirq < d->nr_pirqs`) by every caller (`event_channel.c:607`, `physdev.c:587-588`, `passthrough/x86/hvm.c:228`, `arch/x86/irq.c:2125,2132,2148,2798`).
- Checked `continue_hypercall_on_cpu()` (`2177`): checks `cpu >= nr_cpu_ids || !cpu_online(cpu)` (dom0-only).
- **Leads produced:** `X43-0011-01` (`common_vcpu_op`, `xen/common/domain.c:1961` and `1939`).

### (b) Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `common_vcpu_op()` (`1849-2077`): `domain_vcpu()` (`xen/include/xen/sched.h:1048`) applies `array_index_nospec(vcpu_id, d->max_vcpus)`. At line `1904` (`v = d->vcpu[vcpuid]`), `vcpuid` was loaded from `v->vcpu_id` after `domain_vcpu()`, not directly from a guest register.
- Checked `do_vm_assist()` (`2080-2100`): guest-controlled `unsigned int type` is checked via `if ( type >= BITS_PER_LONG || !test_bit(type, &valid) )` (`2085`) and then passed to `set_bit(type, &currd->vm_assist)` (`2091`) or `clear_bit(type, &currd->vm_assist)` (`2095`) with **no `array_index_nospec(type, BITS_PER_LONG)`** and no lock/`lfence`. On x86, `variable_test_bit()` (`xen/arch/x86/include/asm/bitops.h:298-308`) emits memory-operand `btl %[nr], %[addr]` with signed 32-bit bit offset relative to stack variable `valid` (in `DIRECTMAP_VIRT_START`, addressing `+/-256 MiB`), and `set_bit`/`clear_bit` (`bitops.h:35-43,76-84`) emit `lock; btsl`/`btrl` with unmasked `type` relative to `&currd->vm_assist`. Xen's own `guest_rdmsr_x2apic()` (`xen/arch/x86/hvm/vlapic.c:684-685`, commit `f7f7cd5c58`) applies `array_index_nospec()` before `test_bit()` for this exact pattern.
- Checked `pirq_get_info()` (`2105-2120`): indexes `d->pirq_tree` via radix tree lookup/insert under `write_lock(&d->event_lock)` (which includes `block_lock_speculation()`).
- **Leads produced:** `X43-0011-02` (`do_vm_assist`, `xen/common/domain.c:2085`).

### (c) Guest memory double fetch, unchecked handles, `copy_*_guest` / `__copy_*` / `guest_handle_okay`
- Checked `default_initialise_vcpu()` (`1698`): single checked `copy_from_guest(ctxt, arg, 1)` into private `vmalloc` buffer.
- Checked `common_vcpu_op()` (`1924, 1933, 1958, 1992, 2022, 2025, 2033, 2038, 2057`):
  - All input structs copied once via checked `copy_from_guest()` into local stack structs (`set`, `info`, `area`).
  - `VCPUOP_get_runstate_info` (`1924`): checked `copy_to_guest()`.
  - `VCPUOP_register_runstate_memory_area` (`2025-2039`): calls `guest_handle_okay(area.addr.h, 1)` before writing `runstate_guest(v)` and calling `__copy_to_guest(runstate_guest(v), ...)`. Note: in `r43`, passing `area.addr.h = NULL` still invokes `__copy_to_guest(NULL, ...)` (writing 48 bytes to guest VA 0 if mapped by the caller itself; fixed upstream in commit `8b0a70ddd2`, non-security as it only writes caller's own VA 0 or faults via extable).
- Checked `update_runstate_area()` (`1760-1801`): uses `__raw_copy_to_guest` (`1776, 1799`) and `__copy_to_guest` (`1787, 1792`) on `v->runstate_guest` handles pre-validated by `guest_handle_okay()` (`domain.c:2025`) or `compat_handle_okay()` (`arch/x86/x86_64/domain.c:55`). Checked concurrent unregistration (`runstate_guest(v) = NULL`) between `1760` and `1770`: yields `guest_handle = (void *)0xf` (or `0xb` in compat), which is `< (1UL << 47)` in guest space and cannot target Xen memory (HVM/PVH goes through `hvm_copy_to_guest_linear`; PV64 extable handles `#PF`). Checked `is_compat_arg_xlat_range` in `access_ok()` (`uaccess.h:52`): `COMPAT_ARG_XLAT_VIRT_BASE` is not mapped for PV64 (`CONFIG_PV32` off) and gated on `current->hcall_compat` for HVM (`hvm.c:3484`).
- **Leads produced:** none.

### (d) Locking, lock order, RCU, races with vCPU/domain teardown, use after free
- Checked `domain_soft_reset()` (`1477-1507`): checks `v->paused_for_shutdown` under `d->shutdown_lock`, serialized by `domctl_lock`; `evtchn_reset()` checks `d->controller_pause_count > 0`; all vCPUs are paused before `unmap_guest_area()`.
- Checked `vcpu_reset()` (`1515-1540`): takes `vcpu_pause(v)` then recursive `domain_lock(d)`. Verified all callers (`vlapic_init_sipi_one`, `hvm_s3_suspend`, `do_domctl`) ensure `v != current` and pause `v`/`d` before taking `domain_lock(d)`, avoiding lock-order inversion or self-pause deadlock.
- Checked `map_guest_area()` (`1591-1653`): when `v != current`, acquires `d->hypercall_deadlock_mutex` via `spin_trylock` (returning `-ERESTART` on contention), pauses `v`, drops `hypercall_deadlock_mutex`, takes `domain_lock(d)` to swap `area->pg` and `area->map`, drops `domain_lock(d)`, writes `evtchn_pending_sel` / marks events pending for `vcpu_info_area` (with `force_update_vcpu_system_time(v)` gated on `v == current` by XSA-552 patch 514), unpauses `v`, then unmaps old `pg`/`map`. Verified all readers of `runstate_guest_area.map` (`update_runstate_area`) and `time_guest_area.map` (`update_secondary_system_time`) run only on `v == current`, and XSA-552 patch 513 (`domain.c:2053`, `x86/domain.c:1656`, `x86_64/domain.c:82`) prevents remote re-registration/unmapping of `runstate_guest_area` and `time_guest_area`. Verified `vcpu_info_area` forbids re-registration (`!area->pg`), so its previous map (`shared_info` or `dummy_vcpu_info`) is never unmapped while `d` is live.
- Checked `unmap_guest_area()` (`1663-1687`): takes `domain_lock(d)` before clearing `area->map`/`area->pg`, called only on paused domains during `domain_kill` or `domain_soft_reset`.
- Checked `pirq_get_info()` (`2105-2120`), `free_pirq_struct()` (`2127-2132`), `_free_pirq_struct()` (`2122-2125`): all callers hold `write_lock(&d->event_lock)` (or run in `domain_create`); `pirq` removal uses `call_rcu(&pirq->rcu_head, _free_pirq_struct)` so concurrent RCU readers of `d->pirq_tree` do not UAF.
- Checked `continue_hypercall_tasklet_handler()` (`2146-2170`) and `continue_hypercall_on_cpu()` (`2172-2213`): `vcpu_sleep_sync(v)` waits for `v` to deschedule before accessing `v->arch.user_regs` or freeing `info`; `tasklet_kill` runs before `tasklet_init`.
- **Leads produced:** none.

### (e) Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, grant map counts
- Checked `map_guest_area()` (`1572-1653`):
  - `check_get_page_from_gfn()` takes a page ref; `get_page_type(pg, PGT_writable_page)` failure at `1576` calls `put_page(pg)`.
  - `__map_domain_page_global(pg)` failure at `1583` calls `put_page_and_type(pg)`.
  - `-ERESTART` at `1595` and `-EBUSY` at `1616` jump to `unmap:` where `if ( pg )` unmaps `map & PAGE_MASK` and calls `put_page_and_type(pg)`.
  - Success swaps old `area->pg` into local `pg`; if previously mapped (`pg != NULL`), `unmap:` unmaps and puts the old page and type; if previously unmapped (`pg == NULL`, including `shared_info`/`dummy_vcpu_info`), nothing is erroneously unmapped or put.
  - Checked `p2mt` returned by `check_get_page_from_gfn()` (`1572`): grants (`p2m_grant_map_ro/rw`) and MMIO (`p2m_mmio_direct`) are rejected by `get_page_from_mfn_and_type()` / `check_get_page_from_gfn()`; `p2m_map_foreign` is unreachable under Qubes defaults because stub domains and dom0 are PV64 (`!paging_mode_translate`, where `get_page_from_gfn` requires `get_page(page, d)` owned by `d`).
- Checked `unmap_guest_area()` (`1682-1686`): idempotently unmaps and calls `put_page_and_type(pg)` iff `pg != NULL`.
- Checked `continue_hypercall_on_cpu()` (`2196`) / `continue_hypercall_tasklet_handler()` (`2168`): `get_knownalive_domain(curr->domain)` is paired 1:1 with `put_domain(v->domain)` when `info->nest-- == 0`.
- **Leads produced:** none.

### (f) Error paths that leave state half-updated
- Checked `domain_soft_reset()` (`1486-1505`): if `evtchn_reset()` fails, returns before unmapping areas; if `arch_domain_soft_reset()` fails after unmapping areas, calls `domain_crash(d)` so `d` is never resumed with half-reset state.
- Checked `vcpu_reset()` (`1518-1540`): if `arch_vcpu_reset()` fails (`-ERESTART` on PV domctl), `_VPF_in_reset` intentionally remains set so `v` cannot run until the continuation completes `vcpu_reset()`.
- Checked `map_guest_area()` (`1572-1653`): all validation, page acquisition, global mapping, and `vcpu_pause` happen before `SWAP(area->pg, pg); SWAP(area->map, map);`; `populate` runs only when `map != NULL` right before `SWAP`.
- Checked `default_initialise_vcpu()` (`1695-1710`): frees `ctxt` on `copy_from_guest` error and after `arch_set_info_guest`.
- Checked `pirq_get_info()` (`2109-2117`): frees allocated `struct pirq` via `free_pirq_struct(info)` and clears `info = NULL` if `radix_tree_insert()` fails.
- Checked `continue_hypercall_on_cpu()` (`2177-2187`): returns before pausing or taking domain ref if `cpu` invalid or `xmalloc` fails.
- **Leads produced:** none.

### (g) Hypercall continuations and preemption
- Checked `domain_soft_reset()` (`1486`): propagates `-ERESTART` from `evtchn_reset(d, resuming)` to `do_domctl()` (`domctl.c:728-736`), which updates `op->cmd = XEN_DOMCTL_soft_reset_cont`; the vCPU loops at `1478` and `1494` are bounded by `d->max_vcpus`.
- Checked `vcpu_reset()` (`1519`): propagates `-ERESTART` from PV `arch_vcpu_reset()` -> `vcpu_destroy_pagetables()` to `do_domctl()` (`domctl.c:597`).
- Checked `map_guest_area()` (`1595`) and `common_vcpu_op()` (`1862-1864`, `2009-2011`, `2064-2066`): propagates `-ERESTART` to `hypercall_create_continuation(__HYPERVISOR_vcpu_op, "iih", cmd, vcpuid, arg)` with unmodified guest handle `arg` (also valid for compat callers via `compat_common_vcpu_op` at `compat/domain.c:101`).
- Checked `common_vcpu_op()` `VCPUOP_down` (`1890-1895`): `for_each_vcpu` loop is bounded by `d->max_vcpus` (`<= 128` HVM / small vCPU count in Qubes).
- **Leads produced:** none.

### (h) `ASSERT()`-only checks (gone in release builds), `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `r43/xen/.config` has `# CONFIG_DEBUG is not set`, so all `ASSERT()` calls are compiled out.
- Checked `unmap_guest_area()` (`1670`): `ASSERT(atomic_read(&v->pause_count) | atomic_read(&d->pause_count))` — invariant holds for all built callers (`domain_kill` pauses `d`; `domain_soft_reset` verifies `v->paused_for_shutdown` and `controller_pause_count > 0`).
- Checked `domain_soft_reset()` (`1505`): `domain_crash(d)` only crashes the target domain `d` on `arch_domain_soft_reset` error (dom0-only domctl).
- Checked `continue_hypercall_on_cpu()` (`2201`): `BUG_ON(info->nest != 0)` — dom0-only (`XSM_PRIV`, `CONFIG_PV_SHIM` off), not guest-reachable.
- **Leads produced:** none.

### (i) Uninitialised data copied to a guest (padding, partial structures)
- Checked `update_runstate_area()` (`1719, 1751, 1784-1793`), `runstate_area_populate()` (`1845`), and `common_vcpu_op()` (`1922-1925`, `2019, 2033, 2037-2038`):
  - `struct vcpu_runstate_info` has 4 bytes of padding at offset `4..7` between `int state` and `uint64_t state_entry_time`.
  - `v->runstate` lives inside `struct vcpu`, which is zero-allocated (`alloc_vcpu_struct`), and all updates across `xen/` assign individual fields rather than overwriting the struct with an uninitialised temporary, so the 4 padding bytes in `v->runstate` remain zero.
  - Verified GCC `-O2 -mno-sse` code generation for `struct vcpu_runstate_info runstate = v->runstate;` (`1719`) and `*runstate = v->runstate;` (`vcpu_runstate_get`, `sched/core.c:321`): copies all 48 bytes as 6 qwords (`movq`), preserving the 4 zero padding bytes.
  - `struct compat_vcpu_runstate_info` is 44 bytes with no padding; `XLAT_vcpu_runstate_info` fills every field (`state`, `state_entry_time`, `time[0..3]`).
- Checked `vcpu_info_populate()` (`1818-1826`): either `memset(info, 0, sizeof(*info))` or copies the full 64-byte `vcpu_info_t` from `d`'s own `shared_info`.
- **Leads produced:** none.

### (j) 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- Checked `CONFIG_COMPAT=y`, `# CONFIG_PV32 is not set` in `r43/xen/.config`: compat hypercalls apply only to 32-bit HVM guests (`compat_vcpu_op` -> `compat_common_vcpu_op` -> `common_vcpu_op`).
- Checked `map_guest_area()` (`1563-1570`, `1627-1638`): `has_32bit_shinfo(d)` can be toggled by an HVM guest via `hvm_latch_shinfo_size()` (`xen/arch/x86/hvm/hvm.c:3973`). Verified that even if toggled concurrently between `1564` and `1628`, `sizeof(vcpu_info_t) == sizeof(info->compat) == 64` (`BUILD_BUG_ON` at `1633`), the entire 64-byte area stays inside one page, and 4-byte-aligned `write_atomic` on x86_64 causes no fault or OOB write.
- Checked `update_runstate_area()` (`1725-1757`, `1767-1793`): physical area uses `v->runstate_guest_area_compat`, set atomically with `map_guest_area` `size` inside `domain_lock(d)` by native vs compat `runstate_area_populate()`. Virtual area uses `has_32bit_shinfo(v->domain)` and `copy_to_user_hvm` for HVM/PVH (confined to guest memory).
- Checked `common_vcpu_op()` remote vCPU ops (`v != current`): `VCPUOP_set_singleshot_timer` (`1955`), `VCPUOP_stop_singleshot_timer` (`1979`), and `VCPUOP_register_runstate_phys_area` (`2053`, XSA-552 patch 513) reject `v != current`; `VCPUOP_register_vcpu_info` pauses remote `v` in `map_guest_area()` and skips `force_update_vcpu_system_time(v)` when `v != current` (XSA-552 patch 514); `VCPUOP_set_periodic_timer` locks `v->periodic_timer_lock`; `VCPUOP_register_runstate_memory_area` (`2029-2039`) uses `vcpu_runstate_get(v, &runstate)` for `v != current` and writes only a `guest_handle_okay`-validated handle.
- Checked `do_vm_assist()` (`2080-2100`): `arch_vm_assist_valid_mask(currd)` allows only `VMASST_TYPE_runstate_update_flag` for HVM/PVH and `PV64_VM_ASSIST_MASK` for PV64 stubdoms. Speculative bypass of `type >= BITS_PER_LONG` (`2085`) affects HVM, PVH, and PV64 alike (see `X43-0011-02`).
- **Leads produced:** `X43-0011-02` (applies across HVM, PVH, PV64).

### (k) XSM: privileged operations reachable by a stub domain or driver domain
- Checked `domain_soft_reset()` (`1472`): only via `XEN_DOMCTL_soft_reset[_cont]`, gated by `xsm_domctl` -> `XSM_PRIV` (`xen/include/xsm/dummy.h:171`, dom0 only).
- Checked `vcpu_reset()` (`1510`): via `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE)` (`XSM_DM_PRIV`, stubdom on its own target HVM domain only, `d != current->domain`), `vlapic_init_sipi_one` (own domain), and `XEN_DOMCTL_setvcpucontext` (`XSM_PRIV`, dom0 only).
- Checked `pirq_get_info()` (`2105`): `EVTCHNOP_bind_pirq` checks `pirq_access_permitted` for non-HVM (`event_channel.c:610`); `XEN_DOMCTL_bind_pt_irq` checks `xsm_bind_pt_irq` (`XSM_DM_PRIV`); `PHYSDEVOP_get_free_pirq` operates only on `current->domain`.
- Checked `continue_hypercall_on_cpu()` (`2172`) and `continue_hypercall_tasklet_handler()` (`2146`): all active callers are gated by `XSM_PRIV` (`do_platform_op`, `do_sysctl`, `do_kexec_op`); `pv_shim` paths are compiled out (`CONFIG_PV_SHIM` not set).
- Checked `common_vcpu_op()` (`1849`) and `do_vm_assist()` (`2080`): operate strictly on `current->domain` (own domain only).
- **Leads produced:** none.

### (l) Chunk's own XSA history (`xsa-history.tsv` for `xen/common/domain.c`)
Inspected all 16 XSAs listed in `xsa-history.tsv` for `xen/common/domain.c` (`XSA-9, 20, 45, 60, 77, 97, 149, 275, 296, 302, 327, 344, 380, 492, 502, 552`), focusing on those touching lines `1471-2223`:
- **`XSA-20` (`dfa0cb6a14b3`, `VCPU/timers: Prevent overflow in calculations`)**: added `if ( set.period_ns > STIME_DELTA_MAX ) return -EINVAL;` (`1939`) in `VCPUOP_set_periodic_timer`. **Fix is incomplete** in two ways: (1) `VCPUOP_set_singleshot_timer` (`1961-1973`) in the exact same switch received no upper bound on `set.timeout_abs_ns` (and compares `uint64_t` against signed `NOW()`); (2) `STIME_DELTA_MAX` (`2^62 - 1`) only prevents `NOW() + delta` signed overflow, not `delta << sys_to_tsc.shift` overflow inside `stime2tsc()` / `scale_delta()` on CPUs with TSC frequency > 2 GHz (or `local_tsc + scale_delta` wrap, or `bus_scale * expire` overflow in non-TDT `reprogram_timer()`). Recorded as `X43-0011-01`.
- **`XSA-45` (`4939f9a6dee4`, `x86: make vcpu_reset() preemptible`)**: checked `vcpu_reset()` (`1510-1543`): `_VPF_in_reset` stays set on `-ERESTART` and `do_domctl` creates continuation; HVM callers (`vlapic_init_sipi_one`, `hvm_s3_suspend`) always get `rc == 0` from `arch_vcpu_reset()`. Complete.
- **`XSA-275` (`2b3463f77dd0`, Spectre v1 / speculative OOB mitigations)**: checked all guest-indexed lookups in lines `1471-2223`. `domain_vcpu()` uses `array_index_nospec()`, **but `do_vm_assist()` (`2085`) was missed**: it passes guest-controlled `type` to memory-operand `test_bit(type, &valid)` and `set_bit`/`clear_bit(type, &currd->vm_assist)` without `array_index_nospec(type, BITS_PER_LONG)`. Recorded as `X43-0011-02`.
- **`XSA-296` (`0bf9f8d3e399`, `hypercall_create_continuation` parameter checking)**: checked all `hypercall_create_continuation` calls in `common_vcpu_op` (`1863, 2010, 2065`); all use valid format `"iih"` with 3 arguments. Complete.
- **`XSA-327` (`3fdc211b01b2`, alignment check in `VCPUOP_register_vcpu_info`)**: checked `map_guest_area()` (`1563-1570`); alignment check `IS_ALIGNED(gaddr, align)` covers all `map_guest_area` callers (`vcpu_info`, `runstate_phys_area`, `time_phys_area`). Complete.
- **`XSA-552` (Qubes patches `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`)**: checked both patched sites in this chunk (`map_guest_area` `1641-1642` gating `force_update_vcpu_system_time(v)` on `v == current`, and `common_vcpu_op` `2052-2054` rejecting remote `VCPUOP_register_runstate_phys_area` with `-EXDEV`) and sibling sites (`arch/x86/domain.c:1585-1608, 1655-1657`, `arch/x86/x86_64/domain.c:81-83`). Checked whether `VCPUOP_register_runstate_memory_area` (`2016-2042`) shares the XSA-552 hypervisor pointer UAF: it stores only a validated guest virtual handle (`runstate_guest(v)`), never a Xen global mapping, and `update_runstate_area()` runs only on `v == current`. Complete for this chunk.
- **`XSA-9, 60, 77, 97, 149, 302, 344, 380, 492, 502`**: touched lines outside `1471-2223` (domain creation/teardown/IOMMU/vNUMA); checked that no recurrence of their bug classes exists in `1471-2223` (`domain_soft_reset` preemption via `evtchn_reset`, `pirq_get_info` locking/cleanup, `map_guest_area` error-path refcounts).
- **Leads produced:** `X43-0011-01` (incomplete `XSA-20`), `X43-0011-02` (incomplete `XSA-275`).
