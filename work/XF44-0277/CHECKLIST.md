# Bug-Class Checklist for chunk X44-0277

Covers all 6 reclassified G-class functions in `xen/arch/x86/hpet.c` (`ns2ticks`, `hpet_next_event`, `reprogram_hpet_evt_channel`, `handle_hpet_broadcast`, `hpet_broadcast_enter`, `hpet_broadcast_exit`) and the whole-chunk pass across `xen/arch/x86/gdbsx.c` and `xen/arch/x86/hpet.c` against items (a)–(l) of `XEN-FINDER.template.md`.

- **a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound):**
  - **FOUND (`LEAD X44-0277-01`)** in `ns2ticks()` (`hpet.c:118-124`) and `reprogram_hpet_evt_channel()` (`hpet.c:142-181`): `delta = expire - now` from guest-controlled `timer_deadline` has no upper bound; `((uint64_t)nsec * factor) >> 32` overflows 64 bits for `delta >= ceil(2^64 / ch->mult)` (~43–430 s), makes `if ( delta > UINT32_MAX )` dead code, and wraps to `0`, causing an infinite loop in `do { ret = hpet_next_event(delta, ch->idx); delta += delta; } while ( ret && force );` with IRQs off and `ch->lock` held.
  - Checked `hpet_next_event()` (`hpet.c:126-140`): `cmp` and `cnt` are `uint32_t`; `(uint32_t)(cmp + 2 - cnt)` handles 32-bit counter wraparound cleanly.
  - Checked `div_sc()` (`hpet.c:107-111`, boot-only): `(uint64_t)ticks << 32` would shift out top bits only if `hpet_rate >= 2^32` Hz (~4.295 GHz; `hpet_setup` allows up to 10 GHz), not guest-reachable.
  - Checked `dbg_rw_guest_mem()` (`gdbsx.c:123`, dom0-only): `len` is `unsigned int` (<= `UINT32_MAX < LONG_MAX` on x86_64), so `min_t(long, PAGE_SIZE - (addr & ~PAGE_MASK), len)` stays in `[1, PAGE_SIZE]` and cannot overflow the mapped page.
  - Checked `hpet_get_channel()` (`hpet.c:445-452`): `num_hpets_used <= 32`, so `next + num_hpets_used <= 63` cannot overflow.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - Checked all array accesses in the 6 G-class functions (`hpet.c`): `per_cpu(timer_deadline, cpu)`, `per_cpu(cpu_bc_channel, cpu)`, `hpet_events[cpu]`, `HPET_Tn_CMP(ch->idx)` all index by physical CPU ID or boot-assigned channel index (`ch->idx < 32`), never by a guest-controlled value.
  - Checked `gdbsx.c` (dom0-only): `gdbsx_domctl()` uses `domain_vcpu()` (`include/xen/sched.h:1091`), which applies `array_index_nospec()`.

- **c. Guest memory double-fetch, unchecked handles, `copy_from_guest` / `copy_to_guest`:**
  - The 6 G-class functions in `hpet.c` do not access guest memory directly (`per_cpu(timer_deadline, cpu)` is a per-CPU Xen variable, read via `ACCESS_ONCE` in `handle_hpet_broadcast`).
  - In `gdbsx.c` (dom0-only): `dbg_rw_guest_mem()` (`gdbsx.c:138-143`) uses `copy_from_guest` / `copy_to_guest` (which perform `access_ok` checks on PV dom0 handles) on `guest_handle_from_ptr(iop->uva, void)`, but ignores their return values (silent zero-fill on fault on write, silent success on read fault — non-memory-safety error-handling bug noted in `LEDGER.tsv`). `dbg_pv_va2mfn()` (`gdbsx.c:102-108`) walks PV guest page tables without `_PAGE_PRESENT`/owner/refcount checks (`LEAD X44-0277-02`, `code-note`).

- **d. Locking, RCU, teardown races, use-after-free:**
  - Checked `hpet_broadcast_enter()` / `hpet_broadcast_exit()` / `hpet_attach_channel()` / `hpet_detach_channel()` / `set_channel_irq_affinity()` / `handle_hpet_broadcast()`:
    - `ch->lock` serializes `ch->next_event`, `ch->cpu`, and `set_channel_irq_affinity()` across CPUs; IRQs are disabled when taking `ch->lock` in `hpet_broadcast_enter()`, `hpet_attach_channel()`, `hpet_detach_channel()`, and `handle_hpet_broadcast()`, preventing lock-inversion deadlocks with the HPET IRQ handler.
    - `hpet_detach_channel()` symmetrically restores IRQs and unlocks `ch->lock` on all three branches (`cpu != ch->cpu`, empty `ch->cpumask`, and handoff to `next`).
    - Lock-order `ch->lock` -> `desc->lock` in `set_channel_irq_affinity()` is consistent; `hpet_msi_mask`/`unmask` hold `desc->lock` and never acquire `ch->lock`.
    - No UAF: `hpet_events` is boot-allocated (`__read_mostly`) and never freed at runtime.
    - Consequence of `LEAD X44-0277-01`: `hpet_broadcast_enter()` holds `ch->lock` with IRQs off while `reprogram_hpet_evt_channel()` spins forever, deadlocking any CPU acquiring `ch->lock`.
  - In `gdbsx.c` (dom0-only): `gdbsx_guest_mem_io()` does not require `d` to be paused and `dbg_pv_va2mfn()` walks PV page tables without holding page references (`LEAD X44-0277-02`, `code-note`).

