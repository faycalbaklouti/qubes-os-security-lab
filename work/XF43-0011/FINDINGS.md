# Findings — X43-0011 (`xen/common/domain.c:1471-2223`, tree `r43`)

## LEAD X43-0011-01 | xen/common/domain.c:1961 | Unbounded guest singleshot (and overly large periodic) timer deadline overflows `stime2tsc()` / `reprogram_timer()` and livelocks a host pCPU

- **Path from the attacker to the line:**
  1. Any unprivileged HVM, PVH, PV64 stub domain, or driver domain invokes `HYPERVISOR_vcpu_op(VCPUOP_set_singleshot_timer, current_vcpuid, &set)` (or `VCPUOP_set_periodic_timer`).
  2. Hypercall entry dispatches to `do_vcpu_op()` (`xen/arch/x86/domain.c:1610` -> `1695`) or `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:32` -> `128`) -> `compat_common_vcpu_op()` (`xen/common/compat/domain.c:41` -> `98` or `128`).
  3. `common_vcpu_op()` (`xen/common/domain.c:1849`) handles `VCPUOP_set_singleshot_timer` at `1951-1976` (and `VCPUOP_set_periodic_timer` at `1929-1945`).
  4. `set_timer(&v->singleshot_timer, set.timeout_abs_ns)` (`xen/common/domain.c:1973`) -> `activate_timer()` (`xen/common/timer.c:325`) -> raises `TIMER_SOFTIRQ` (`xen/common/timer.c:230`).
  5. `timer_softirq_action()` (`xen/common/timer.c:460`) computes `deadline = heap[1]->expires` (`529`), sets `this_cpu(timer_deadline) = MAX(deadline, now + timer_slop)` (`533-534`), and calls `reprogram_timer(this_cpu(timer_deadline))` (`536`).
  6. `reprogram_timer()` (`xen/arch/x86/apic.c:1298`):
     - When `tdt_enabled` (default on modern x86): calls `stime2tsc(timeout)` (`apic.c:1309`) -> `scale_delta(stime_delta, &sys_to_tsc)` (`xen/arch/x86/time.c:1153-1166`, `134-149`).
     - When `!tdt_enabled`: computes `(bus_scale * expire) >> BUS_SCALE_SHIFT` (`apic.c:1314`).

