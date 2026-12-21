# Bug-Class Checklist — X44-0054 (`xen/arch/x86/hvm/vlapic.c:1480-1739`, tree `r44`)

Scope note checked: `scope.tsv` marks `xen/arch/x86/hvm/vlapic.c` as class `G` (HVM/PVH emulation). Within lines `1480-1739`, `lapic_rearm`, `lapic_save_hidden`, `lapic_save_regs`, `lapic_load_fixup`, `lapic_check_common`, `lapic_check_hidden`, `lapic_load_hidden`, `lapic_check_regs`, `lapic_load_regs`, and `vlapic_init` are entered only through dom0-only domctls (`XSM_PRIV`; `CONFIG_MEM_SHARING` is disabled) or boot (`__hvm_register_LAPIC*_save_and_restore`). `vlapic_destroy` (`1718-1730`) interacts directly with the guest-scheduled `vlapic->init_sipi.tasklet` triggered by any HVM or PVH qube.

## a. Sizes, counts, and indices from a guest
- Checked `lapic_rearm` (`vlapic.c:1482-1516`): `tmict` is `uint32_t`, `APIC_BUS_CYCLE_NS = 10`, and valid guest-set `s->hw.timer_divisor` from `vlapic_set_tdcr` (`vlapic.c:583-595`) is in `{1..128}`, so `period` fits in 43 bits of `uint64_t`. Arbitrary `timer_divisor` values from dom0 `XEN_DOMCTL_sethvmcontext` are not checked in `lapic_check_hidden` (`vlapic.c:1595-1614`), though only dom0 can supply them.
- Checked `lapic_save_hidden` (`1518-1524`) and `lapic_save_regs` (`1526-1534`): `hvm_save_entry` checks remaining buffer space in `_hvm_init_entry` (`save.c:400`).
- Checked `lapic_load_fixup` (`1540-1576`): `x2apic_ldr_from_id` (`vlapic.c:1087-1090`) masks shift count to `0..15` (`1 << (id & 0xf)`) and shifts `uint32_t` left by 12.
- Checked `lapic_check_common` (`1579-1593`), `lapic_check_hidden` (`1595-1614`), `lapic_load_hidden` (`1616-1635`), `lapic_check_regs` (`1637-1650`), `lapic_load_regs` (`1652-1674`): `vcpuid` from `hvm_load_instance(h)` (`uint16_t`) is bounds-checked via `domain_vcpu(d, vcpuid)` in the pass-1 check hooks, and record lengths are verified in `_hvm_check_entry` (`save.c:423-452`).
- Checked `vlapic_init` (`1681-1716`) and `vlapic_destroy` (`1718-1730`): no guest-supplied sizes or indices.
- Leads produced: none.

## b. Guest-controlled array indices without speculation barriers
- Checked `lapic_check_common` (`vlapic.c:1585`): uses `domain_vcpu(d, vcpuid)`, which applies `array_index_nospec(vcpu_id, d->max_vcpus)` (`xen/include/xen/sched.h:1094`).
- Checked `lapic_load_hidden` (`vlapic.c:1619`) and `lapic_load_regs` (`vlapic.c:1655`): `d->vcpu[vcpuid]` indexes without `array_index_nospec`, relying on pass-1 `lapic_check_common`; both are dom0-only (`XSM_PRIV`).
- Checked all `vlapic_get_reg` / `vlapic_set_reg` sites in `1480-1739`: all register offsets (`APIC_LVTT`, `APIC_TMICT`, `APIC_ID`, `APIC_LDR`) are compile-time constants.
- Leads produced: none.

## c. Guest memory read twice (double fetch) and guest handle copies
- Checked all 13 functions in `vlapic.c:1480-1739`: no direct `copy_from_guest`, `copy_to_guest`, or `__copy_*` calls.
- Checked upstream domctl marshalling in `xen/arch/x86/domctl.c:455-542` and `xen/arch/x86/hvm/save.c:128-392`: `XEN_DOMCTL_sethvmcontext` copies into a private `xmalloc_bytes` buffer once (`domctl.c:465-470`) before running `hvm_load(d, false, &c)` and `hvm_load(d, true, &c)`; `gethvmcontext` / `hvm_save_one` marshal into a private buffer and copy out once.
- Leads produced: none.

