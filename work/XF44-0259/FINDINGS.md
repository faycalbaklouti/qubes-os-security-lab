# Findings — Chunk X44-0259

Chunk: `X44-0259` | tree `r44` | `xen/arch/x86/acpi/cpu_idle.c:1-1421` (36 functions; initial class `D0`, 11 runtime idle-loop functions re-classed to `G`).

---

## LEAD X44-0259-01 | xen/arch/x86/acpi/cpu_idle.c:743 | acpi_processor_idle() runs softirqs and waking hard IRQs while cpu is excluded from RCU grace periods

**Category:** security (attacker-reachable `G`-class path; closely related to / caller-side of wave lead `X44-0190-02`).

### Path
- Any HVM/PVH qube or PV64 stub domain blocking or yielding (`HLT`, `SCHEDOP_block`, `SCHEDOP_poll`) causes the scheduler to enter `idle_loop()` (`xen/arch/x86/domain.c:173,175`) -> `pm_idle()` / `sched_guest_idle(pm_idle, cpu)` (`xen/common/sched/core.c:307`).
- On AMD hosts and on Intel hosts whose CPU model is absent from `intel_idle_ids` (under Qubes's default `mwait-idle-acpi=0`), `pm_idle` points to `acpi_processor_idle()` (`xen/arch/x86/acpi/cpu_idle.c:691`).
- Guest `SCHEDOP_poll` controls `sched_has_urgent_vcpu()` (`cpu_idle.c:705`), and guest timers control `this_cpu(timer_deadline)` read by `cpuidle_current_governor->select(power)` (`cpuidle_menu.c:171`, `cpu_idle.c:703`), choosing a C-state `cx`.
- At `cpu_idle.c:743`, `acpi_processor_idle()` calls `rcu_idle_enter(cpu)` (`xen/common/rcupdate.c:699-714`), setting `cpu` in `rcu_ctrlblk.idle_cpumask` (`rcupdate.c:702`), which causes `rcu_start_batch()` (`rcupdate.c:368`) to exclude `cpu` from every newly started RCU grace period.
- While `cpu` remains set in `rcu_ctrlblk.idle_cpumask`, `acpi_processor_idle()` executes RCU-reading code across three windows before calling `rcu_idle_exit(cpu)` (`cpu_idle.c:756, 881, 889`):
  1. **Softirqs and IRQs immediately after `rcu_idle_enter(cpu)`:** `cpu_idle.c:745` calls `process_pending_softirqs()` with interrupts enabled (running `TIMER_SOFTIRQ` callbacks such as `irq_guest_eoi_timer_fn()`, `HVM_DPCI_SOFTIRQ`, `TASKLET_SOFTIRQ`, and arriving hard IRQs before `local_irq_disable()` at line 751).
  2. **In-sleep hard IRQs via `ACPI_CSTATE_EM_HALT` -> `safe_halt()` (`sti; hlt`):** `acpi_processor_idle()` (`cpu_idle.c:784, 846`) calls `acpi_idle_do_entry(cx)` (`cpu_idle.c:519`), whose `ACPI_CSTATE_EM_HALT` case (`cpu_idle.c:541-545`) executes `safe_halt()` (`sti; hlt`), enabling hard interrupts while inside the idle sleep instruction on C1 (default) and AMD C2 states, before `rcu_idle_exit(cpu)` (and on C2/C3 HALT states before `cstate_restore_tsc()` and `lapic_timer_on()`). Similarly, on the sibling `mwait_idle()` path (`xen/arch/x86/cpu/mwait-idle.c:1117`), `mwait_idle_with_hints()` (`cpu_idle.c:504`) invokes `sti_mwait_cli()` (`cpu_idle.c:87`, `sti; mwait; cli`) when `cx->irq_enable_early` is true (`CPUIDLE_FLAG_IRQ_ENABLE` on Xeon C1/C1E), enabling hard IRQs inside MWAIT before `rcu_idle_exit(cpu)`.
  3. **Waking hard IRQs before `rcu_idle_exit(cpu)`:** `acpi_processor_idle()` calls `local_irq_enable()` at `cpu_idle.c:755` (abort path), `794` (C1/C2 path), `871` (C3 path), and `880` (`default:` path) before calling `rcu_idle_exit(cpu)` at `756`, `881`, and `889`.
- Any hard IRQ arriving in those windows — including passthrough PCI interrupts for `sys-net` or `sys-usb` — enters `do_IRQ()` (`xen/arch/x86/irq.c:1979`) -> `irq_enter()` (which does not exit RCU idle) -> `__do_IRQ_guest()` (`irq.c:1963`), performing lockless RCU `radix_tree_lookup()` traversals on `d->arch.irq_pirq` and `d->pirq_tree` as well as `rcu_read_lock()` in timer and scheduler helpers. Concurrently, another pCPU running a driver-domain stub domain (`XSM_DM_PRIV` on `PHYSDEVOP_map_pirq`) can insert and remove entries in those radix trees, queuing `call_rcu()` frees whose grace period can complete without waiting for the idle CPU.

### Relevant code (`xen/arch/x86/acpi/cpu_idle.c:743-759, 784-795, 846-889, 541-545, 84-89`)
```c
    rcu_idle_enter(cpu);
    /* rcu_idle_enter() can raise TIMER_SOFTIRQ. Process it now. */
    process_pending_softirqs();

    local_irq_disable();

    if ( !cpu_is_haltable(cpu) )
    {
        local_irq_enable();
        rcu_idle_exit(cpu);
        ...
    }
    ...
    case ACPI_STATE_C1:
    case ACPI_STATE_C2:
        if ( cx->type == ACPI_STATE_C1 || local_apic_timer_c2_ok )
        {
            ...
            acpi_idle_do_entry(cx); /* ACPI_CSTATE_EM_HALT runs safe_halt() (sti; hlt) */
            ...
            local_irq_enable();
            break;
        }
    case ACPI_STATE_C3:
        ...
        acpi_idle_do_entry(cx);
        ...
        local_irq_enable();
        lapic_timer_on();
        break;
    ...
    rcu_idle_exit(cpu);
```

### Preconditions (with Qubes defaults)
- `xen_cpuidle`: defaults to `-1` (auto-enabled at boot in `xen/arch/x86/setup.c:99`); Qubes `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` does not disable cpuidle. Guest cannot change it.
- `max_usable_cstate` / `max_allowed_cstate`: default `UINT_MAX` (`cpu_idle.c:136-137`). Guest cannot change it.
- `opt_mwait_idle_acpi`: defaults to `false` (`mwait-idle.c:85`), so `acpi_processor_idle` is active by default on AMD hosts and on Intel CPUs absent from `intel_idle_ids` (while `mwait_idle` has the identical `rcu_idle_enter`/`process_pending_softirqs`/`local_irq_enable`/`rcu_idle_exit` pattern plus `sti_mwait_cli()` on Xeons with `CPUIDLE_FLAG_IRQ_ENABLE`). Guest cannot change it.
- `CONFIG_XSM`: unset in Qubes `xen/.config`; dummy XSM grants `XSM_DM_PRIV` to PV64 stub domains (`sys-net`/`sys-usb` HVM driver domains with PCI passthrough, enabled by default in Qubes).
- Multi-core x86 host with an active passthrough PCI interrupt landing on an idle pCPU concurrently with RCU-reclaimed updates on another pCPU.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Unfixed; `xen/arch/x86/acpi/cpu_idle.c` retains the exact same `rcu_idle_enter` -> `process_pending_softirqs` -> `acpi_idle_do_entry`/`safe_halt` -> `local_irq_enable` -> `rcu_idle_exit` sequence and `sti_mwait_cli` path.
- **`xsa-history.tsv`:** Lists only `XSA-471` (`01429bbb0a61`, VERW/MONITOR ordering in `mwait_idle_with_hints`); no XSA covers the RCU idle-window violation.
- **Tracker (`/srv/qubes-lab/tracker`):** **Already filed in wave lane `XF44-0190` as `LEAD X44-0190-02`** against `xen/common/rcupdate.c:702`, which explicitly cited `xen/arch/x86/acpi/cpu_idle.c:743-889` as an affected idle driver. This chunk audit additionally highlights the in-sleep `safe_halt()` (`cpu_idle.c:542`) and `sti_mwait_cli()` (`cpu_idle.c:87`, `504`) hard-IRQ sub-windows inside `cpu_idle.c`.
- **Other tree (`r43`):** Present identically in `r43` (`xen/arch/x86/acpi/cpu_idle.c`).

### Ratings
- `defect: high` — unambiguous RCU grace-period violation permitting lockless RCU traversals (`radix_tree_lookup`, `rcu_read_lock`) to execute in IRQ/softirq context while the CPU is excluded from RCU grace periods (`idle_cpumask`), enabling use-after-free in Xen.
- `trigger under Qubes defaults: medium` — all involved mechanisms (cpuidle, `acpi_processor_idle`/`mwait_idle`, HVM `sys-net`/`sys-usb` with PV64 stubdoms and PCI passthrough, dummy XSM `XSM_DM_PRIV`) are active under Qubes defaults, but winning the timing window against lockless lookup during an uncontended waking IRQ/softirq is narrow.

---

## LEAD X44-0259-02 | xen/arch/x86/acpi/cpu_idle.c:1382 | code-note: set_cx_pminfo() calls mwait_idle_init(&cpu_nfb, true) post-boot, dereferencing unmapped .init.data and .init.text

**Category:** `code-note` (clear memory-safety bug / post-boot `.init` use-after-free, dom0-only — NOT a security issue under the threat model because `set_cx_pminfo()` is strictly gated behind `xsm_platform_op(XSM_PRIV)`).

### Path
- At the end of Xen boot, `init_done()` (`xen/arch/x86/setup.c:832-870`) zeroes `[__init_begin, __init_end)` (`0xffff82d0403ab000`–`0xffff82d040459000` in the built `r44` `xen-syms`), unmaps that virtual address range via `destroy_xen_mappings(start, end)`, and frees the underlying physical pages back to the xenheap via `init_xenheap_pages(__pa(start), __pa(end))`.
- Later, dom0 Linux boots and its `xen-acpi-processor` driver issues `HYPERVISOR_platform_op(XENPF_set_processor_pminfo, XEN_PM_CX)` for CPU 0 -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254` `xsm_platform_op(XSM_PRIV)`, line `590`) -> `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1332`).
- Qubes patch `0625-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch` (`QubesOS/xen` commit `b80d15b058`) added the following runtime call at `xen/arch/x86/acpi/cpu_idle.c:1379-1395`:
```c
    if ( cpu_id == 0 && pm_idle_save == NULL ) {
        /* Now that we have the ACPI info from dom0, try again to setup
         * mwait-idle*/
        ret = mwait_idle_init(&cpu_nfb, true);
        if (ret >= 0) {
            unsigned int cpu;
            /* mwait-idle took over, call it's initializer for all CPUs*/
            for_each_present_cpu ( cpu )
            {
                cpu_nfb.notifier_call(&cpu_nfb, CPU_UP_PREPARE, (void *)(long)cpu);
                cpu_nfb.notifier_call(&cpu_nfb, CPU_ONLINE, (void *)(long)cpu);
                if ( !cpu_online(cpu) ) {
                    repark_cpu(cpu);
                }
            }
            return 0;
        }
    }
```
- When `opt_mwait_idle_acpi` (`mwait-idle-acpi=1`) is enabled on an Intel Family 6 CPU absent from `intel_idle_ids` whose ACPI `_CST` entries use `ACPI_CSTATE_EM_FFH`, `mwait_idle_init(&cpu_nfb, true)` (`xen/arch/x86/cpu/mwait-idle.c:2015`) -> `mwait_idle_probe(true)` (`mwait-idle.c:1828`) unconditionally dereferences unmapped/freed `.init.data` and `.init.text` in the built `r44` hypervisor binary (`xen-syms`):
  1. `mwait_idle_state_table_from_acpi()` (`mwait-idle.c:1817`) writes `idle_cpu_acpi.state_table = state_table`, where `idle_cpu_acpi` is marked `__initdata` (`mwait-idle.c:1305`, symbol address `0xffff82d040425dd0` inside `[__init_begin, __init_end)` = `[0xffff82d0403ab000, 0xffff82d040459000)`; verified in `mwait_idle_init.cold` at `0xffff82d04020c613: mov %rbx, 0x2197b6(%rip)`).
  2. `mwait_idle_probe()` (`mwait-idle.c:1847`) reads `icpu = idle_cpu_acpi` from unmapped `.init.data` (`0xffff82d04020c62e: rep movsl` from `0xffff82d040425dd0`).
  3. `mwait_idle_probe()` (`mwait-idle.c:1891`) unconditionally calls `__init` `cmdline_table_adjust()` (`mwait-idle.c:1646`, inlined into `mwait_idle_init.cold`), which unconditionally reads `__initdata cmdline_table_str` (`mwait-idle.c:82`, `0xffff82d040425f40`, verified at `0xffff82d04020c743: cmpb $0x0, 0x2197f6(%rip)`). If `mwait-idle.table=` is also set, it writes `__initdata cmdline_states` (`0xffff82d040425df0`) and calls `__init` `get_cmdline_field()` (`mwait-idle.c:1587`, `0xffff82d0403dc810` in unmapped `.init.text`, verified at `0xffff82d04020c81e`).
  4. If `!boot_cpu_has(X86_FEATURE_XEN_ARAT)`, `mwait_idle_init()` (`mwait-idle.c:2029`) calls `__init` `hpet_broadcast_init()` (`xen/arch/x86/hpet.c:579`, `0xffff82d0403fa700` in unmapped `.init.text`, verified at `0xffff82d04020c85c`).
- Result: guaranteed fatal hypervisor `#PF` (use-after-free access to unmapped/freed `.init` pages) as soon as dom0 uploads CPU 0 C-states with `mwait-idle-acpi=1`.
- **Companion concurrency hazard in `set_cx_pminfo` (`cpu_idle.c:1382-1394`):** Right before returning `0`, `mwait_idle_init()` sets `pm_idle = mwait_idle` (`mwait-idle.c:2040`), allowing other online CPUs to enter `mwait_idle()` immediately while CPU 0 is still executing `for_each_present_cpu(cpu)` calling `CPU_UP_PREPARE` (`cpuidle_init_cpu(cpu)` + `menu_enable_device`, which `memset`s `per_cpu(menu_devices, cpu)` to zero concurrently with `menu_select`/`menu_reflect`) and `CPU_ONLINE` (`mwait_idle_cpu_init`, which resets `dev->count = 1` and rewrites `dev->states[]` without locking).

### Preconditions (with Qubes defaults)
- Only dom0 can call `XENPF_set_processor_pminfo` (`xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:254`; `CONFIG_XSM` is unset in Qubes `xen/.config`). No untrusted guest, stub domain, or driver domain can reach `set_cx_pminfo()`.
- `opt_mwait_idle_acpi` (`mwait-idle-acpi` Xen boot parameter, `mwait-idle.c:85-86`) defaults to **`false`** (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` does not enable it). Guest cannot change it.
- Triggers only when the host is booted with `mwait-idle-acpi=1` on an Intel Family 6 CPU without a hardcoded `intel_idle_ids` entry whose ACPI `_CST` states all use `ACPI_CSTATE_EM_FFH`.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`):** Unfixed; `b80d15b058` is the latest commit on `cpu_idle.c` and `mwait-idle.c` and retains `__initdata idle_cpu_acpi`, unconditional `__init cmdline_table_adjust()`, and `__init hpet_broadcast_init()`. (Upstream mainline Xen does not include Qubes patch `0625`.)
- **`xsa-history.tsv`:** No XSA covers this defect.
- **Tracker (`/srv/qubes-lab/tracker`):** `EXP-U16/tools/gen_cc.py:73` noted only the non-ARAT `__init hpet_broadcast_init()` call and did not catch the `r44` regression placing `idle_cpu_acpi` in `__initdata` or the unconditional call to `__init cmdline_table_adjust()` reading `__initdata cmdline_table_str` / `cmdline_states` / `__init get_cmdline_field()`.
- **Other tree (`r43`):** In `r43` (`4.19.6-9` + Qubes patch `0627`), `idle_cpu_acpi` was `__read_mostly` (not `__initdata`) and `cmdline_table_adjust()` did not exist in Xen 4.19; only the non-ARAT `hpet_broadcast_init()` `__init` call and the unsynchronized `for_each_present_cpu` loop existed in `r43`. The unconditional `.init.data` `#PF` on `idle_cpu_acpi` and `cmdline_table_str` is a **regression introduced when rebasing Qubes patch `0625` onto Xen 4.22 (`r44`)**.

### Ratings
- `defect: high` — unambiguous post-boot use-after-free of unmapped/freed `.init.data` and `.init.text` pages, directly confirmed by built `r44` `xen-syms` symbol addresses and `mwait_idle_init.cold` disassembly, causing an immediate fatal Xen `#PF` whenever the feature is enabled on a target CPU.
- `trigger under Qubes defaults: low` — dom0-only (`code-note`, not triggerable by any untrusted domain) and gated behind the opt-in Xen boot parameter `mwait-idle-acpi=1` (defaults to `false`).

---

## Bug-class checklist summary (items a–l) for re-classed `G` functions

Checked across all 11 functions re-classed `D0 -> G` (`monitor`, `mwait`, `sti_mwait_cli`, `mwait_idle_with_hints`, `acpi_processor_ffh_cstate_enter`, `acpi_idle_do_entry`, `acpi_idle_bm_check`, `errata_c6_workaround`, `update_last_cx_stat`, `update_idle_stats`, `acpi_processor_idle`):

- **a (sizes, counts, indices):** `cpu = smp_processor_id()` (`< NR_CPUS`), `next_state` from `menu_select()` (`1 <= next_state < power->count <= ACPI_PROCESSOR_MAX_POWER`), decremented safely down to `0` (`--next_state`) with `cx = NULL` fallback (`cpu_idle.c:703-724`). No OOB indexing.
- **b (`array_index_nospec`):** No guest-controlled integer indexes an array directly (`next_state` is computed by Xen's `menu_select()` over Xen's `power->states[]`).
- **c (double fetch / guest memory):** None of the 11 `G`-class functions reads or writes guest memory (`copy_from_guest_offset` is only in `D0` `set_cx_pminfo`).
- **d (locking, RCU, races, UAF):** Found **LEAD X44-0259-01** (`acpi_processor_idle` + `safe_halt()` + `sti_mwait_cli()` RCU idle-window violation, related to `X44-0190-02`). Verified `mwait_idle_with_hints()` `in_mwait` + `monitor` + `!*this_softirq_pending` + `arch_set_softirq` `cmpxchg` IPI-elision protocol: sound under x86 TSO (`MONITOR` ordered as a load before reading `*this_softirq_pending`). Verified `update_last_cx_stat`/`update_idle_stats` `power->stat_lock` locking with IRQs disabled matches `spin_lock_irq` readers.
- **e (reference counts):** No domain, page, or grant refcounts touched in this chunk.
- **f (error/abort paths):** `!cpu_is_haltable(cpu)` (`753-759`) and `default:` (`876-884`) unwind `local_irq_enable()`, `rcu_idle_exit(cpu)`, and `cpufreq_dbs_timer_resume()` symmetrically.
- **g (continuations / preemption):** Not hypercall context (idle loop).
- **h (`ASSERT` / `BUG` / `panic`):** `ASSERT(!local_irq_is_enabled())` at `cpu_idle.c:495` and `661` hold on every call path (`acpi_processor_idle:751`, `mwait-idle.c:1088`; `ACPI_CSTATE_EM_HALT` restores `local_irq_disable()` at `544` before `update_idle_stats`). No `BUG()`/`BUG_ON()`/`panic()`.
- **i (uninitialized data to guest):** None of the 11 `G`-class functions copies data to a guest.
- **j (compat / PV vs HVM vs PVH):** `compat_set_cx_pminfo` is `D0` (`xsm_platform_op(XSM_PRIV)`), and `CONFIG_PV32` is off; runtime idle functions operate uniformly across PV, HVM, and PVH guests.
- **k (XSM):** Every hypercall reaching `cpu_idle.c` (`XENPF_set_processor_pminfo`, `XEN_SYSCTL_debug_keys`, `XEN_SYSCTL_tbuf_op`, `XEN_SYSCTL_get_pmstat`) checks `xsm_platform_op(XSM_PRIV)` or `xsm_sysctl(XSM_PRIV)` before reaching this file; stubdoms (`XSM_DM_PRIV`) and driver domains are denied with `-EPERM`.
- **l (XSA history — XSA-471 `01429bbb0a61`):** Verified `mwait_idle_with_hints()` (`491-507`), `acpi_idle_do_entry()` (`529-545`), `acpi_processor_idle()` fallback (`732-737`), and `acpi_dead_idle()` (`916, 936`). `__spec_ctrl_enter_idle_verw()` executes ahead of `monitor()`, `__spec_ctrl_enter_idle()` clears `MSR_SPEC_CTRL` (with `SCF_use_shadow` set first) and scrubs RSB before `mwait`/`sti_mwait_cli`, `spec_ctrl_enter_idle()` brackets `inb`/`safe_halt`/`wbinvd`, and `spec_ctrl_exit_idle()` restores `xen_spec_ctrl` on exit. Fix is complete.

## Minor dom0-only hygiene observations (not leads)
- `acpi_processor_ffh_cstate_probe()` (`cpu_idle.c:1018-1022`, `D0`): `edx >> (cstate_type * MWAIT_SUBSTATE_SIZE)` is shift `>= 32` UB if dom0 passes `cx->reg.address >= 0x70`, and `num_cstate_subtype < (cx->reg.address & MWAIT_SUBSTATE_MASK)` has an off-by-one when `num_cstate_subtype == 0` and substate `== 0`. Neither causes out-of-bounds memory access.
- `print_acpi_power()` (`cpu_idle.c:378`, `D0`): reads `power->last_state` outside `power->stat_lock` (unlike `pmstat_get_cx_stat()` at `1564`), allowing a minor display skew in debug key `'c'` output; no out-of-bounds access.
- `set_cx()` (`cpu_idle.c:1209, 1223`, `D0`): truncates `uint64_t xen_cx->reg.address` to `u32 cx->address` after `check_cx()` tests `cx->reg.address == 0` on 64 bits, and `check_cx()` has no `default:` rejection for `cx->type > ACPI_STATE_C3` (handled safely by `acpi_processor_idle`'s `default:` branch).