- **What the attacker controls and what goes wrong:**
  In `xen/common/domain.c:1929-1976`:
  ```c
    case VCPUOP_set_periodic_timer:
    {
        struct vcpu_set_periodic_timer set;

        if ( copy_from_guest(&set, arg, 1) )
            return -EFAULT;

        if ( set.period_ns < MILLISECS(1) )
            return -EINVAL;

        if ( set.period_ns > STIME_DELTA_MAX )
            return -EINVAL;

        vcpu_set_periodic_timer(v, set.period_ns);

        break;
    }
  ...
    case VCPUOP_set_singleshot_timer:
    {
        struct vcpu_set_singleshot_timer set;

        if ( v != current )
            return -EINVAL;

        if ( copy_from_guest(&set, arg, 1) )
            return -EFAULT;

        if ( set.timeout_abs_ns < NOW() )
        {
            stop_timer(&v->singleshot_timer);
            send_timer_event(v);
            break;
        }

        migrate_timer(&v->singleshot_timer, smp_processor_id());
        set_timer(&v->singleshot_timer, set.timeout_abs_ns);

        break;
    }
  ```
  - The attacker controls `set.timeout_abs_ns` (arbitrary 64-bit `uint64_t`) in `VCPUOP_set_singleshot_timer`, and `set.period_ns` up to `STIME_DELTA_MAX` (`(s_time_t)((uint64_t)~0ULL >> 2)` = `0x3fffffffffffffff`, `xen/include/xen/time.h:63`) in `VCPUOP_set_periodic_timer`.
  - In `VCPUOP_set_singleshot_timer`, line `1961` compares `uint64_t set.timeout_abs_ns < NOW()` (unsigned comparison) and applies no upper bound (contrast `do_set_timer_op()` at `xen/common/sched/core.c:2020-2021`, which catches `timeout < 0` and `(offset >> 50) != 0`).
  - Inside `scale_delta()` (`xen/arch/x86/time.c:134-149`), `if ( scale->shift >= 0 ) delta <<= scale->shift;`. For any CPU with TSC frequency > 2 GHz, `set_time_scale()` (`time.c:255-278`) sets `tsc_scale.shift <= -1`, so `sys_to_tsc = scale_reciprocal(t->tsc_scale)` (`time.c:154-174`) has `sys_to_tsc.shift >= +2` (`+3` for > 4 GHz).
  - Consequences:
    1. (`shown`) Choosing `set.timeout_abs_ns < STIME_MAX` such that `stime_delta = timeout - t->stamp.local_stime` has its top `sys_to_tsc.shift` bits set (for example `stime_delta = 1ULL << 62` when `shift == 2`, or `1ULL << 61` when `shift == 3`, or any delta causing `t->stamp.local_tsc + scale_delta(stime_delta, &sys_to_tsc)` to wrap modulo `2^64` below the current TSC) causes `stime2tsc(timeout)` (`time.c:1166`) to return a TSC value `<= rdtsc()` (a deadline in the past).
    2. (`shown`) `VCPUOP_set_periodic_timer` (`1939`) allows `set.period_ns` up to `STIME_DELTA_MAX` (`0x3fffffffffffffff`), which via `vcpu_periodic_timer_work_locked()` (`xen/common/sched/core.c:2115-2125`) sets `periodic_next_event = now + period_ns` with bit 61 (or 62) set, reaching the same `scale_delta()` shift overflow on CPUs with TSC frequency > 2 GHz (`shift >= 2`) or `local_tsc + scale_delta` wrap.
    3. (`shown`) In non-TDT mode (`xen/arch/x86/apic.c:1313-1319`), a large `expire = timeout - NOW()` overflows the 64-bit product `bus_scale * expire`, which can yield `apic_tmict == 0`, causing `reprogram_timer()` to return `0` and `timer_softirq_action()` (`timer.c:537`) to re-raise `TIMER_SOFTIRQ` immediately.
    4. (`shown`) Whenever this timer is the earliest entry (`heap[1]`) on a pCPU (for example on any pCPU other than CPU 0, since `calibration_timer` is pinned to CPU 0 at `time.c:2470`, once no earlier timer is armed), `timer_softirq_action()` does not pop the timer (`t->expires < now` is false because `expires > now`), reprograms `MSR_IA32_TSC_DEADLINE` to a past TSC (firing an immediate `apic_timer_interrupt` -> `TIMER_SOFTIRQ`), or immediately re-raises `TIMER_SOFTIRQ` in non-TDT mode. The pCPU enters an infinite APIC timer IRQ / `TIMER_SOFTIRQ` livelock and stops scheduling other domains (host CPU hang / watchdog crash).
    5. (`shown`) In `VCPUOP_set_singleshot_timer` (`1961`), passing `set.timeout_abs_ns >= (1ULL << 63)` evaluates `set.timeout_abs_ns < (uint64_t)NOW()` as false due to unsigned conversion and passes a negative `s_time_t` to `set_timer()`, which is then immediately expired on the next `timer_softirq_action()` (`t->expires < now` is true); this part only injects a timer event rather than livelocking.

- **Preconditions under Qubes defaults:**
  - Domain type: any default HVM, PVH, PV64 stub domain, or driver domain.
  - Config: `CONFIG_HVM=y`, `CONFIG_PV=y`, `# CONFIG_XSM is not set` (dummy XSM allows `HYPERVISOR_vcpu_op` for own domain); `tdt_enable = true` by default (`xen/arch/x86/apic.c:47`), and non-TDT mode is also affected.
  - Hardware/scheduling: host pCPU has no earlier timer armed on its per-CPU heap (naturally holds on non-CPU0 pCPUs when idle or running a single uncontended vCPU under credit2, since `calibration_timer` runs only on CPU 0); for `shift`-truncation to zero, host TSC frequency > 2 GHz (for `VCPUOP_set_singleshot_timer`, `local_tsc + scale_delta` wrap also applies at > 1 GHz).
  - Could not establish from source alone: exact minimum uptime/TSC values needed on a specific host CPU frequency to make `local_tsc + scale_delta` wrap when `shift == 1` (1-2 GHz CPUs), though any modern Qubes x86 host (> 2 GHz) hits `delta <<= shift` truncation directly.