- **e. Reference counts (`get_page`/`put_page`, `get_gfn`/`put_gfn`, `rcu_lock_domain`):**
  - `hpet.c` does not manage domain or page references.
  - In `gdbsx.c` (dom0-only): `dbg_hvm_va2mfn()` properly balances `get_gfn()` with `put_gfn()` on `INVALID_MFN` error (`gdbsx.c:45-49`) and in `dbg_rw_guest_mem()` (`gdbsx.c:146-147`). `dbg_pv_va2mfn()` takes no `get_page()` references on mapped MFNs (`LEAD X44-0277-02`, `code-note`).

- **f. Error paths leaving state half-updated:**
  - **FOUND (`LEAD X44-0277-04`, `code-note`)** in `hpet_fsb_cap_lookup()` (`hpet.c:399-427`) + `hpet_broadcast_init()` (`hpet.c:599-607`) + `hpet_broadcast_resume()` (`hpet.c:661-694`): failed HPET broadcast initialization leaves `hpet_events` non-NULL with `num_hpets_used == 0` and `hpet_events[0].msi.irq >= 0` (`0` or destroyed IRQ), leading to a NULL pointer dereference in `hpet_msi_write()` / `__hpet_setup_msi_irq()` on S3 resume. Also, `hpet_setup_msi_irq()` (`hpet.c:353-355`) assigns `desc->handler = &hpet_msi_type` before `request_irq()`, so boot OOM in `request_irq()` causes `destroy_irq()` -> `hpet_msi_mask()` to dereference NULL `desc->action`.
  - Checked `hpet_setup()` (`hpet.c:919-923`): `hpet_boot_cfg` allocation failure (`NULL`) is handled safely by `hpet_resume(NULL)` and `hpet_disable()`.

- **g. Hypercall continuations and preemption:**
  - `hpet.c` is not a hypercall handler; however, `LEAD X44-0277-01` creates a non-preemptible infinite loop with IRQs off inside `reprogram_hpet_evt_channel(..., force=1)` reachable indirectly via guest timer hypercalls + idle C-state entry.
  - In `gdbsx.c` (dom0-only): `dbg_rw_guest_mem()` loops over `uint32_t len` bytes (up to 4 GiB) without preemption, but only dom0 can invoke `XEN_DOMCTL_gdbsx_guestmemio`.

- **h. Checks that exist only as `ASSERT()` (absent in release builds) and guest-reachable `BUG()`/`panic()`:**
  - Checked every `ASSERT()` / `ASSERT_UNREACHABLE()` in `hpet.c` (`# CONFIG_DEBUG is not set`):
    - `reprogram_hpet_evt_channel()` (`hpet.c:153,164`): `if ( unlikely(expire <= 0) ) { ASSERT_UNREACHABLE(); return -ETIME; }` safely returns `-ETIME` in release builds; `ASSERT(expire != STIME_MAX)` is upheld because `timer_softirq_action()` turns `STIME_MAX` into `0` (`timer.c:535`), `hpet_broadcast_enter()` returns on `deadline == 0` (`hpet.c:741`), and `handle_hpet_broadcast()` skips `next_event == STIME_MAX` (`hpet.c:226`).
    - `set_channel_irq_affinity()` (`hpet.c:471,503-507`), `hpet_attach_channel()` (`hpet.c:518`), `hpet_detach_channel()` (`hpet.c:540`), `hpet_broadcast_enter()` (`hpet.c:747`): all invariants hold in release builds (IRQs disabled on entry; `cpu_bc_channel` set by attach before detach).
  - Checked `gdbsx.c`: `ASSERT_UNREACHABLE()` at `gdbsx.c:240` is followed by `ret = -ENOSYS;` (safe in release builds).

- **i. Uninitialized data copied to a guest:**
  - `hpet.c` copies nothing to guests.
  - `gdbsx.c` (dom0-only): `XEN_DOMCTL_gdbsx_domstatus` (`gdbsx.c:219-238`) leaves `domctl->u.gdbsx_domstatus.vcpu_ev` unchanged when no vCPU has `gdbsx_vcpu_event != 0`, which only returns dom0's own input buffer back to dom0.

- **j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs:**
  - `hpet.c` `LEAD X44-0277-01`: `VCPUOP_set_singleshot_timer` works identically for 64-bit HVM, 64-bit PVH, 32-bit HVM compat (`common/compat/domain.c:119`), and PV64 stubdoms (and `do_set_timer_op` works for PV64/compat too).
  - `gdbsx.c` (`code-note` `LEAD X44-0277-02` & `03`): `dbg_hvm_va2mfn()` and `dbg_pv_va2mfn()` both hardcode `dp->vcpu[0]` without NULL checks (`dp->vcpu` / `dp->vcpu[0]`).

- **k. XSM checks (stub domain / driver domain privilege boundaries):**
  - Verified `do_domctl()` (`common/domctl.c:550`) enforces `xsm_domctl(XSM_PRIV, d, op)` for all four `XEN_DOMCTL_gdbsx_*` subops and for `XEN_DOMCTL_setdebugging`. With `!CONFIG_XSM` (Qubes default), `XSM_PRIV` strictly permits only `is_control_domain(current->domain)` (dom0), blocking stub domains (`XSM_DM_PRIV`) and driver domains.
  - Verified `rtc_guest_write()` (`arch/x86/time.c:1522`) gates `pv_rtc_handler` (`handle_rtc_once`) behind `ioports_access_permitted(currd, port - 1, port)` for physical RTC ports `0x70-0x71`, and `XEN_DOMCTL_ioport_mapping` (`arch/x86/domctl.c:719`) requires the caller itself to hold permission for the mapped physical ports, so neither stub domains nor driver domains can reach `handle_rtc_once()`.

- **l. Chunk XSA history:**
  - `xsa-history.tsv` records no prior XSAs for `xen/arch/x86/gdbsx.c` or `xen/arch/x86/hpet.c` (`xen/arch/x86/hvm/hpet.c` had XSA-261, which is guest-emulated vHPET in a different chunk).
