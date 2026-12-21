# Bug-Class Checklist: X43-0003 (`r43`, `xen/arch/x86/domain.c:2577-2637`)

Chunk scope (`r43`, Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9): lines 2577-2637 of `xen/arch/x86/domain.c`, containing four compiled functions (`built=yes`) and the trailing Emacs local-variables comment block (lines 2629-2637):

- `vcpu_mark_events_pending` (`2578-2590`)
- `vcpu_kick_softirq` (`2592-2599`)
- `init_vcpu_kick_softirq` (`2601-2605`, `__initcall` at `2606`)
- `domain_max_paddr_bits` (`2608-2627`)

No Qubes patches in `release4.3` modify lines 2577-2637 (patches `513` and `514` for XSA-552 touch lines `1576-1609`, `1640-1643`, and `1655-1658` of `xen/arch/x86/domain.c`).

## a. Sizes, counts and indices from a guest

- `vcpu_mark_events_pending` (`xen/arch/x86/domain.c:2578-2590`): checked the constant bit index `0` passed to `test_and_set_bit(0, (unsigned long *)&vcpu_info(v, evtchn_upcall_pending))` (`:2580-2581`). Checked `bitop_bad_size()` (`xen/arch/x86/include/asm/bitops.h:23`, `161-175`), `struct vcpu_info` / `struct compat_vcpu_info` (`xen/include/public/xen.h:708-717`, `xen/arch/x86/setup.c:1718`, 64 bytes with `evtchn_upcall_pending` at offset 0), and `map_guest_area()` (`xen/common/domain.c:1560-1570`, enforcing `gfn == PFN_DOWN(gaddr + sizeof(vcpu_info_t) - 1)` and alignment to `alignof(xen_ulong_t)` or `alignof(compat_ulong_t)`). Checked callers validating `vcpu_id` (`domain_vcpu(d, vcpu)` in `xen/common/event_channel.c:539,1121`) and port bounds (`_evtchn_from_port` / `evtchn_usable`). No arithmetic overflow, truncation, signedness, or buffer-size defect in `vcpu_mark_events_pending`.
- `vcpu_kick_softirq` (`:2592-2599`): takes no arguments, accesses no sizes/counts/indices.
- `init_vcpu_kick_softirq` (`:2601-2605`): passes compile-time constant `VCPU_KICK_SOFTIRQ` (`NR_COMMON_SOFTIRQS + 2`, `< NR_SOFTIRQS`, `xen/arch/x86/include/asm/softirq.h:8`) to `open_softirq()`.
- `domain_max_paddr_bits` (`:2608-2627`): checked `hap_paddr_bits` and `paddr_bits` initialization in `xen/arch/x86/cpu/common.c:51-52,397-410` (default `36`, clamped to `PADDR_BITS == 52` from `xen/arch/x86/include/asm/page-bits.h:23`), `32U + PAGE_SHIFT` (`44U`), `48U`, and all caller shifts (`1UL << (domain_max_paddr_bits(d) - PAGE_SHIFT)` in `xen/drivers/passthrough/amd/pci_amd_iommu.c:373`; `PFN_DOWN(1UL << domain_max_paddr_bits(d)) - 1` in `xen/arch/x86/dom0_build.c:485`; `min_t(uint8_t, ..., domain_max_paddr_bits(d))` in `xen/arch/x86/cpu-policy.c:1040-1041`). No integer overflow, underflow, or shift UB.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`

- Checked all four functions in `xen/arch/x86/domain.c:2577-2637`: none performs an array indexing operation on a guest-controlled index.
- Checked callers reaching `vcpu_mark_events_pending`: `evtchn_bind_vcpu()` (`xen/common/event_channel.c:1121`) and `evtchn_bind_ipi()` (`:539`) use `domain_vcpu(d, vcpu_id)` (which uses `array_index_nospec`). `init_vcpu_kick_softirq` indexes `softirq_handlers[]` with compile-time constant `VCPU_KICK_SOFTIRQ` at boot.
- Leads produced: none.

## c. Guest memory double fetch, private copy, `copy_*_guest` / `guest_handle_okay`

- Checked all four functions: none calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, or uses guest handles.
- Checked shared-page access in `vcpu_mark_events_pending` (`:2580-2581`): reads and sets bit 0 of guest-writable `vcpu_info(v, evtchn_upcall_pending)` via a single atomic `lock; btsl` (`test_and_set_bit`). No double fetch occurs inside the function; the returned `already_pending` value is captured in a local `int`.
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, use-after-free, and shared mutable state

- `vcpu_mark_events_pending` (`:2578-2590`):
  - Checked teardown ordering against `unmap_guest_area(v, &v->vcpu_info_area)` (`xen/common/domain.c:1018-1043,1663-1687`): `domain_kill()` pauses `d`, sets `DOMDYING_dying`, and completes `evtchn_destroy(d)` (which acquires `evtchn_write_lock` on every port, serializing with `evtchn_read_lock`/`evtchn_read_trylock` callers in `evtchn_send`, `evtchn_unmask`, `send_guest_*`, and `notify_via_xen_event_channel`) before calling `unmap_guest_area()` and before `hvm_vcpu_destroy()` kills `assert_evtchn_irq_tasklet` (`xen/arch/x86/hvm/hvm.c:1679`).
  - Checked concurrent `VCPUOP_register_vcpu_info` (`map_guest_area` at `xen/common/domain.c:1604-1653`): re-registration is disallowed (`!area->pg` at `:1607`), so a mapped guest page for `vcpu_info_area` is never unmapped while the domain runs; old `shared_info` or `&dummy_vcpu_info` remains valid memory during pointer swap, and `map_guest_area` calls `vcpu_mark_events_pending(v)` after updating `area->map`.
  - Checked IRQ/lock context of `hvm_assert_evtchn_irq(v)` (`xen/arch/x86/hvm/irq.c:303-322`): defers to `v->arch.hvm.assert_evtchn_irq_tasklet` when `in_irq() || !local_irq_is_enabled()`, avoiding deadlock on `d->arch.hvm.irq_lock`.
  - Checked atomicity of `lock; btsl $0` against adjacent `evtchn_upcall_mask` (byte +1 of `struct vcpu_info`): the `LOCK` prefix serializes the 32-bit RMW against concurrent guest writes to byte +1 on other CPUs, and 4/8-byte alignment enforced in `map_guest_area` prevents cross-page or split-lock accesses.
  - Checked pointer target `v->vcpu_info_area.map` when `v->vcpu_id >= XEN_LEGACY_MAX_VCPUS` (`32`, `xen/include/public/arch-x86/xen.h:100`): `vcpu_info_reset()` (`xen/common/domain.c:126-134`) assigns the single host-global mutable object `&dummy_vcpu_info` (`xen/common/domain.c:82`). `vcpu_mark_events_pending()` does not check `v->vcpu_info_area.map == &dummy_vcpu_info`, so an unprivileged guest with `max_vcpus > 32` permanently mutates global `dummy_vcpu_info.evtchn_upcall_pending` bit 0 from `0` to `1` across all domains.
- `vcpu_kick_softirq` (`:2592-2599`), `init_vcpu_kick_softirq` (`:2601-2605`), `domain_max_paddr_bits` (`:2608-2627`): no locks taken and no dynamic allocations or teardown-raced pointers dereferenced (all read-only or empty).
- Leads produced: `X43-0003-01`.

## e. Reference counts

- Checked all four functions in `xen/arch/x86/domain.c:2577-2637`: none calls `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, or grant-table mapping helpers.
- Verified caller refcount handling in `map_guest_area()` (`xen/common/domain.c:1572-1653`) and `evtchn_send()` (`xen/common/event_channel.c:845-848`) as context only.
- Leads produced: none.