- **Decisive observation a lab test should look for:**
  On a live Qubes host with `tdt=1` (default) and > 2 GHz TSC, when an unprivileged guest vCPU running on a pCPU != 0 stops its periodic timer, calls `VCPUOP_set_singleshot_timer` with a far positive `timeout_abs_ns` (chosen so `stime_delta << sys_to_tsc.shift` overflows to 0 or wraps `stime2tsc()` below current TSC), and blocks (`SCHEDOP_block`), Xen's APIC timer interrupt count on that pCPU spikes continuously while the pCPU stops scheduling other vCPUs (and after a fix capping `timeout_abs_ns` / saturating `stime2tsc()`, the pCPU remains idle and responsive).

- **Duplicate search:**
  - **Duplicate of existing audit submission and r44 lead:**
    - Tracker `/srv/qubes-lab/tracker/ops/completion-2026-12-12/ACTIONS.md:859`: mailed to `security@xenproject.org` on 2026-12-16 18:55 UTC as `"x86/time: a far single-shot timer can stop scheduling on a host CPU"` (`XEN-KITS-stime2tsc`, `EXP-U19-02`, proof at `proofs/xenproject__xen__kits-2026-12-15/`).
    - Tracker `/srv/qubes-lab/tracker/work/XV-002/VERIFY.md:15`: `X44-0017-02` (`xen/common/domain.c:2253-2277` in r44), marked `duplicate tracker EXP-U19-02`.
    - Additional note not emphasized in `X44-0017-02`: `VCPUOP_set_periodic_timer` (`xen/common/domain.c:1939`, `STIME_DELTA_MAX = 2^62 - 1`) also reaches the same `stime2tsc()` / `reprogram_timer()` overflow on CPUs > 2 GHz.
  - `git log` in newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`): `VCPUOP_set_singleshot_timer` (`eb1a565927`) and `VCPUOP_set_periodic_timer` (`dfa0cb6a14`, XSA-20) are still unchanged in `dev-qubes` HEAD.
  - `xsa-history.tsv`: `XSA-20` (`dfa0cb6a14b3`) touched `VCPUOP_set_periodic_timer` for `NOW() + delta` overflow, leaving `VCPUOP_set_singleshot_timer` uncapped and `STIME_DELTA_MAX` still overflowing `stime2tsc()`.

- **Other tree (`r44`) comparison:**
  `r44` (`/srv/lanes/xenwave/trees/r44/xen/common/domain.c:2231-2278`) has the exact same code for both `VCPUOP_set_periodic_timer` (`2241`) and `VCPUOP_set_singleshot_timer` (`2263-2275`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/domain.c:common_vcpu_op`: top hits `compat_common_vcpu_op` (`xen/common/compat/domain.c:41-138`, translates `compat_vcpu_set_singleshot_timer` at `119-130` and forwards to `do_vcpu_op` -> `common_vcpu_op`, so 32-bit HVM guests hit the same code), `compat_vcpu_op` (`x86_64/domain.c:32-133`), `do_vcpu_op` (`x86/domain.c:1610-1700`).
  - `xenidx.py query --tree r43 "guest-controlled timer timeout passed to set_timer without upper bound"`:
    - `do_set_timer_op` (`xen/common/sched/core.c:2011-2045`) and `compat_set_timer_op` (`xen/common/sched/compat.c:46-49`): safe — explicitly checks `timeout < 0 || (offset > 0 && (uint32_t)(offset >> 50) != 0)` (`core.c:2020-2021`).
    - `hpet_set_timer` (`xen/arch/x86/hvm/hpet.c:228-317`): converts counter diff via `hpet_tick_to_ns`, capped by 64-bit comparator diff.
    - Additional `set_timer()` callers checked in `xen/common/sched/core.c`: `do_poll()` (`core.c:1491-1492`) passes guest `sched_poll->timeout` directly to `set_timer(&v->poll_timer, sched_poll->timeout)` with no upper bound, and `domain_watchdog()` (`core.c:1551,1572`) passes `NOW() + SECONDS(timeout)` (`uint32_t timeout` -> up to `~4.29e18` ns, `~2^62` ns, hitting the same `stime2tsc()` overflow when `shift >= 2`).