## d. Locking, RCU, races with vCPU or domain teardown, and use-after-free
- Checked `vlapic_destroy` (`vlapic.c:1718-1730`) and `vlapic_init` (`vlapic.c:1710`) against `vlapic_ipi` (`vlapic.c:507-518`), `vlapic_init_sipi_action` / `vlapic_init_sipi_one` (`vlapic.c:272-334`), `domain_kill` (`common/domain.c:1307-1356`), `hvm_domain_relinquish_resources` (`hvm.c:742-765`), and `complete_domain_destroy` (`common/domain.c:1480-1506`):
  - `vlapic_ipi` schedules `vlapic->init_sipi.tasklet` without `get_knownalive_domain`.
  - `hvm_domain_relinquish_resources` frees and NULLs `v->arch.hvm.hvm_io.cache` via `hvmemul_cache_destroy(v)` (`hvm.c:764`) without killing `vlapic->init_sipi.tasklet`, while `vlapic_init_sipi_one` calls `hvmemul_cancel(target)` -> `hvmemul_cache_disable(target)` (`emulate.c:3097-3100`).
  - `complete_domain_destroy` destroys vCPUs in descending order (`max_vcpus - 1` down to `0`), calling `vmx_vcpu_destroy`, `vlapic_destroy` (unmapping/freeing `vlapic->regs` and `regs_page` at `vlapic.c:1728-1729`), and `sched_destroy_vcpu` on higher vCPUs before calling `vlapic_destroy(v0)` -> `tasklet_kill(&v0->init_sipi.tasklet)` at `vlapic.c:1725`, while `vlapic_init_sipi_action(v0)` iterates `for_each_vcpu(origin->domain, v)`.
- Checked `destroy_periodic_time(&vlapic->pt)` (`vlapic.c:1727`) against `pt_timer_fn` (`vpt.c:266-279`): `pt_timer_fn` only touches `pt->vcpu` (`tm_lock`, `d->arch.hvm.pl_time->pt_migrate`, and `vcpu_kick` via `v->sched_unit`), which all outlive `vlapic_destroy(v)` in `complete_domain_destroy`.
- Checked `lapic_save_*` and `lapic_load_*`: callers hold `domain_pause(d)` (`domctl.c:476,514`) or `vcpu_pause(v)` (`save.c:154`).
- Leads produced: `X44-0054-01`.

## e. Reference counts
- Checked `vlapic_init` (`1695-1704`) and `vlapic_destroy` (`1728-1729`): `regs_page` is allocated with `MEMF_no_owner`, mapped via `__map_domain_page_global`, freed on `__map_domain_page_global` failure, and unpaired cleanly via `unmap_domain_page_global` + `free_domheap_page` in `vlapic_destroy`.
- Checked `vlapic->init_sipi.tasklet` lifetime: unlike `continue_hypercall_on_cpu` (`common/domain.c:2494`), `vlapic_ipi` takes no domain reference for the scheduled tasklet, enabling RCU grace-period completion and `complete_domain_destroy` while the tasklet is still queued/running.
- Leads produced: `X44-0054-01`.

