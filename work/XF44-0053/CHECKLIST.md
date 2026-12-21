# Bug-Class Checklist — Chunk X44-0053 (`xen/arch/x86/hvm/vlapic.c:1-1479`)

Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; `CONFIG_HVM=y`, `CONFIG_DEBUG` unset, `CONFIG_XSM` unset).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, upper bounds)
- Checked vector-to-bitmap indexing (`VEC_POS(v) = v % 32`, `REG_POS(v) = (v / 32) * 0x10`) across `vlapic_test_and_set_irr` (88-91), `vlapic_clear_irr` (93-96), `vlapic_test_irq` (137-147), `vlapic_set_irq` (149-171), `vlapic_EOI_set` (416-459), `vlapic_handle_EOI` (461-470), and `vlapic_ack_pending_irq` (1383-1416): every vector is either `uint8_t` (0..255) or masked to 8 bits by callers (`irq.c:567`, `vvmx.c:1391`), keeping byte offsets in `0x00..0x70` inside the 256-bit `APIC_ISR`/`APIC_TMR`/`APIC_IRR` windows of the 1024-byte `regs->data`.
- Checked `vlapic_find_highest_vector` (72-82): loop index `word_offset` starts at `X86_IDT_VECTORS / 32 = 8` and decrements down to `0` (max byte offset `7 * 16 = 0x70`), returning `-1` when all zero and `0..255` otherwise.
- Checked `vlapic_mmio_read` (621-653) and `vlapic_mmio_write` (917-964): architectural range check `vlapic_range` (1071-1079) ensures `addr - vlapic_base_address(vlapic) < PAGE_SIZE`, so 64-to-32-bit narrowing of `offset` does not truncate architecturally; `(alignment + len) <= 4` and `offset <= APIC_TDCR + 3` / `APIC_TDCR` bound `len` in `{1, 2, 4}` (enforced by `hvmemul_do_io` power-of-2 size check at `emulate.c:236`) and ensure unsigned shifts `alignment * 8` stay in `{0, 8, 16, 24}` with `0xffU` / `0xffffU` masks (no shift UB).
- Checked `guest_rdmsr_x2apic` (655-695) and `guest_wrmsr_x2apic` (985-1069): unsigned `reg = msr - MSR_X2APIC_FIRST` checked against `sizeof(readable) * 8` (64 bits, covering `0x000..0x3f0`); `offset = (msr - MSR_X2APIC_FIRST) << 4` in `guest_wrmsr_x2apic` is bounded by `MSR_X2APIC_FIRST..MSR_X2APIC_LAST` (`0x800..0xbff`, `msr.c:566`) and switched on explicit register constants.
- Checked `vlapic_reg_write` (790-915): LVT mask lookup `(reg - APIC_LVTT) >> 4` (879) only executes for the 6 explicit cases `APIC_LVTT..APIC_LVTERR` (`0x320..0x370`), yielding indices `0..5` into `vlapic_lvt_mask[VLAPIC_LVT_NUM = 6]`.
- Checked timer arithmetic in `vlapic_get_tmcct` (557-581), `vlapic_set_tdcr` (583-595), `vlapic_update_timer` (717-788), and `vlapic_tdt_msr_set` (1209-1269): `vlapic_set_tdcr` always writes `hw.timer_divisor = 1 << (val & 7)` in `{1, 2, 4, 8, 16, 32, 64, 128}` (never zero); `vlapic_get_tmcct` guards `counter_passed %= tmict` with `if ( tmict && vlapic->timer_last_update )`; `vlapic_update_timer` max product `UINT32_MAX * 10 * 128 * 128 ~= 7.04e14` cannot overflow `uint64_t`; `vlapic_tdt_msr_set` clamps negative signed `delta` to `0` (`max_t(int64_t, delta, 0)`) and any `NOW() + delta` signed wrap in `create_periodic_time` is popped once immediately by `timer_softirq_action` (`timer.c:504,511`) without passing a negative deadline to `reprogram_timer` (`timer.c:535`).
- Checked `vlapic_lowest_prio` (385-414): `round_robin_prev_vcpu` is `u8` (`irq.h:67`) and `HVM_MAX_VCPUS` is `128`, so `vcpu_id` never truncates; `d->vcpu` and `d->vcpu[old]` NULL-checked at line 394.
- Checked `vlapic_init_sipi_one` (299): `reset_cs = (icr & 0xffu) << 8` fits `uint16_t`.
- Checked `vlapic_reset` (1477): `(v->vcpu_id * 2) << 24` with `vcpu_id <= 127` shifts `0xfe << 24` (fits 32-bit `APIC_ID`, stored as `uint32_t`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all guest-indexed lookups in `vlapic.c:1-1479` against Xen's own nospec convention in `guest_rdmsr_x2apic` (684), `vlapic_reg_write` (879), `guest_wrmsr_x2apic` (1066), `vioapic.c:126,229`, `hpet.c:126,454,496`, and `vmsi.c:366,431,441`:
  - `guest_rdmsr_x2apic` (684): uses `array_index_nospec(reg, sizeof(readable) * 8)`.
  - `vlapic_reg_write` (879): uses `array_access_nospec(vlapic_lvt_mask, (reg - APIC_LVTT) >> 4)`.
  - `guest_wrmsr_x2apic` (1066): passes `array_index_nospec(offset, PAGE_SIZE)` to `vlapic_reg_write`.
  - `vlapic_apicv_write` (966-983): caller `vmx_handle_apic_write` (`vmx.c:4164`) applies data-dependent mask `exit_qualification & 0xfff`, keeping `offset & ~0xf` within the 4096-byte `regs_page` even speculatively.
  - `vlapic_mmio_read` (621-653): computes `unsigned int offset = address - vlapic_base_address(vlapic)` from guest GPA and passes `offset & ~0xf` to `vlapic_read_aligned` -> `vlapic_get_reg` (`&vlapic->regs->data[offset]`) after branch checks in `vlapic_range` (1078) and line 636, with NO `array_index_nospec` or `evaluate_nospec` anywhere in `hvm_find_io_handler`, `hvm_mmio_accept`, `vlapic_range`, or `vlapic_mmio_read`.
  - `vlapic_mmio_write` (917-964): computes `offset = (address - vlapic_base_address(vlapic)) & ~0xf` and passes it without `array_index_nospec` to `vlapic_read_aligned` (942, sub-dword RMW read from `&vlapic->regs->data[offset]`) and `vlapic_reg_write` (960, unlike `guest_wrmsr_x2apic:1066`).
- Leads produced: `X44-0053-02`.

## c. Guest memory double fetch / `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked the entire chunk for guest-memory access primitives: none of `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`, or `hvm_copy_*` are called in `vlapic.c:1-1479`.
- Checked `vlapic->regs` ownership: `vlapic->regs_page` is allocated with `MEMF_no_owner` (`vlapic.c:1695`) and is not directly guest-mapped in guest P2M (only exposed through VMCS `VIRTUAL_APIC_PAGE_ADDR` on APICv).
- Checked non-atomic double reads of `vlapic->regs->data`:
  - `vlapic_find_highest_vector` (78, 81) reads `word[word_offset*4]` twice; when called cross-vCPU via `vlapic_lowest_prio` -> `vlapic_get_ppr` -> `vlapic_find_highest_isr`, a concurrent EOI clearing the top word can yield `(word_offset * 32) - 1`, which remains within `0..255` and affects only intra-guest lowest-priority tie-breaking.
  - `vlapic_match_logical_addr` (219, 232) reads `APIC_DFR` twice only when logging a rate-limited guest warning.
- Leads produced: none.

## d. Locking, RCU, races with vCPU/domain teardown, and use-after-free
- Checked `vlapic_error` (105-135) and `vlapic_reg_write(APIC_ESR)` (802-805): lockless `test_and_set_bit` / `set_bit` / `xchg` on `vlapic->hw.pending_esr` (eliminating `esr_lock` and XSA-462 deadlock).
- Checked `vlapic_set_irq` (149-171): atomic `set_bit`/`clear_bit`/`test_and_set_bit` on `APIC_TMR`/`APIC_IRR`; `vmx_update_eoi_exit_bitmap` and `vmx_deliver_posted_intr` use atomic bitops and `cmpxchg`, safe for concurrent cross-vCPU calls.
- Checked `vlapic_init_sipi_one` (272-311), `vlapic_init_sipi_action` (313-334), and `vlapic_ipi` (494-555):
  - `vlapic_init_sipi_one` pauses `target` before taking recursive `domain_lock` (`APIC_DM_INIT`) or calling `hvm_vcpu_reset_state` (takes `domain_lock` internally, `APIC_DM_STARTUP`), serialising concurrent INIT/SIPI tasklets targeting the same vCPU.
  - `vlapic_do_init` calls `destroy_periodic_time(&vlapic->pt)` under `domain_lock` from `vlapic_init_sipi_one:293`; verified `vpt.c` never acquires `domain_lock`, so no lock-order inversion exists with `pt_migrate`/`tm_lock`/`timer_lock`.
  - `vlapic_destroy` (`vlapic.c:1725`) calls `tasklet_kill(&vlapic->init_sipi.tasklet)` before freeing `regs_page`.
  - In `vlapic_ipi` (509-517), `vcpu_pause_nosync` does not immediately deschedule `current`; when invoked inside the `hvm_process_io_intercept` (`intercept.c:156-194`) `REP` loop via sub-dword `vlapic_mmio_write` to `APIC_ICR`, subsequent loop iterations re-enter `vlapic_ipi` on the same pCPU while `vlapic->init_sipi.icr` is still non-zero and `init_sipi.tasklet` has not yet run (tracked under `X44-0053-01` via class `h`).
- Checked `vlapic_adjust_i8259_target` (1313-1331): concurrent updates to `d->arch.hvm.i8259_target` always store valid domain vCPU pointers; `pt_adjust_global_vcpu_target` takes per-timer locks (`vpit->lock`, `vrtc.lock`, `vhpet.lock`).
- Checked `vlapic_accept_irq(APIC_DM_NMI)` (358-371): checks `v->is_initialised` under `domain_lock` before clearing `_VPF_down`.
- Leads produced: `X44-0053-01` (re-entry before deschedule in `vlapic_mmio_write` -> `vlapic_ipi`).

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grant maps)
- Checked every function in `vlapic.c:1-1479`: no page, domain, RCU, or grant reference counts are acquired or released in this chunk (`regs_page` lifecycle is in `vlapic_init`/`vlapic_destroy` outside lines 1-1479).
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `guest_wrmsr_apic_base` (1109-1199): all `X86EMUL_EXCEPTION` returns (lines 1115, 1120, 1163, 1169, 1185) occur strictly before any state mutation (`vlapic_reset`, `hw.disabled`, `hw.apic_base_msr`, `set_x2apic_id`, `hvm_update_vlapic_mode`).
- Checked `guest_wrmsr_x2apic` (985-1069): all `X86EMUL_EXCEPTION` returns occur before `vlapic_set_reg(APIC_ICR2, ...)` and `vlapic_reg_write`.
- Checked `vlapic_apicv_write` (966-983): returns `X86EMUL_UNHANDLEABLE` before `vlapic_reg_write` if `offset != APIC_SELF_IPI` in x2APIC mode.
- Checked `vlapic_init_sipi_one` (272-311): `vcpu_pause(target)` (274) has no early return before `vcpu_unpause(target)` (310); `domain_lock` (289) is always matched by `domain_unlock` (294).
- Checked `vlapic_ipi` (494-555): `cpu_raise_softirq_batch_begin` (543) is always matched by `cpu_raise_softirq_batch_finish` (551).
- Leads produced: none.