## f. Error paths and initialization ordering leaving state half-updated

- `vcpu_mark_events_pending`, `vcpu_kick_softirq`, `init_vcpu_kick_softirq`: no error paths.
- `domain_max_paddr_bits` (`:2608-2627`): checked all callers' state at the point of invocation. Observed a dom0/boot-only initialization-order bug between `domain_max_paddr_bits()` and `arch_domain_create()` (`xen/arch/x86/domain.c:845-876`):
  - `arch_domain_create()` calls `paging_domain_init(d)` (`:845`, which leaves `d->arch.paging.mode == 0`), then calls `init_domain_cpu_policy(d)` (`:849` -> `recalculate_cpuid_policy(d)` -> `domain_max_paddr_bits(d)` at `xen/arch/x86/cpu-policy.c:1041`) and `iommu_domain_init(d, config->iommu_opts)` (`:867` -> `amd_iommu_domain_init(d)` -> `domain_max_paddr_bits(d)` at `xen/drivers/passthrough/amd/pci_amd_iommu.c:373`), all BEFORE `hvm_domain_initialise(d, config)` (`:874`) calls `paging_enable(d, PG_refcounts|PG_translate|PG_external)` (`xen/arch/x86/hvm/hvm.c:617` -> `hap_enable` at `xen/arch/x86/mm/hap/hap.c:529`).
  - Because `domain_max_paddr_bits(d)` tests `paging_mode_hap(d)`, `paging_mode_external(d)`, and `paging_mode_shadow(d)` (which read `d->arch.paging.mode`) rather than `hap_enabled(d)` / `is_hvm_domain(d)`, both early calls see `d->arch.paging.mode == 0` and receive raw host `paddr_bits` instead of `min(hap_paddr_bits, 48U)` (or `min(paddr_bits, 44U)` for non-BIGMEM shadow). While `libxl__cpuid_legacy()` (`tools/libs/light/libxl_dom.c:381`) later re-runs `recalculate_cpuid_policy()` via `XEN_DOMCTL_set_cpu_policy` after `d->arch.paging.mode` is set, `amd_iommu_domain_init()` sets `hd->arch.amd.paging_mode` once at `:867` and never recalculates it. On AMD hosts with `paddr_bits > 48` (e.g., 52-bit), HVM/PVH domain creation computes 5-level AMD IOMMU tables instead of 4-level (failing with `-ENOMEM` if `amd_iommu_max_paging_mode == 4`, or setting `hd->arch.amd.paging_mode = 5` if `>= 5`). Because only boot and trusted dom0 (`XEN_DOMCTL_createdomain` / `XEN_DOMCTL_set_cpu_policy`) reach `domain_max_paddr_bits()`, this is recorded as a dom0/boot-only observation rather than a threat-model lead.
