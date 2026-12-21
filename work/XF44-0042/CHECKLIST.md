# Bug-Class Checklist — Chunk X44-0042 (`r44`)

Scope: `xen/arch/x86/hvm/rtc.c:1-928` (27 functions) and `xen/arch/x86/hvm/stdvga.c:1-114` (4 functions).

## Scope and Reachability Check (`scope.tsv`)

- `scope.tsv` states: "reached by every HVM or PVH qube".
- Code check: `rtc_init()` (`rtc.c:848`) returns early when `!has_vrtc(d)` (`X86_EMU_RTC`), and `stdvga_init()` (`stdvga.c:94`) returns early when `!has_vvga(d)` (`X86_EMU_VGA`). In `tools/libs/light/libxl_x86.c:10-17`, `LIBXL_DOMAIN_TYPE_HVM` sets `XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI` (enabling both), whereas `LIBXL_DOMAIN_TYPE_PVH` sets only `XEN_X86_EMU_LAPIC`.
- Therefore PVH AppVMs do not reach `rtc.c` (beyond early `!has_vrtc(d)` returns in `rtc_init`/`rtc_deinit`/`rtc_migrate_timers`) or `stdvga.c` (beyond `!has_vvga(d)` in `stdvga_init`). Reachability under Qubes OS defaults is HVM qubes (including PCI driver domains such as `sys-net` and `sys-usb`, forced to `virt_mode="hvm"` in `qubes/vm/qubesvm.py:261-263`) and their stub domains (`rtc_reset()` via `HVM_PARAM_ACPI_S_STATE=3`, and buffered ioreq ring consumption for `stdvga_mem_write()`).

## Per-Class Pass