## f. Error paths leaving state half-updated
- Checked `vlapic_init` (`1695-1704`): on `__map_domain_page_global` failure, `regs_page` is freed without clearing the pointer, and caller `hvm_vcpu_initialise` (`hvm.c:1627-1628`) jumps to `fail2` (skipping `vlapic_destroy`).
- Checked `lapic_load_hidden` (`1622-1626`) and `lapic_load_regs` (`1658-1660`): `lapic_load_regs` falls through after `ASSERT_UNREACHABLE()` instead of returning `-EINVAL`, though pass-1 `lapic_check_regs` already validated the private copy on the sole active path (`CONFIG_MEM_SHARING` is off).
- Checked `lapic_load_hidden` / `lapic_load_regs` cross-order flags (`s->loaded.hw`, `s->loaded.regs`): `lapic_load_fixup` runs once both halves are present regardless of order.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all 13 functions in `vlapic.c:1480-1739`: no hypercall continuations or guest-controlled loops; `vlapic_adjust_i8259_target` (`vlapic.c:1671`) iterates at most `d->max_vcpus <= 128` during dom0 restore, and `hvm_save`/`hvm_load` call `process_pending_softirqs()` between entries (`save.c:251,388`).
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `lapic_load_hidden` (`1624`) and `lapic_load_regs` (`1659`): `ASSERT_UNREACHABLE()` compiled out under `# CONFIG_DEBUG is not set`, guarded by pass-1 checks on dom0-only path.
- Checked `vlapic_init` (`1713`) -> `register_mmio_handler` (`intercept.c:257-261`): `domain_crash(d)` on handler table exhaustion only during dom0 domain creation.
- Checked `vlapic_destroy` (`1725`): late `tasklet_kill` allows `vlapic_init_sipi_action` -> `hvmemul_cache_disable` (`emulate.c:3098`) or `vlapic_match_dest` (`vlapic.c:327`) to fault in Xen Ring 0 (host panic) even in release builds (`# CONFIG_DEBUG is not set`).
- Leads produced: `X44-0054-01`.

## i. Uninitialised data copied to a guest
- Checked `lapic_save_hidden` (`1518-1524`): `struct hvm_hw_lapic` has 4 bytes of trailing padding; `struct vcpu` is zeroed via `clear_page(v)` in `alloc_vcpu_struct` (`common/domain.c:353-355`), and `gethvmcontext` is dom0-only.
- Checked `lapic_save_regs` (`1526-1534`) and `vlapic_init` (`1706`): `vlapic->regs` page is zeroed with `clear_page(vlapic->regs)` before any guest exposure or save.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked compat paths: no 32-bit compat translation in `vlapic.c:1480-1739`; `CONFIG_PV32` is off; `hvm_hw_lapic` and `hvm_hw_lapic_regs` are fixed-width ABI structs.
- Checked PV vs HVM vs PVH: PV domains skip `vlapic_init`/`vlapic_destroy`; both HVM (`XEN_X86_EMU_ALL`) and PVH (`XEN_X86_EMU_LAPIC` in `libxl_x86.c:16`) have `has_vlapic(d) == true`.
- Checked cross-vCPU state: `vlapic_destroy(v)` (`1718-1730`) kills only `v`'s own `init_sipi.tasklet` during descending per-vCPU teardown in `complete_domain_destroy`, whereas `vlapic_init_sipi_action(origin)` accesses every vCPU in `origin->domain`.
- Leads produced: `X44-0054-01`.

## k. XSM checks (stub domain and driver domain reach)
- Checked `xen/common/domctl.c:550` and `xen/include/xsm/dummy.h:97-100,151-175`: `XEN_DOMCTL_sethvmcontext`, `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, and `XEN_DOMCTL_max_vcpus` require `xsm_domctl(XSM_PRIV, d, op)` -> `is_control_domain(src)`, blocking guests, stub domains (`XSM_DM_PRIV`), and driver domains under Qubes defaults (`# CONFIG_XSM is not set`).
- Leads produced: none.

## l. Chunk XSA history (`XSA-45`, `XSA-108`, `XSA-462`)
- Checked `XSA-45` (`4939f9a6dee4`, preemptible `vcpu_reset`): for HVM/PVH domains, `arch_vcpu_reset` (`arch/x86/domain.c:1653-1660`) never preempts and always returns `0`; no affected code in `1480-1739`.
- Checked `XSA-108` (`8d0a20587e4e`, OOB read past `vlapic->regs` via x2APIC MSRs): all `vlapic_get_reg`/`vlapic_set_reg` accesses in `1480-1739` use constant offsets, and `lapic_save_regs`/`lapic_load_regs` bound copies to 1024 bytes (`<= PAGE_SIZE`).
- Checked `XSA-462` (`c42d9ec61f6d`, `vlapic_error` `esr_lock` recursion): `esr_lock` was removed in `1ecc4effa7` and `vlapic_error` is not called in `1480-1739`.
- Leads produced: none.
