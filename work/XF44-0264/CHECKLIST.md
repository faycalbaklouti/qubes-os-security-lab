# Bug-Class Checklist: X44-0264 (`xen/arch/x86/apic.c:1-1461`, tree `r44`)

Applied checklist items a through l (from `XEN-FINDER.template.md` METHOD step 4) to the 6 functions reclassed `D0 -> G` (`ack_bad_irq`, `reprogram_timer`, `apic_timer_interrupt`, `spurious_interrupt`, `error_interrupt`, `check_for_unexpected_msi`), and checked all 37 `unreachable` D0/boot functions for clear memory-safety bugs.

- **a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound):**
  - Checked `reprogram_timer()` (`apic.c:1211-1239`): **LEAD X44-0264-01**. In the `tdt_enabled` branch (`apic.c:1220-1224`), guest-chosen `timeout` (up to `STIME_MAX - 1` from `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, or `MSR_IA32_TSC_DEADLINE`) has no upper clamp before `stime2tsc(timeout)`, overflowing `delta <<= scale->shift` in `scale_delta()` (`time.c:143`) and/or wrapping `t->stamp.local_tsc + delta` (`time.c:1198`). The non-TDT branch (`apic.c:1226-1235`) safely checks overflow via `__builtin_umull_overflow(bus_scale, expire, &product)` and saturates `apic_tmict` to `UINT32_MAX`; `timeout` is always `0` or `>= now + timer_slop > 0` (`timer.c:535`), so `timeout - NOW()` cannot underflow signed `int64_t`.
  - Checked `error_interrupt()` (`apic.c:1291-1320`): `esr_fields` and `entries` both have 8 elements; loop `i < ARRAY_SIZE(entries)` (`0..7`) and `1 << i` are in-bounds and UB-free.
  - Checked `check_for_unexpected_msi()` (`apic.c:1458-1461`): `vector` is hardcoded to `0x80` in `entry.S:466`; `apic_isr_read(0x80)` accesses `APIC_ISR + 0x40`, bit 0.
  - Checked `ack_bad_irq()` (`apic.c:98-112`), `apic_timer_interrupt()` (`apic.c:1241-1246`), `spurious_interrupt()` (`apic.c:1260-1285`): no array indexing or arithmetic on guest values.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - Checked all 6 G-class functions and the whole file: no guest-controlled array index exists in `apic.c`. (`entries[i]` in `error_interrupt` uses fixed loop counter `0..7`.)

- **c. Guest memory access / double fetch / unchecked guest handles:**
  - Checked the entire file `apic.c:1-1461`: zero calls to `copy_from_guest*`, `copy_to_guest*`, `guest_handle_okay`, or guest memory dereferences.

- **d. Locking, RCU, vCPU/domain teardown races, use-after-free:**
  - Checked `ack_bad_irq()` (`apic.c:98-112`): called under `desc->lock` held by `do_IRQ()` (`irq.c:2040`); touches no dynamically freed objects.
  - Checked `reprogram_timer()` (`apic.c:1211-1239`): called with IRQs disabled under per-CPU timer lock (`timer.c:540`) or C-state exit; reads only `__read_mostly` globals (`tdt_enabled`, `bus_scale`) and per-CPU `cpu_time` via `stime2tsc()`.
  - Checked `apic_timer_interrupt()`, `spurious_interrupt()`, `error_interrupt()`, `check_for_unexpected_msi()`: operate only on local CPU APIC registers/MSRs and per-CPU/static flags (`state_dump_pending`, `pci_serr_cont`). No dynamic memory or UAF paths.
  - Checked `x2apic_bsp_setup()` (`apic.c:787-878`, boot-only): `ioapic_entries` freed on all paths via `out:`.

- **e. Reference counts (`get_page`, `get_domain`, `rcu_lock_domain_by_id`, grant counts):**
  - Checked entire file: no page, domain, or grant reference-count operations exist in `apic.c`.

- **f. Error paths leaving state half-updated:**
  - Checked `reprogram_timer()`: if `stime2tsc(timeout)` wraps to `0` for `timeout != 0`, `wrmsrl(MSR_IA32_TSC_DEADLINE, 0)` disarms TDT while returning `1` (covered in `LEAD X44-0264-01`).
  - Checked `x2apic_bsp_setup()` (`apic.c:787-878`, boot-only): error paths restore IO-APIC setup (`restore_out:`) and free `ioapic_entries` (`out:`).

- **g. Hypercall continuations, preemption, unbounded work:**
  - `apic.c` contains no hypercall continuations or guest-controlled loops. However, `reprogram_timer()`'s TDT overflow (`LEAD X44-0264-01`) indirectly causes unbounded `LOCAL_TIMER_VECTOR` / `TIMER_SOFTIRQ` re-execution on the host pCPU without preemption.

- **h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths:**
  - `check_for_unexpected_msi()` (`apic.c:1460`): `BUG_ON(apic_isr_read(vector))`. Checked carefully: intentional fail-closed mitigation for CVE-2011-1898 (commit `10fbbbcab8`) when `!iommu_intremap` and a rogue passthrough PCI device forges MSI vector `0x80`. Cannot be triggered by normal software `int $0x80` because `LEGACY_SYSCALL_VECTOR` (`0x80`) is reserved in `used_vectors` (`irq.c:453`) and software `int` does not set `APIC_ISR[0x80]`.
  - `setup_local_APIC()` (`apic.c:458`): `BUG_ON(!physid_isset(get_apic_id(), phys_cpu_present_map))` — boot / dom0 CPU online only.
  - `x2apic_bsp_setup()` (`apic.c:830`): `panic(...)` — boot-only `__init`.
  - `calibrate_APIC_clock()` (`apic.c:1106`): `ASSERT(!xen_guest)` — boot-only `__init`.

- **i. Uninitialised data copied to a guest:**
  - None; no function in `apic.c` copies data to guest memory or guest registers.

- **j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs:**
  - `do_entry_int82` (`xen/arch/x86/pv/hypercall.c:186`) calling `check_for_unexpected_msi` is compiled out under Qubes (`# CONFIG_PV32 is not set`); `entry_int80` (`entry.S:467`) is active for PV64 (`CONFIG_PV=y`, including PV64 stub domains).
  - `reprogram_timer()` is shared across PV, HVM, and PVH vCPUs on the same host pCPU.

- **k. XSM checks (stub domain / driver domain reaching privileged ops):**
  - `ack_bad_irq()` reachability verified through `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` / `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:112, 145`) allowing a stub domain to map/unmap PIRQs for its target HVM driver domain.
  - Confirmed `lapic_suspend`/`lapic_resume` (`XENPF_enter_acpi_sleep`), CPU hotplug (`XENPF_cpu_online`/`offline`, `XEN_SYSCTL_cpu_hotplug`, `core_parking`), and `smp_send_state_dump` (`XEN_SYSCTL_debug_keys`) are gated by `XSM_PRIV` (dom0 only).
  - Confirmed `pmu_interrupt` is unreachable by guests under Qubes defaults (`opt_vpmu_enabled == 0`, `vpmu_mode == XENPMU_MODE_OFF`).

- **l. Chunk XSA history:**
  - `xsa-history.tsv` lists zero XSAs for `xen/arch/x86/apic.c`.
  - Checked CVE-2011-1898 mitigation (`commit 10fbbbcab8`, `check_for_unexpected_msi` + `APIC_TASKPRI` setting in `setup_local_APIC` at `apic.c:471`) and `commit 4f14d97a62` (`__builtin_umull_overflow` in `reprogram_timer` non-TDT branch): the TDT branch right above `4f14d97a62` (`apic.c:1220-1224`) still lacks an equivalent overflow guard (`LEAD X44-0264-01`).