- **Optional features / modes / parameters:**
  - `tdt` Xen command-line option (`xen/arch/x86/apic.c:47-48`): default `true` in Xen (enabled automatically on Intel/AMD CPUs with `X86_FEATURE_TSC_DEADLINE`); Qubes does not disable `tdt`; guest cannot change it. (Non-TDT APIC TMICT mode is also affected via `bus_scale * expire` overflow.)
  - `HYPERVISOR_vcpu_op`: always available to all HVM, PVH, and PV64 guests under Qubes defaults (`xen/include/hypercall-defs.c`); guest cannot be blocked from calling it when XSM is off.

- **Ratings:**
  - `defect: high` — missing upper-bound check in `VCPUOP_set_singleshot_timer` (and insufficient `STIME_DELTA_MAX` cap in `VCPUOP_set_periodic_timer`) directly feeds overflowing deadlines into `stime2tsc()` / `reprogram_timer()`, causing an infinite pCPU timer livelock (already confirmed in `EXP-U19-02` / `XEN-KITS-stime2tsc`).
  - `trigger under Qubes defaults: high` — directly reachable from any default HVM, PVH, or PV64 guest via `HYPERVISOR_vcpu_op` on any multi-CPU Qubes host (note: duplicate of the 2026-12-16 `XEN-KITS-stime2tsc` report and `X44-0017-02`).

---

## LEAD X43-0011-02 | xen/common/domain.c:2085 | Missing `array_index_nospec()` before memory-operand `test_bit()` and `set_bit()`/`clear_bit()` in `do_vm_assist()`

- **Path from the attacker to the line:**
  1. Any unprivileged HVM, PVH, PV64 stub domain, or driver domain invokes hypercall `__HYPERVISOR_vm_assist` (`21`, `xen/include/hypercall-defs.c:172,256`) with guest-controlled `unsigned int cmd` and `unsigned int type`.
  2. Hypercall dispatch calls `do_vm_assist(unsigned int cmd, unsigned int type)` (`xen/common/domain.c:2080`).
  3. Line `2085` evaluates `if ( type >= BITS_PER_LONG || !test_bit(type, &valid) )`, calling `variable_test_bit(type, &valid)` (`xen/arch/x86/include/asm/bitops.h:298-308`), followed on the true branch by `set_bit(type, &currd->vm_assist)` (`2091`, `bitops.h:35-43`) or `clear_bit(type, &currd->vm_assist)` (`2095`, `bitops.h:76-84`).

