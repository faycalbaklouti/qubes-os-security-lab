# Chunk X44-0029 Bug-Class Checklist

Chunk: `X44-0029` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G`
Files: `xen/arch/x86/cpuid.c:1-544` (3 functions), `xen/arch/x86/emul-i8254.c:1-675` (24 functions)

## Reachability vs `scope.tsv`

- `xen/arch/x86/cpuid.c`: `scope.tsv` notes HVM/PVH emulation and guest CPUID reached by every HVM or PVH qube (with nested virtualization and vPMU off by default). Verified against code: `guest_cpuid` and `cpuid_hypervisor_leaves` are also reached by PV64 stub domains via forced `#UD` emulation (`emulate_forced_invalid_op`, `xen/arch/x86/pv/emul-inv-op.c:55`) and `x86emul_cpuid` (`xen/arch/x86/pv/emul-priv-op.c:1356`). `recheck_cpu_features` is host boot/hotplug/S3-resume only (not guest-reachable).
- `xen/arch/x86/emul-i8254.c`: `scope.tsv` states "reached by every HVM or PVH qube". Code check (`xen/arch/x86/domain.c:753-873`, `tools/libs/light/libxl_x86.c:9-23`) shows `X86_EMU_PIT` is set only for HVM domUs (`XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`) and PV dom0 (`domain.c:853`). Under Qubes defaults, PVH domUs get `emulation_flags = XEN_X86_EMU_LAPIC` (no `X86_EMU_PIT`, so `pit_init` skips handler registration) and PV64 stub domains get `emulation_flags = 0` (so `pv_pit_handler` returns `~0` at line 587). Thus PVH AppVMs and PV64 stub domains do not execute the PIT emulation logic (only `pv_pit_handler`'s early `!has_vpit()` check for PV64 stubdoms, and `pit_reset` indirectly if an HVM stubdom invokes `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE=3)` on its target HVM guest). Every HVM qube (e.g. `sys-net`, `sys-usb`, Windows/user HVMs) reaches the PIT and speaker I/O handlers directly.

## Bug-Class Pass

### a. Sizes, counts, and indices from a guest
- Checked `cpuid_hypervisor_leaves` (`cpuid.c:44-55`): `uint32_t idx = leaf - base` uses unsigned subtraction; `limit` is clamped to `[2, XEN_CPUID_MAX_NUM_LEAVES]` (5), and `idx > limit` returns before the `switch (idx)`, preventing any OOB or `default:` hit even when `leaf < base` (wraps to `>= 0xffffff00 > 5`).
- Checked `guest_cpuid` (`cpuid.c:187-256`): basic leaves `0..CPUID_GUEST_NR_BASIC-1`, subleaves for `0x4` (`ARRAY_SIZE(p->cache.raw)`), `0x7` (`min_t(uint32_t, p->feat.max_subleaf, ARRAY_SIZE(p->feat.raw)-1)`), `0xb` (`ARRAY_SIZE(p->topo.raw)`), `0xd` (`ARRAY_SIZE(p->xstate.raw)`), and extended leaves `0x80000000..0x80000000+CPUID_GUEST_NR_EXTD-1` (`(leaf & 0xffff) > min_t(uint32_t, p->extd.max_leaf & 0xffff, ARRAY_SIZE(p->extd.raw)-1)`). Even if `p->basic.max_leaf`, `p->feat.max_subleaf`, or `p->extd.max_leaf` were malformed, `min_t` with `ARRAY_SIZE - 1` prevents OOB in release builds.
- Checked `guest_cpuid` (`cpuid.c:281,464`): `v->vcpu_id * 2` is bounded by max vCPUs (`HVM_MAX_VCPUS = 128`), so `(v->vcpu_id * 2) << 24` stays within 8-bit APIC ID width without UB (`uint32_t` or `unsigned int` shift). Note `v->vcpu_id` is `int`, and for `vcpu_id <= 63` (`<= 127` APIC ID) `<< 24` does not overflow signed 32-bit; for `64 <= vcpu_id <= 127` `(int)(vcpu_id * 2) << 24` sets bit 31 (implementation-defined/UB in C99 on signed int, harmless in GCC two's complement on x86_64, no security impact).
- Checked `emul-i8254.c`:
  - `get_count` (lines 55-67): `muldiv64(delta, PIT_FREQ, SYSTEM_TIME_HZ)` uses `arch_muldiv64` (`mulq; divq`). Because `PIT_FREQ = 1193182 < SYSTEM_TIME_HZ = 1000000000`, `a * PIT_FREQ / SYSTEM_TIME_HZ < 2^64` for every `uint64_t a`, including wrapped negative deltas, so `divq` cannot fault (`#DE`).
  - `pit_get_count` (lines 69-91) and `pit_get_out` (lines 149-177): modulo by `c->count` / `s->count`. Verified `count` is always in `[1, 0x10000]` across all write/init/load sites: `pit_reset` calls `pit_load_count(..., 0)` which sets `0x10000`; `pit_ioport_write` passes 16-bit values through `pit_load_count` which converts `0` to `0x10000`; `pit_check` rejects `count > 0x10000` and `pit_load` runs every channel through `pit_load_count` which converts `0` to `0x10000`. In `pit_get_count` mode 3, `2 * d` wraps modulo `2^32` (unsigned) without UB.
  - `pit_load_count` (line 121): `period = DIV_ROUND(val * SYSTEM_TIME_HZ, PIT_FREQ)`. For `val` in `[1, 0x10000]`, `val * 10^9 <= 6.5536 * 10^13` fits in `uint64_t` (`SYSTEM_TIME_HZ` is `1000000000ULL`), and `period <= 54,925,400 ns` fits easily in `uint32_t`.
  - `pit_ioport_write` (lines 259-334): `val &= 0xff`, `addr &= 3`. `addr == 3` selects `channel = val >> 6` in `0..3`, with `channel == 3` handled by loop `0..2` and `else` indexing `channels[0..2]`. `addr != 3` indexes `channels[0..2]`. `s->mode` masked `& 7` and `> 5` decremented by 4 -> `0..5`.
  - `pit_ioport_read` (lines 336-399): `addr &= 3` then `&pit->hw.channels[addr]`. Verified `handle_pit_io` line 533 checks `(port & 3) != 3` before calling `pit_ioport_read`, so `addr` is always in `0..2`.
  - `handle_pit_io` (line 520) rejects `bytes != 1`; `handle_speaker_io` (line 563) requires `bytes == 1`, guaranteed by `hvm_portio_accept` for 1-byte registration at `0x61` (`intercept.c:69-74`, `io.c:101`) and literal `1` in `pv_pit_handler`.
- Leads produced: none.

### b. Guest-controlled array indices and speculative execution hardening
- Checked `cpuid.c`: all six guest-indexed `cpu_policy` array reads (`p->cache.raw`, `p->feat.raw`, `p->topo.raw`, `p->xstate.raw`, `p->basic.raw`, `p->extd.raw` at lines 201, 210, 217, 224, 228, 251) use `array_access_nospec()` (enabled via `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`).
- Checked `emul-i8254.c`: `pit->hw.channels[channel]` / `pit->hw.channels[addr]` (3 elements of 16 bytes) are indexed by guest-controlled `channel = val >> 6` (masked to `0..3`) or `addr = port & 3` (masked to `0..3`) without `array_index_nospec()`. On speculative branch misprediction of `channel == 3` (`pit_ioport_write:272`), `addr == 3` (`pit_ioport_write:269`), or `(port & 3) != 3` (`handle_pit_io:533`), the maximum speculative index is `3` (one 16-byte struct past `hw.channels[2]`, i.e., bytes 48..63 of `PITState`), which falls within `PITState` itself (`hw.speaker_data_on`, `hw.pad0`, and `pit->count_load_time[0]`, all belonging to the calling guest's own `struct domain` — no host secret or cross-domain memory can be speculatively read). Moreover, `pit_ioport_read` acquires `spin_lock(&pit->lock)` (which executes `block_lock_speculation()` under `CONFIG_SPECULATIVE_HARDEN_LOCK=y`) before dereferencing `s`.
- Leads produced: none.

### c. Guest memory reads/writes (double fetch, copy_from_guest / copy_to_guest)
- Checked both `cpuid.c` and `emul-i8254.c`: neither file accesses guest memory directly (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay` do not appear). Callers (`hvm_vmexit_cpuid`, `emulate_forced_invalid_op`, `hvm_process_io_intercept`, `pv/emul-priv-op.c`) pass register/scalar values in host stack/struct arguments.
- Leads produced: none.

### d. Locking, RCU, races with vCPU/domain teardown, UAF
- Checked `cpuid.c`: `d->arch.cpu_policy` is only swapped during dom0 `XEN_DOMCTL_set_cpu_policy` while the domain is paused (`domctl.c:61-84`), and freed in `arch_domain_destroy` after teardown (`domain.c:966`). `v->arch.msrs` is allocated before vCPU runs and freed after vCPU destruction. Dynamic adjustments in `guest_cpuid` are guarded by `if ( v != current ) return;` (line 266), ensuring `v` is executing on the current pCPU.
- Checked `emul-i8254.c`:
  - `pit->lock` protects `pit->hw`, `count_load_time`, `count_stop_time`, `stopped_time`, and `pit->pt0` creation/destruction across `pit_ioport_write`, `pit_ioport_read`, `handle_speaker_io`, `pit_stop_channel0_irq`, `pit_save`, `pit_load`, and `pit_reset`.
  - Lock ordering verified: `hvm_s3_suspend` (`domain_lock` -> `pit->lock`), `hpet_set_timer` (`hpet->lock` -> `pit->lock`), `pit_load_count`/`pit_set_gate`/`pit_stop_channel0_irq` (`pit->lock` -> `pt_migrate` / `pt_lock`), `pt_adjust_global_vcpu_target` (`vpit->lock` -> `pt_migrate`), `pit_reset` (`destroy_periodic_time` before `pit->lock`, then `pit->lock` -> `create_periodic_time`). No lock inversion cycles found.
  - Checked `pit_time_fired` (`emul-i8254.c:93-99`): invoked from `vpt.c:422` and `vpt.c:473` after releasing `pt_vcpu_lock` without taking `pit->lock`. It performs a single aligned 64-bit write `*count_load_time = get_guest_time(v)` to `pit->count_load_time[0]`. This is a benign data race (no memory corruption, crash, or leak; at worst a transient guest timer read skew, and `muldiv64` cannot fault even on a negative/wrapped delta).
  - Checked `pit_stop_channel0_irq` (`emul-i8254.c:402-411`): **non-security dom0 bug noted**: line 404 checks `if ( !has_vpit(current->domain) ) return;` instead of `has_vpit(vpit_domain(pit))`. When an HVM guest writes HPET MMIO (`hpet_write` -> `hpet_set_timer`), `current->domain == vpit_domain(pit)` so the check works correctly. When dom0 calls `XEN_DOMCTL_sethvmcontext` (`hpet_load` -> `hpet_set_timer` at `hpet.c:699`), `current->domain` is dom0 (which has `X86_EMU_PIT` on PV dom0, or lacks it on PVH dom0); on PVH dom0, `pit_stop_channel0_irq` would silently fail to stop the restored HVM guest's PIT ch0 IRQ when HPET LegacyReplacementRoute is active. Not triggerable by an untrusted guest (dom0-only restore path).
  - Checked `pit_deinit` (`emul-i8254.c:654-666`): called from `domain_relinquish_resources` after domain pause/teardown, stops `pt0` cleanly via `destroy_periodic_time`.
- Leads produced: none.

### e. Reference counts
- Checked both `cpuid.c` and `emul-i8254.c`: neither file acquires or releases page, domain, or grant references (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`).
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked `cpuid.c`: `*res` is zero-initialized at `guest_cpuid:178` before any early return; no partial host state mutations exist.
- Checked `emul-i8254.c`:
  - `handle_pit_io`: wrong-sized access sets `*val = ~0` and returns cleanly without touching `PITState`.
  - `pit_check` / `pit_load`: `hvm_load` runs `pit_check` first on a validation pass (`real=false`); `pit_load` unlocks `pit->lock` on `hvm_load_entry` failure.
  - `pit_ioport_write`: updates channel control fields atomically under `pit->lock`.
- Leads produced: none.

### g. Hypercall continuations and preemption
- Neither `cpuid.c` nor `emul-i8254.c` implements hypercall continuations or guest-bounded loops. The only loop over guest-triggered input is `for (channel = 0; channel < 3; channel++)` in `pit_ioport_write:275` (fixed bound 3).
- Leads produced: none.

### h. Release-build `ASSERT()` checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every `ASSERT`/`ASSERT_UNREACHABLE`/`BUG_ON` in the chunk (note Qubes builds release Xen with `CONFIG_DEBUG` unset, so `ASSERT` is compiled out):
  - `cpuid.c:167` (`ASSERT_UNREACHABLE()` in `cpuid_hypervisor_leaves` default): unreachable because `idx <= limit <= 5`.
  - `cpuid.c:190,205,246` (`ASSERT(p->...max_leaf < ARRAY_SIZE(...))`): every one is immediately followed by a runtime `min_t(..., ARRAY_SIZE(...) - 1)` check, so release builds remain safe even without the `ASSERT`.
  - `cpuid.c:301,515` (`ASSERT_UNREACHABLE()` when `!is_hvm_domain && !IS_ENABLED(CONFIG_PV)`): unreachable because `CONFIG_PV=y` and domains are either HVM or PV.
  - `emul-i8254.c:62,107,184,225,233,246` (`ASSERT(spin_is_locked(&pit->lock))`): verified every caller holds `pit->lock`.
  - `emul-i8254.c:563` (`BUG_ON(bytes != 1)` in `handle_speaker_io`): active in release builds! Verified every reach path:
    1. HVM portio registration (`pit_init:648`) registers `port = 0x61, size = 1`. `hvm_portio_accept` (`intercept.c:69-74`) checks `(p->addr >= 0x61) && ((p->addr + p->size) <= 0x62)`. Since `p->size` comes from VMX/SVM PIO exit or x86 emulator (`1, 2, or 4`, never `0` — `handle_pio` asserts `(size-1)<4 && size!=3`, and `x86_emulate` only emits PIO widths 1, 2, 4), `p->size` must be `1` for `p->addr + p->size <= 0x62` to pass. Multi-byte accesses (`inw`/`inl` at `0x60` or `0x61`) are rejected by `hvm_portio_accept` and forwarded to ioreq/null handler instead.
    2. PV `pv_pit_handler` (`emul-i8254.c:598`) calls `handle_speaker_io(ioreq.dir, port, 1, &val)` with literal `1`.
    Thus `BUG_ON(bytes != 1)` is unreachable by any guest.
  - Checked `xstate_uncompressed_size` / `xstate_compressed_size` (`xstate.c:620,639,651,668`) called from `guest_cpuid:473,478`: `v->arch.xcr0` is strictly validated by `validate_xstate` / `handle_xsetbv`, and `v->arch.msrs->xss.raw` only permits `0` (`msr.c:606`), so invalid bits cannot reach these helpers.
- Leads produced: none.

### i. Uninitialized data copied to a guest
- `cpuid.c`: `guest_cpuid` initializes `*res = EMPTY_LEAF;` (all four `uint32_t` fields zeroed) at line 178. All callers assign `res.{a,b,c,d}` to `rax..rdx` (zero-extended to 64 bits).
- `emul-i8254.c`:
  - `handle_pit_io` lines 533-536: on read of port `0x43` (`(port & 3) == 3`), `handle_pit_io` logs a warning and does NOT assign `*val`. Checked both callers: `hvm_portio_read` (`intercept.c:81`) initializes `uint32_t val = ~0u;` before calling `action`, and `pv_pit_handler` (`emul-i8254.c:596`) initializes `uint32_t val = data;` where `guest_io_read` (`pv/emul-priv-op.c:290`) passes `data = 0`. So no stack memory is leaked on port `0x43` read in either HVM or PV. (Minor cosmetic inconsistency: PV returns `0` instead of `0xff` on port `0x43` read, and Qubes PV stubdoms don't even have `X86_EMU_PIT`.)
  - `pit_save`: `struct hvm_hw_pit` (56 bytes) has 3 x 16-byte `channels` (`uint32_t` + `uint16_t` + 10x `uint8_t`, zero implicit padding) + `uint32_t speaker_data_on` + `uint32_t pad0` (zeroed on `alloc_domain_struct`, never written, checked `== 0` in `pit_check`). Dom0-only anyway.
- Leads produced: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- `CONFIG_PV32` is disabled in Qubes (`xen/.config`).
- `cpuid.c`: Checked PV vs HVM/PVH branches in `cpuid_hypervisor_leaves` (leaf 2 `XEN_CPUID_FEAT1_MMU_PT_UPDATE_PRESERVE_AD` PV-only, leaf 4 HVM-only, leaf 5 PV-only) and `guest_cpuid` (leaf 1 OSXSAVE/MONITOR/EIST, leaf 5 MONITOR, leaf 7 OSPKE, leaf `0x80000001` SYSCALL/APIC/PSE36/MTRR). In `guest_cpuid:430-433` (`case 0x7`), `is_pv_domain(d)` selects `v->arch.pv.ctrlreg[4]` vs `v->arch.hvm.guest_cr[4]` safely. In `guest_cpuid:358-423`, dom0-only leaks (`MONITOR`, `EIST`, leaf `0x5`, `MTRR`) are strictly gated by `is_hardware_domain(d) && guest_kernel_mode(v, regs)`. In `guest_cpuid:266`, `if ( v != current ) return;` prevents accessing another vCPU's stale registers.
- `emul-i8254.c`: Checked PV vs HVM differences: `get_guest_time(v)` handles both `is_hvm_vcpu(v)` and PV `get_s_time()`; `pit_load_count` skips `create_periodic_time` for `!is_hvm_vcpu(v)` or `channel != 0`; `pit_init`/`pit_reset`/`pit_deinit` guard HVM portio registration and `pt0` operations with `is_hvm_domain(d)`. Other vCPUs accessing PIT concurrently are serialized by `pit->lock`.
- Leads produced: none.

### k. XSM checks (stub domain / driver domain privilege boundaries)
- Neither file performs XSM checks directly; access control is enforced by callers:
  - `cpuid.c`: `guest_cpuid` operates exclusively on `current` (`v == current`) and `d->arch.cpu_policy`; dom0-only hardware feature leaks are gated by `is_hardware_domain(d)` (which is false for PV stubdoms and PCI driver domains like `sys-net`/`sys-usb`).
  - `emul-i8254.c`: `pv_pit_handler` gates `hwdom_pit_access` (real hardware port `0x42`/`0x43`/`0x61` access) by `is_hardware_domain(current->domain)` (line 590), so PCI driver domains and PV stubdoms cannot touch host hardware PIT ports. `pit_reset` via `HVM_PARAM_ACPI_S_STATE=3` is reachable by an HVM qube's stubdom (`XSM_TARGET`, `src->target == target`), which is already permitted to manage its paired HVM domain's power state and runs under `domain_pause(d)` + `domain_lock(d)`.
- Leads produced: none.

### l. Chunk's own XSA history
- `xen/arch/x86/cpuid.c` (`xsa-history.tsv`: XSA-173, XSA-254, XSA-273, XSA-297, XSA-305, XSA-320; also commit `71cacfb035` / `902888922e` / `c3bd0b83ea`):
  - XSA-173 (maxphysaddr / shadow), XSA-254/273/297/305/320 (speculative execution & TSX feature flags / CPUID policies): checked that `guest_cpuid` strictly reads from `d->arch.cpu_policy` with `array_access_nospec()`, leaks no host `raw_cpu_policy` leaves to non-dom0 guests (only leaf `0x5` to PV `is_hardware_domain && guest_kernel_mode`), gates XSAVE dynamic `res->b` sizes behind `p->basic.xsave` and `p->xstate.xsavec` (commit `71cacfb035`), and gates PV OSXSAVE leak behind `p->basic.xsave` (commit `902888922e`).
- `xen/arch/x86/emul-i8254.c` (`xsa-history.tsv`: XSA-121 `c9e57594e1ba`, returning `~0` on wrong-sized PIT port reads to avoid leaking uninitialized stack data):
  - Verified `handle_pit_io` sets `*val = ~0` when `bytes != 1` (line 523), `hvm_portio_read` initializes `val = ~0u` (covering the `port & 3 == 3` read path where `handle_pit_io` skips assigning `*val`), and `pv_pit_handler` initializes `val = data` (0 on read). No uninitialized value can leak back to a guest.
- Leads produced: none.