### a. Sizes, counts, and indices from a guest
- Checked `rtc_timer_update()` (`rtc.c:133-159`): `period_code` is masked to `0..15` (`RTC_RATE_SELECT`); `1 << (period_code - 1)` is bounded to `1..16384` (`period` in `30518..500000000` ns, clamped to `>= 100000` ns in `create_periodic_time()` at `vpt.c:512-518`); `delta` stays in `(0, 10^9]` ns.
- Checked `check_for_pf_ticks()` (`rtc.c:111-119`): guards `s->period == 0` before division; `s->period` is always `0` or `[30518, 500000000]`.
- Checked `check_update_timer()` (`rtc.c:190-208`) and `update_in_progress()` (`rtc.c:642-646`): `get_localtime_us(d) % USEC_PER_SEC` is unsigned in `[0, 999999]`; branch at `>= USEC_PER_SEC - 244` prevents underflow.
- Checked `to_bcd()` (`rtc.c:248-254`), `from_bcd()` (`rtc.c:256-262`), `convert_hour()` (`rtc.c:268-280`), and `alarm_timer_update()` (`rtc.c:283-456`): `from_bcd()` returns `0..255` (binary) / `0..165` (BCD) and `convert_hour()` returns `0..127` in 24h binary mode; checked all alarm branches exhaustively across boundary inputs (`next_alarm_sec` is bounded to `[1, 468851]`, so `(next_alarm_sec - 1) * NS_PER_SEC + next_update_time` cannot underflow or overflow).
- Checked `rtc_ioport_write()` (`rtc.c:482-494`), `rtc_ioport_read()` (`rtc.c:659-699`), and `handle_rtc_io()` (`rtc.c:714-725`): `bytes != 1` is rejected; write `data` is narrowed via `(uint8_t)*val` and masked with `0x7f` for port `0x70`; architectural check `s->hw.cmos_index >= RTC_CMOS_SIZE` bounds `s->hw.cmos_data[14]`.
- Checked `rtc_set_time()` (`rtc.c:585-604`): `mktime()` (`arch/x86/time.c:1235-1251`) uses pure unsigned arithmetic with no array indexing; `after` stays within ~year 1999..2278 and `before` tracks `get_localtime(d)`, keeping `d->time_offset.seconds` bounded.
- Checked `stdvga_mem_accept()` (`stdvga.c:76-79`) and `stdvga_mem_write()` (`stdvga.c:49-67`): requires `p->count == 1`, `!p->data_is_ptr`, `p->dir == IOREQ_WRITE`, `ioreq_mmio_first_byte(p) >= 0xa0000`, and `ioreq_mmio_last_byte(p) < 0xc0000`; x86 `paddr_t` (<=52-bit) with `size >= 1` (`emulate.c:292`) prevents 64-bit wrap.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in `rtc.c` and `stdvga.c`.
- `stdvga.c` has no array accesses.
- In `rtc.c`, all fixed-register accesses use compile-time constants (`RTC_SECONDS`..`RTC_REG_D`), except `s->hw.cmos_data[s->hw.cmos_index]` in `rtc_ioport_write()` (`rtc.c:488-518`) and `rtc_ioport_read()` (`rtc.c:659-699`).
- Both functions compare the guest-written index `s->hw.cmos_index` (`0..127` from port `0x70`) against `RTC_CMOS_SIZE` (`14`) via a conditional branch and then index `s->hw.cmos_data[s->hw.cmos_index]` without `array_index_nospec()`, whereas `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in Qubes `xen/.config:70` and Xen applies `array_index_nospec()` to the same index/data register pattern in `vioapic.c:126,229`, `hpet.c:121,126,132,454,496`, `vlapic.c:684,1066`, `vmsi.c:366,431,441`, and `dm.c:382,671`.
- Leads: `X44-0042-01`.

### c. Guest memory double fetch and guest handle copies
- Checked both `rtc.c` and `stdvga.c`: neither file calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or reads guest memory directly; guest inputs arrive as decoded scalar register values (`port`, `bytes`, `val`, `addr`, `size`, `data`) via `hvm_process_io_intercept()`, and `stdvga_mem_accept()` explicitly rejects `p->data_is_ptr` (`stdvga.c:76`).
- Leads: none.

### d. Locking, lock ordering, dropped locks, RCU, teardown races, and use-after-free
- Checked `s->lock` (`vrtc.lock`) across all 27 functions of `rtc.c` and external callers (`vpt.c:628`).
- Lock hierarchy checked: `s->lock` -> `d->arch.hvm.irq_lock` (`rtc_update_irq` at `rtc.c:77-78`, `rtc_ioport_read` at `rtc.c:692`); `s->lock` -> `pl_time->pt_migrate` -> `pt_vcpu_lock` (`rtc_timer_update` at `rtc.c:158,169`, `rtc_ioport_write` at `rtc.c:557`, `vpt.c:628-630`); `s->lock` -> `wc_lock` (`rtc_set_time` at `rtc.c:602`, `rtc_load` at `rtc.c:792`); `s->lock` -> `srv->bufioreq_lock` (`rtc_set_time` -> `send_timeoffset_req` -> `ioreq_send_buffered`). `rtc_pf_callback` (`rtc.c:87`) is invoked in `vpt.c:422,473` after `pt_vcpu_unlock`. No lock inversion found.
- Checked temporary `s->lock` release/reacquire around `set_timer()` in `check_update_timer()` (`rtc.c:198-201,210-213`) and `alarm_timer_update()` (`rtc.c:451-454`):
  - Two racing guest vCPUs on port `0x71` can leave `update_timer`/`update_timer2`/`alarm_timer` armed despite a concurrent `RTC_SET=1` write; callbacks re-check `!(REG_B & RTC_SET)` under `s->lock`, so impact is limited to guest-visible RTC timing consistency.
  - Checked every caller after return: `rtc_update_timer2` (`rtc.c:243`, sets `RTC_UF` first so `check_update_timer` does not drop the lock), `rtc_alarm_cb` (`rtc.c:467`, sets `RTC_AF` first so `alarm_timer_update` does not drop the lock), `rtc_ioport_write` (`rtc.c:501,521,562,564`, only uses local `data`/`orig` after return), `rtc_ioport_read` (`rtc.c:693-695`, only clears `pt_dead_ticks` and writes local `ret` to `*val`), `rtc_load` (`rtc.c:800-801`, domain paused), `rtc_init` (`rtc.c:888`, domain initializing). No checked index or pointer is reused across the lock drop.
- Checked teardown: `rtc_deinit()` (`rtc.c:892-907`) checks `has_vrtc(d)`, `pl_time`, and `TIMER_STATUS_invalid`, runs `spin_barrier(&s->lock)`, and calls `destroy_periodic_time` + `kill_timer` without holding `s->lock`, in order (`update_timer`, `update_timer2`, `alarm_timer`), before `XFREE(d->arch.hvm.pl_time)` in `hvm.c:737,789`. In `hvm_domain_initialise` failure path (`hvm.c:724-737`), `XFREE(d->arch.hvm.irq)` runs before `rtc_deinit()`, but `RTC_REG_B` has `RTC_UIE == 0` so `rtc_update_timer2` cannot reach `hvm_isa_irq_*` even if `update_timer2` fires in the window.
- Checked `rtc_reset()` (`rtc.c:810-821`): does not acquire `s->lock`, but its only runtime caller `hvm_s3_suspend()` (`hvm.c:4044-4045,4067`) calls `domain_pause(d)` and `domain_lock(d)` first, and RTC timer callbacks do not access `s->pt` or `s->period`.
- Checked `rtc_update_clock()` (`rtc.c:909-919`): called under `rcu_read_lock(&domlist_read_lock)` (`arch/x86/time.c:1864-1870`) or `XEN_DOMCTL_settimeoffset` (`domctl.c:869`), so `pl_time` is guaranteed live.
- Checked `stdvga.c`: stateless handler; `ioreq_server_select` and `ioreq_send(..., 1)` rely on `domain_pause(d)` during server disable/destroy (`ioreq.c:719,1007`) and `s->bufioreq_lock` (`ioreq.c:1208`).
- Leads: none.

### e. Reference counts
- Checked all functions in `rtc.c` and `stdvga.c`: neither file acquires or releases page, domain, RCU domain-lookup, or grant references.
- Leads: none.

### f. Error paths leaving state half-updated
- Checked `rtc_ioport_write()` (`rtc.c:488-492`), `rtc_ioport_read()` (`rtc.c:659-663`), `handle_rtc_io()` (`rtc.c:714-719`), `rtc_load()` (`rtc.c:781-785`), `rtc_init()` (`rtc.c:848-864`), `stdvga_mem_write()` (`rtc.c:63-66`), `stdvga_init()` (`stdvga.c:94-103`): all error returns release `s->lock` when held and leave state consistent.
- Leads: none.

### g. Hypercall continuations, preemption, and unbounded work
- Checked all loops in `rtc.c` and `stdvga.c`: `rtc_init()` loops 8 times (`rtc.c:859`, dom0 hardware domain only); no other loops exist in either file.
- Checked transitive `gmtime()` loop (`xen/common/time.c:57-78`) reached via `rtc_set_time()` -> `d->time_offset.seconds`: guest-controlled date writes keep `get_localtime(d)` within ~year 1999..2278 (~308 loop iterations max).
- Checked periodic timer rate: `create_periodic_time()` clamps period `< 100000` ns to `100000` ns (`vpt.c:512-518`).
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `ASSERT(spin_is_locked(&s->lock))` in `rtc_update_irq` (`rtc.c:64`), `rtc_timer_update` (`rtc.c:129`), `check_update_timer` (`rtc.c:184`), `alarm_timer_update` (`rtc.c:291`), `rtc_set_time` (`rtc.c:583`), `rtc_copy_date` (`rtc.c:611`): verified every caller holds `s->lock`.
- Checked `ASSERT_UNREACHABLE()` in `stdvga_mem_read()` (`stdvga.c:44`): guarded by `stdvga_mem_accept()` rejecting `p->dir != IOREQ_WRITE` (`stdvga.c:76`), and even if reached in a release build it sets `*p_data = ~0` and returns `X86EMUL_UNHANDLEABLE`.
- Checked `BUG`/`BUG_ON`/`domain_crash`/`panic`: none in `rtc.c` or `stdvga.c`.
- Leads: none.

### i. Uninitialized data copied to a guest
- Checked `handle_rtc_io()` (`rtc.c:717,728`), `rtc_ioport_read()` (`rtc.c:655,704`), `hw_rtc_io()` (`rtc.c:828`), `stdvga_mem_read()` (`stdvga.c:45`): `*val` / `*p_data` initialized to `~0` or valid byte on all read paths.
- Checked `stdvga_mem_write()` (`stdvga.c:53-60`): designated initializer zeroes all fields of local `ioreq_t p`.
- Checked `rtc_save()` (`rtc.c:764`): `struct hvm_hw_rtc` (`public/arch-x86/hvm/save.h:483-491`) is 24 bytes with explicit `pad0` (zeroed by `xzalloc(struct pl_time)` in `hvm.c:634`) and no implicit struct padding, and is dom0-only (`XSM_PRIV`).
- Leads: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked `rtc.c` and `stdvga.c`: no compat hypercall argument translation; both files are HVM-only (`has_vrtc(d)` / `has_vvga(d)` exclude PV and PVH guests).
- Checked `update_domain_wallclock_time()` (`xen/common/time.c:106-113`) called by `rtc_set_time()`: handles `has_32bit_shinfo(d)` properly.
- Checked cross-vCPU effects: `rtc_migrate_timers()` (`rtc.c:744`) migrates timers on `vcpu_id == 0`; `rtc_timer_update()` targets `vrtc_vcpu(s)` (`pt_global_vcpu_target(d)`). Multi-vCPU races on `cmos_index` are serialized by `s->lock` (architecturally), with speculative bypass covered under (b).
- Leads: none.

### k. XSM checks for stub domains and driver domains
- Checked privileged paths in `rtc.c`: `rtc_save()` and `rtc_load()` are gated by `xsm_domctl(XSM_PRIV)` (`xsm/dummy.h:154`, dom0 only); `hw_rtc_io()` is gated by `is_hardware_domain(d)` (`rtc.c:852`, dom0 only); `rtc_update_clock()` is dom0-only (`XEN_DOMCTL_settimeoffset` / host wallclock update).
- Checked stub-domain-reachable path: `rtc_reset()` via `HVMOP_set_param` (`HVM_PARAM_ACPI_S_STATE=3`, `hvm.c:4275-4276`) pauses and locks `d` before resetting `s->pt` and is intended for the device model (`XSM_DM_PRIV`).
- Checked `stdvga.c`: no privileged hypercall entry points; `stdvga_mem_write()` forwards to the target domain's registered ioreq server.
- Leads: none.

### l. Chunk XSA history (`xsa-history.tsv`)
- `XSA-121` (`c9e57594e1ba`, `rtc.c:717`): initialized `*val = ~0` on `bytes != 1` in `handle_rtc_io()`. Checked `handle_rtc_io()`, `hw_rtc_io()`, `rtc_ioport_read()`, and `stdvga_mem_read()`: all read error paths initialize `*val` / `*p_data` to `~0`. Fix is complete.
- `XSA-503` (`52350da92619`, `rtc.c:650-735`): moved `s->hw.cmos_index >= RTC_CMOS_SIZE` inside `rtc_ioport_read()` under `s->lock` to fix a TOCTOU race with concurrent port `0x70` writes. Verified both `rtc_ioport_read()` and `rtc_ioport_write()` perform the architectural check under `s->lock`, and no other function in `rtc.c` indexes `cmos_data` with `cmos_index`. However, the fix added only a conditional branch without `array_index_nospec()`, leaving the Spectre v1 speculative OOB index gap on `s->hw.cmos_index` in both `rtc_ioport_read()` and `rtc_ioport_write()`.
- `XSA-463` (`eb7cd0593d`..`08ffd8705d`, `stdvga.c`): removed the entire in-Xen stdvga VRAM/register cache (`vram_page[]`, `sr[]`, `gr[]`, `lock`) and tightened `stdvga_mem_accept()` to reject reads, `p->data_is_ptr`, and `p->count != 1`. Verified none of the removed stateful caching remains in `stdvga.c`. Fix is complete.
- Leads: `X44-0042-01`.