## g. Hypercall continuations and preemption / unbounded work
- Checked all loops in `vlapic.c:1-1479`:
  - `vlapic_find_highest_vector` (78): at most 8 iterations.
  - `vlapic_init_sipi_action` (325), `vlapic_lowest_prio` (397), `vlapic_ipi` (544), `vlapic_adjust_i8259_target` (1320): iterate over domain vCPUs, bounded by `HVM_MAX_VCPUS = 128`. `vlapic_init_sipi_action` runs in idle-vCPU scheduled tasklet context (`tasklet_init`), not softirq/hardirq context, and HVM `vcpu_reset` does no page-table walk.
  - `vlapic_EOI_set` (430): bounded to at most 2 iterations (`missed_eoi = false` at line 456).
  - `vlapic_reg_write` (833) and `vlapic_do_init` (1434, 1455): fixed 6 or 8 iterations.
  - `vlapic_update_timer` (761) and `vlapic_tdt_msr_set` (1236, 1250): periodic timers are clamped to >= 100 us in `create_periodic_time` (`vpt.c:512`), and TDT timers are one-shot (`period = 0`).
- Leads produced: none.

## h. `ASSERT()` (absent in release builds), `BUG()`, `BUG_ON()`, `WARN()`, `domain_crash()`, `panic()`
- Enumerated every instance in `vlapic.c:1-1479`:
  - `vlapic.c:292` (`vlapic_init_sipi_one`): `ASSERT(!rc)` after `vcpu_reset(target)`. Verified `arch_vcpu_reset` (`xen/arch/x86/domain.c:1647-1661`) always returns `0` for HVM/PVH vCPUs (`!is_pv_vcpu(v)`).
  - `vlapic.c:305` (`vlapic_init_sipi_one`): `default: BUG()`. Unreachable because `init_sipi.icr` is only assigned inside `case APIC_DM_INIT:` / `case APIC_DM_STARTUP:` (`vlapic.c:507-515`).
  - `vlapic.c:375` (`vlapic_accept_irq`): `case APIC_DM_INIT: case APIC_DM_STARTUP: BUG()`. Unreachable because sole caller `vlapic_ipi` handles both modes in lines 507-518 and breaks before calling `vlapic_accept_irq`.
  - `vlapic.c:380` (`vlapic_accept_irq`): `domain_crash(v->domain)` on `APIC_DM_EXTINT` (`0x700`) in ICR. Reachable only by the guest itself (crashes attacker's own domain).
  - `vlapic.c:511` (`vlapic_ipi`): `WARN(); /* should be impossible but don't BUG, just in case */`. **Reachable by an untrusted HVM/PVH guest** via sub-dword `REP STOSW`/`REP STOSB`/`REP MOVSW`/`REP MOVSB` writes to `APIC_ICR` (`0xfee00300`), which loop in `hvm_process_io_intercept` (`intercept.c:156-194`) and call `vlapic_mmio_write` -> `vlapic_reg_write` -> `vlapic_ipi` up to 4 times before `vcpu_pause_nosync` deschedules `current`. In release builds (`CONFIG_DEBUG` unset), `WARN()` (`BUGFRAME_warn`, `xen/common/bug.c:68-71`) emits unratelimited `printk` + `show_execution_state(regs)` stack dumps and can be looped continuously.
  - `vlapic.c:678` (`guest_rdmsr_x2apic`) and `vlapic.c:991` (`guest_wrmsr_x2apic`): `ASSERT(v == current)`, enforced by `guest_rdmsr` (`msr.c:257`) and `guest_wrmsr` (`msr.c:567`).
  - `vlapic.c:1278` (`__vlapic_accept_pic_intr`): `ASSERT(has_vpic(d))`, enforced by both callers `vlapic_accept_pic_intr` (1301) and `vlapic_adjust_i8259_target` (1317).
- Leads produced: `X44-0053-01`.

## i. Uninitialized data copied to a guest
- Checked `vlapic_mmio_read` (621-653): `result` is initialized to `0` at line 627 and always written to `*pval` at line 651; `vlapic->regs` page is zeroed by `clear_page` in `vlapic_init` (1706).
- Checked `guest_rdmsr_x2apic` (655-695): `high` is initialized to `0` at line 670 and `*val` is always written before returning `X86EMUL_OKAY` at line 692.
- Checked `vlapic_tdt_msr_get` (1201-1207): returns `0` or zero-initialized `hw.tdt_msr`.
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- No 32-bit compat hypercall structs exist in `vlapic.c:1-1479`.
- Checked PV vs HVM vs PVH: PV domains cannot enter `vlapic.c` (`guest_rdmsr`/`guest_wrmsr` check `is_hvm_domain(d)` at `msr.c:257,567`). PVH domUs always have `X86_EMU_LAPIC` (`has_vlapic(d) == true`, enforced by `emulation_flags_ok` at `xen/arch/x86/domain.c:783-785`), and lack `vpic`/`vioapic`/`vpit`; all PIC/IOAPIC paths (`__vlapic_accept_pic_intr`, `vlapic_accept_pic_intr`, `vlapic_adjust_i8259_target`) check `has_vpic(d)` and `has_vioapic(d)`.
- Checked `vlapic_tdt_msr_get` (1201-1207): omits `vlapic_hw_disabled` check (unlike `vlapic_tdt_msr_set:1214`), but cannot NULL-dereference `vlapic->regs` because `emulation_flags_ok` requires `X86_EMU_LAPIC` for every HVM and PVH domain.
- Checked cross-vCPU accesses (`vlapic_lowest_prio`, `vlapic_match_dest`, `vlapic_init_sipi_action`, `vlapic_set_irq`, `vlapic_accept_irq`): target state reads/writes are either atomic bitops, paused-vCPU resets under `domain_lock`, or bounded intra-guest priority comparisons.
- Checked `scope.tsv` reachability note: confirmed HVM and PVH qubes reach 44/46 functions, while 2/46 (`vlapic_set_ppr` in nested VMX and `is_vlapic_lvtpc_enabled` in vPMU) are unreachable under Qubes defaults; PV stub domains do not execute `vlapic.c` directly, though a stub domain can invoke `vlapic_set_irq`, `vlapic_match_dest`, and `vlapic_lowest_prio` indirectly via `dm_op` IRQ/MSI injection targeting its HVM guest.
- Leads produced: none.

## k. XSM checks for stub domain or driver domain
- `vlapic.c:1-1479` contains no hypercall/domctl/sysctl/dm_op entry points and makes no privileged cross-domain state changes; all functions operate on the calling guest's own domain (or on a target HVM domain's virtual IRQ state after XSM checks already completed in `dm_op`/passthrough callers).
- Leads produced: none.