- Leads produced: none.

## g. Hypercall continuations and preemption

- Checked all four functions: none creates continuations, loops, or performs unbounded work. `vcpu_mark_events_pending` executes a single atomic bitop and a constant-time notification call; `vcpu_kick_softirq` is empty; `init_vcpu_kick_softirq` runs once at boot; `domain_max_paddr_bits` executes straight-line arithmetic.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`

- Checked all four functions in `xen/arch/x86/domain.c:2577-2637`: none contains `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`.
- Checked direct callees:
  - `hvm_assert_evtchn_irq()` (`xen/arch/x86/hvm/irq.c:303-322`): calls `hvm_set_callback_irq_level(v)` only when `v->vcpu_id == 0`, matching `ASSERT(v->vcpu_id == 0)` at `irq.c:251`.
  - `vcpu_kick()` (`xen/arch/x86/domain.c:2560-2576`): no `BUG()`/`ASSERT()`.
  - `open_softirq()` (`xen/common/softirq.c:77-81`): `ASSERT(nr < NR_SOFTIRQS)` holds for constant `VCPU_KICK_SOFTIRQ` (`8 < 11`).
- Leads produced: none.

## i. Uninitialised data copied to a guest

- Checked all four functions: none copies a structure to guest memory. `vcpu_mark_events_pending` only sets bit 0 in `evtchn_upcall_pending`; `domain_max_paddr_bits` returns an `unsigned int` consumed internally by Xen.
- Checked `vcpu_info_populate()` (`xen/common/domain.c:1814-1827`) as related context for `dummy_vcpu_info`: when `v->vcpu_info_area.map == &dummy_vcpu_info`, it `memset`s the guest's newly registered `vcpu_info` to zero rather than copying `dummy_vcpu_info`, so `dummy_vcpu_info` contents are not directly copied into guest RAM on registration.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs

- Checked `CONFIG_COMPAT` / `has_32bit_shinfo(d)` in `vcpu_mark_events_pending` (`:2581`): `vcpu_info(v, evtchn_upcall_pending)` (`xen/include/xen/shared.h:29-32,47-48`) selects `compat.evtchn_upcall_pending` or `native.evtchn_upcall_pending`; both are `uint8_t` at offset 0 of a 64-byte `vcpu_info_t` (`xen/arch/x86/setup.c:1718`). `CONFIG_PV32` is disabled in Qubes `.config`, though 32-bit HVM guests can set `has_32bit_shinfo` via `hvm.c:3973`; offset 0 is identical in both layouts.
- Checked PV vs HVM/PVH differences in `vcpu_mark_events_pending`:
  - `is_hvm_vcpu(v)` is true for both HVM and PVH domains (`hvm_assert_evtchn_irq(v)`), false for PV64 stub domains (`vcpu_kick(v)`).
  - Crucially, `VCPUOP_initialise` (`xen/common/domain.c:1858`, `xen/common/compat/domain.c:52`) rejects `v->vcpu_info_area.map == &dummy_vcpu_info` ONLY when `is_pv_domain(d)` is true; HVM and PVH vCPUs `>= 32` can be initialized and run with `v->vcpu_info_area.map == &dummy_vcpu_info`, and both PV and HVM/PVH domains can bind/send an IPI event channel to an offline/unregistered vCPU `>= 32` (`xen/common/event_channel.c:539`), reaching `vcpu_mark_events_pending()` on `&dummy_vcpu_info`.
- Checked `domain_max_paddr_bits` PV vs HVM/PVH/shadow handling (`:2610-2624`): `CONFIG_SHADOW_PAGING` and `CONFIG_BIGMEM` are both disabled in Qubes `.config`, so `paging_mode_shadow(d)` is always false at runtime; the early-call `d->arch.paging.mode == 0` discrepancy for HVM/PVH vs PV is documented in item (f).
- Leads produced: `X43-0003-01`.

## k. XSM checks for stub domains and driver domains

- `vcpu_mark_events_pending` (`:2578-2590`): reached from `do_event_channel_op` (`EVTCHNOP_send` checks `xsm_evtchn_send(XSM_HOOK, ...)` at `xen/common/event_channel.c:829`, `EVTCHNOP_bind_ipi`/`EVTCHNOP_unmask` operate on `current->domain`) and `VCPUOP_register_vcpu_info` (operates on `current->domain`). Any unprivileged guest, stub domain, or driver domain can invoke these on its own ports/vCPUs.
- `vcpu_kick_softirq` (`:2592-2599`): internal softirq, no privileged operation performed.
- `init_vcpu_kick_softirq` (`:2601-2605`): boot-only `__initcall`, no hypercall entry.
- `domain_max_paddr_bits` (`:2608-2627`): checked every caller under Qubes defaults (`# CONFIG_XSM is not set`, `xen/include/xsm/dummy.h:151-173`). `XEN_DOMCTL_createdomain` and `XEN_DOMCTL_set_cpu_policy` hit `xsm_domctl()` (`xen/common/domctl.c:568`) -> `xsm_default_action(XSM_PRIV, current->domain, d)` (`xsm/dummy.h:171`), which permits only dom0 (`is_control_domain`). Neither `XSM_DM_PRIV` stub domains nor driver domains can reach `domain_max_paddr_bits`.
- Leads produced: none.