- **What the attacker controls and what goes wrong:**
  In `xen/common/domain.c:2080-2100`:
  ```c
  long do_vm_assist(unsigned int cmd, unsigned int type)
  {
      struct domain *currd = current->domain;
      const unsigned long valid = arch_vm_assist_valid_mask(currd);

      if ( type >= BITS_PER_LONG || !test_bit(type, &valid) )
          return -EINVAL;

      switch ( cmd )
      {
      case VMASST_CMD_enable:
          set_bit(type, &currd->vm_assist);
          return 0;

      case VMASST_CMD_disable:
          clear_bit(type, &currd->vm_assist);
          return 0;
      }

      return -ENOSYS;
  }
  ```
  And in `xen/arch/x86/include/asm/bitops.h:35-39,76-80,298-308`:
  ```c
  static inline int variable_test_bit(int nr, const volatile void *addr)
  {
      int oldbit;

      asm volatile ( "btl %[nr], %[addr]\n\t"
                     ASM_FLAG_OUT(, "sbbl %[old], %[old]\n\t")
                     : [old] ASM_FLAG_OUT("=@ccc", "=r") (oldbit)
                     : [addr] "m" (CONST_ADDR), [nr] "Ir" (nr) : "memory" );

      return oldbit;
  }
  ```
  - The attacker directly controls the 32-bit `unsigned int type` and `unsigned int cmd` arguments in hypercall registers.
  - Because `test_bit(type, &valid)` uses inline assembly with a memory constraint `[addr] "m"` and a variable bit index `[nr] "Ir"`, the compiler spills the local `valid` bitmask to the Xen per-CPU stack (allocated via `alloc_xenheap_pages()` in `DIRECTMAP_VIRT_START`, `xen/arch/x86/smpboot.c:1045`) and emits `cmpl $63, %esi; ja .L_einval; btl %esi, -8(%rsp); jnc .L_einval`.
  - On x86, memory-operand `btl` treats `%esi` as a **signed 32-bit bit offset** (`-2^31` to `+2^31 - 1`), indexing memory at `(&valid) + ((int32_t)type >> 3)` — a range of **+/-256 MiB** around the Xen per-CPU stack inside the directmap (which maps host physical RAM, other Xen stacks/heap objects, and other domains' pages).
  - There is **no `array_index_nospec(type, BITS_PER_LONG)`**, no `evaluate_nospec()`, and no lock/`lfence` between the `type >= BITS_PER_LONG` check and `test_bit()` / `set_bit()` / `clear_bit()`.
  - Consequences:
    1. (`shown`) Under Spectre v1 (Bounds Check Bypass) when the branch `type >= BITS_PER_LONG` is mispredicted not-taken, `btl %esi, -8(%rsp)` speculatively reads an attacker-chosen bit at `(&valid) + ((int32_t)type >> 3)` anywhere within +/-256 MiB of the Xen stack in Xen's directmap.
    2. (`shown`) Immediately after `btl`, the conditional branch `jnc .L_einval` branches directly on the speculatively read secret bit: if the bit is `0`, speculative execution jumps to `return -EINVAL`; if the bit is `1`, speculative execution enters `switch (cmd)` and reaches `set_bit(type, &currd->vm_assist)` (`lock; btsl %esi, DOMAIN_vm_assist(%rdi)`) or `clear_bit(type, &currd->vm_assist)` (`lock; btrl`) (or `return -ENOSYS`), performing a secret-bit-dependent speculative execution path and a second out-of-bounds memory-operand bit operation at `&currd->vm_assist + ((int32_t)type >> 3)` in `struct domain` (also in Xen's directmap).
    3. (`inferred`) Because control flow and cache/BTB state after `jnc .L_einval` depend directly on the single secret bit loaded by `btl`, an attacker on a Spectre-v1-susceptible CPU could use cache/branch timing side channels to infer bits of Xen heap/stack or adjacent directmap memory within +/-256 MiB of the Xen stack (the same Spectre v1 class that Xen mitigated with `array_index_nospec()` before `test_bit()` in `guest_rdmsr_x2apic()`, `xen/arch/x86/hvm/vlapic.c:684-685`, commit `f7f7cd5c58`).
    - Note: the simplest fix is either replacing `!test_bit(type, &valid)` with `!(valid & (1UL << array_index_nospec(type, BITS_PER_LONG)))` and clamping `type = array_index_nospec(type, BITS_PER_LONG)` before `set_bit`/`clear_bit`, or clamping `type = array_index_nospec(type, BITS_PER_LONG)` right after `if ( type >= BITS_PER_LONG ) return -EINVAL;` (matching `vlapic.c:684-685`).

- **Preconditions under Qubes defaults:**
  - Domain type: any unprivileged HVM, PVH, PV64 stub domain, or driver domain.
  - Config: `CONFIG_X86=y` (`arch_vm_assist_valid_mask` defined at `xen/arch/x86/include/asm/domain.h:786`), `# CONFIG_XSM is not set` (`do_vm_assist` has no XSM restriction).
  - Microarchitecture: CPU susceptible to Spectre v1 (Bounds Check Bypass; branch predictor mistraining on `type >= BITS_PER_LONG` across VMEXIT/hypercall boundary; note Xen's `spec-ctrl=yes` / IBRS / IBPB does not disable intra-mode PHT Spectre v1).
  - Could not establish from source alone: the exact signal-to-noise ratio of observing the secret-bit-dependent branch/cache side effect across the VMEXIT/hypercall boundary on specific Intel/AMD bare-metal CPUs, or whether `lock; btsl`/`btrl` serializes before issuing a cache line fill for the target address on a given microarchitecture (though the conditional branch `jnc` and the `switch(cmd)` target fetch/execution occur before `lock; btsl`).

- **Decisive observation a lab test should look for:**
  Disassembling `do_vm_assist` in the shipped Qubes `xen-syms` binary confirms `cmp $0x3f, %esi; ja ...; bt %esi, <stack_off>(%rsp); jae/jnc ...` with no `sbb`/`and` (`array_index_mask_nospec`) or `lfence` between the bounds check and `bt`/`lock bts`/`lock btr`. On bare metal, measuring a Spectre v1 mistraining test (training `type < 64` valid, then calling `HYPERVISOR_vm_assist` with out-of-bounds `type` pointing at known 0 vs 1 bits near the stack, and timing a cache/BTB probe) would test practical side-channel leakage; after adding `array_index_nospec(type, BITS_PER_LONG)`, the disassembly masks `type` to 0 on out-of-bounds values before `bt` and `bts`/`btr`.

- **Duplicate search:**
  - `git log -L :do_vm_assist:xen/common/domain.c` in newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`): last touched by `13a7b0f9f7` (context only), `796dae0fe4`, `517b9114bf`, `f13404d57f`, `88a2372c6b`; **not fixed** in upstream `dev-qubes` HEAD.
  - `xsa-history.tsv`: `XSA-275` (`2b3463f77dd0`) added Spectre v1 `nospec` mitigations elsewhere in `xen/common/domain.c` and Xen (and `f7f7cd5c58` added `array_index_nospec` before `test_bit` in `vlapic.c:684`), but missed `do_vm_assist()`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **no existing lead or advisory** for `do_vm_assist()` missing `array_index_nospec()`. (`ENTRY-XEN-20261217/INVENTORY.md:50`, `XF44-0025`, and `XF44-0017` all marked `do_vm_assist` clean without noticing the missing `nospec` before `test_bit`/`set_bit`/`clear_bit`.)

- **Other tree (`r44`) comparison:**
  `r44` (`/srv/lanes/xenwave/trees/r44/xen/common/domain.c:2378-2398`) has the **exact same code** (`if ( type >= BITS_PER_LONG || !test_bit(type, &valid) )` at line `2383`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/domain.c:do_vm_assist`: top hits `viridian_apic_assist_{set,clear,completed}` (`xen/arch/x86/hvm/viridian/synic.c:26-74` — boolean fields, no guest bit index), `xsm_apic`/`xsm_get_vnumainfo`, `compat_common_vcpu_op`, `vmx_domain_initialise` — none use guest-indexed `test_bit`.
  - `xenidx.py query --tree r43 "guest-controlled bit index checked against upper bound then passed to test_bit without array_index_nospec"`: returned `variable_test_bit`, `array_index_mask_nospec`, and bitops helpers (`xen/arch/x86/include/asm/bitops.h`).
  - Manual grep of `test_bit(` combined with bounds checks across `xen/common/` and `xen/arch/x86/`:
    - `guest_rdmsr_x2apic()` (`xen/arch/x86/hvm/vlapic.c:684-685`): already protected with `reg = array_index_nospec(reg, sizeof(readable) * 8);`.
    - `domain_watchdog()` (`xen/common/sched/core.c:1540-1559`): protected by `spin_lock(&d->watchdog_lock)` (`block_lock_speculation()` / `lfence`) between `id > NR_DOMAIN_WATCHDOG_TIMERS` and `test_bit(id, &d->watchdog_inuse_map)`.
    - `do_vm_assist()` (`xen/common/domain.c:2085`) was the only unprotected `type >= BITS_PER_LONG || !test_bit(type, &valid)` site found in that grep.

- **Optional features / modes / parameters:**
  - `HYPERVISOR_vm_assist`: unconditionally enabled for all PV64, HVM, and PVH domains on x86 (`xen/include/hypercall-defs.c:256`, `xen/arch/x86/include/asm/domain.h:786`); Qubes defaults do not disable it; no guest opt-in required.
  - `spec-ctrl`: Qubes enables standard Xen Spectre mitigations (`spec-ctrl` default), which do not globally insert `lfence` at arbitrary conditional branches (Xen relies on explicit `array_index_nospec()` / `evaluate_nospec()` for Spectre v1 bounds-check bypasses); guest cannot change host `spec-ctrl`.

- **Ratings:**
  - `defect: medium` — clear, direct omission of `array_index_nospec()` before x86 memory-operand `btl` / `lock btsl` / `lock btrl` on a raw guest hypercall register argument, matching the exact Spectre v1 pattern Xen fixed in `vlapic.c:684` (`f7f7cd5c58`), though practical exploitation requires Spectre v1 microarchitectural side-channel extraction rather than an architectural memory corruption.
  - `trigger under Qubes defaults: high` — `HYPERVISOR_vm_assist` is directly callable by any unprivileged HVM, PVH, PV64 stub domain, or driver domain under Qubes OS defaults with no special flags or preconditions (whether the side channel is practically readable on a specific CPU requires microarchitectural verification).