## l. Chunk's own XSA history (`xsa-history.tsv`: XSA-45, XSA-108, XSA-462)
- **XSA-45** (`4939f9a6dee4`, `vcpu_reset` preemptibility): checked `vlapic_init_sipi_one:291` (`rc = vcpu_reset(target); ASSERT(!rc);`). `arch_vcpu_reset` (`xen/arch/x86/domain.c:1647-1661`) only performs preemptible page-table teardown for PV vCPUs and unconditionally returns `0` for HVM/PVH vCPUs; fix is complete.
- **XSA-108** (`8d0a20587e4e`, x2APIC MSR OOB reads into `vlapic->regs`): checked `guest_rdmsr_x2apic` (655-695) and `guest_wrmsr_x2apic` (985-1069). Both enforce strict allowlists and apply `array_index_nospec`. However, checking the sibling xAPIC MMIO accessors (`vlapic_mmio_read` and `vlapic_mmio_write`) found that neither applies `array_index_nospec` on the guest-controlled MMIO `offset` before indexing `vlapic->regs->data[]` (`X44-0053-02`).
- **XSA-462** (`c42d9ec61f6d`, `vlapic_error` recursion/deadlock on illegal LVTERR vector): checked `vlapic_error` (105-135). In `r44`, `esr_lock` is replaced with lockless atomic `test_and_set_bit` / `set_bit` on `hw.pending_esr`, and `APIC_VECTOR_VALID(lvterr)` (`((lvterr) & 0xff) >= 16`) is verified before calling `vlapic_set_irq`; no recursion or deadlock remains.
- Leads produced: `X44-0053-02` (same OOB-index class as XSA-108, speculative variant on xAPIC MMIO).