## l. Chunk's own XSA history

- Checked `xsa-history.tsv` for `xen/arch/x86/domain.c`: 35 XSAs touched this file (`XSA-7, XSA-9, XSA-12, XSA-45, XSA-58, XSA-67, XSA-77, XSA-97, XSA-111, XSA-163, XSA-165, XSA-193, XSA-222, XSA-240, XSA-253, XSA-254, XSA-256, XSA-273, XSA-277, XSA-293, XSA-296, XSA-299, XSA-310, XSA-348, XSA-404, XSA-407, XSA-410, XSA-422, XSA-444, XSA-455, XSA-456, XSA-479, XSA-534, XSA-548, XSA-552`), including `release4.3` patches `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch` (guest time-area handle/mapping races in `update_vcpu_time_handle` and `do_vcpu_op`, lines `1576-1609, 1640-1643, 1655-1658`).
- Verified via `git log -L` in `/srv/qubes-lab/repos/xen` that none of those 35 XSAs modified `vcpu_mark_events_pending`, `vcpu_kick_softirq`, `init_vcpu_kick_softirq`, or `domain_max_paddr_bits`.
- Checked for the XSA-552 / guest-area lifetime and speculative/vCPU-state classes in this chunk: `vcpu_info_area` cannot be re-registered once mapped (`xen/common/domain.c:1607`) and is only unmapped after `evtchn_destroy()` during `domain_kill()`, so the XSA-552 concurrent unmap/use-after-free pattern does not apply to `vcpu_mark_events_pending`; however, auditing `vcpu_info_area.map` lifecycle exposed the shared global `&dummy_vcpu_info` mutation (`X43-0003-01`).
- Leads produced: `X43-0003-01`.
