# Findings for X44-0027

Chunk: `X44-0027` (`xen/arch/x86/cpu/vpmu.c:1-872`, `xen/arch/x86/cpu/vpmu_amd.c:1-599`, tree `r44`).

## Note on `scope.tsv` reachability
`scope.tsv` states: *"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default."*
- Verified: x86 vPMU is off by default (`opt_vpmu_enabled = 0`, `vpmu_mode = XENPMU_MODE_OFF` at `vpmu.c:35-36`; `qubes-vmm-xen/xen.spec.in` does not add `vpmu=` to `GRUB_CMDLINE_XEN_DEFAULT`; `SUPPORT.md:869-881` marks x86 vPMU disabled by default and not security supported). When off, guest entry points return immediately at `vpmu.c:92`, `vpmu.c:115`, and `vpmu.c:649`, and no runtime code in `vpmu_amd.c` executes.
- Correction to `scope.tsv`: **PV64 stub domains** (which Qubes runs for HVM qubes such as `sys-net` and `sys-usb`) also reach `vpmu_do_msr` (`pv/emul-priv-op.c:1025,1211`) and are the **only** unprivileged domains that pass `do_xenpmu_op`'s `!has_vlapic(current->domain)` gate (`vpmu.c:649`) when `vpmu=` is enabled on the Xen command line.

---

## LEAD X44-0027-01 | xen/arch/x86/cpu/vpmu.c:526 | pvpmu_finish(self) sends vpmu_save_force to stale or offline last_pcpu without stopping current pCPU counters

- **Path from attacker:**
  1. PV64 guest (e.g., stub domain) executes `HYPERVISOR_xenpmu_op(XENPMU_init)` -> `do_xenpmu_op` (`vpmu.c:640,749`) -> `pvpmu_init` (`vpmu.c:565,608`) -> `vpmu_arch_initialise` (`vpmu.c:398,428,436`), setting `VPMU_CONTEXT_ALLOCATED | VPMU_INITIALIZED`.
  2. On pCPU `X` (where `X != vpmu->last_pcpu`, e.g., `X != 0` initially because `last_pcpu` starts at `0`, or after migrating from a previous `last_pcpu`), the guest sets `VPMU_CONTEXT_LOADED` by executing a PMU `RDMSR`/`WRMSR` (`pv/emul-priv-op.c:1025,1211` -> `vpmu_do_msr` `vpmu.c:105,125,127` -> `amd_vpmu_do_wrmsr` `vpmu_amd.c:384` / `amd_vpmu_do_rdmsr` `vpmu_amd.c:405` or `core2_vpmu_msr_common_check` `vpmu_intel.c:511`) or `XENPMU_flush` (`vpmu.c:773` -> `vpmu_load` `vpmu.c:391` -> `amd_vpmu_load` `vpmu_amd.c:256` / `core2_vpmu_load` `vpmu_intel.c:430`). None of these update `vpmu->last_pcpu` (only `vpmu_save` at `vpmu.c:362` writes `last_pcpu`).
  3. Still on pCPU `X`, the guest executes `HYPERVISOR_xenpmu_op(XENPMU_finish)` with `params.vcpu == current->vcpu_id` -> `do_xenpmu_op` (`vpmu.c:753`) -> `pvpmu_finish` (`vpmu.c:616,624,627`, skips `vcpu_pause(v)` because `v == current`) -> `vpmu_cleanup` (`vpmu.c:535,542`) -> `vpmu_arch_destroy` (`vpmu.c:503,526-528`) -> `on_selected_cpus(cpumask_of(vpmu->last_pcpu), vpmu_save_force, v, 1)`.

- **What the attacker controls and what goes wrong:**
  The PV guest chooses `params.vcpu = current->vcpu_id`, configures PMU MSRs and `lapic_lvtpc` (unmasked), and calls `XENPMU_finish` without descheduling first.
  ```c
  /* xen/arch/x86/cpu/vpmu.c:623-627 */
  v = d->vcpu[params->vcpu];
  if ( v != current )
      vcpu_pause(v);

  vpmu_cleanup(v);

  /* xen/arch/x86/cpu/vpmu.c:526-532 */
  if ( vpmu_is_set(vpmu, VPMU_CONTEXT_LOADED) )
      on_selected_cpus(cpumask_of(vcpu_vpmu(v)->last_pcpu),
                       vpmu_save_force, v, 1);

  alternative_vcall(vpmu_ops.arch_vpmu_destroy, v);
  vpmu_reset(vpmu, VPMU_CONTEXT_ALLOCATED);
  ```
  Consequences:
  - `shown`: When `vpmu->last_pcpu != smp_processor_id()` and `last_pcpu` is online, `vpmu_save_force(v)` runs on the wrong physical CPU (`last_pcpu`), calling `arch_vpmu_save(v, 0)` which stops that pCPU's live hardware PMU counters (`wrmsrl(ctrls[i], 0)` at `vpmu_amd.c:282` or `wrmsrl(MSR_CORE_PERF_GLOBAL_CTRL, 0)` at `vpmu_intel.c:283`) belonging to another domain or dom0 and clears `per_cpu(last_vcpu, last_pcpu) = NULL` (`vpmu.c:351`).
  - `shown`: Hardware PMU counters and unmasked `APIC_LVTPC` on `smp_processor_id()` are never stopped or masked (`vpmu_save_force` also never masks `APIC_LVTPC`), while `vpmu_arch_destroy` clears `VPMU_CONTEXT_ALLOCATED` and `VPMU_INITIALIZED`; subsequent context switches skip `vpmu_save` (`vpmu.c:359`). On Intel, when any HVM/PVH guest whose `vpmu->context` has not been lazily allocated (`VPMU_INITIALIZED` set, `vpmu->context == NULL`) runs on that pCPU and the leftover counter overflows, `vpmu_do_interrupt` (`vpmu.c:187,307`) calls `core2_vpmu_do_interrupt` (`vpmu_intel.c:779,787`), which dereferences `NULL` `vpmu->context` (`core2_vpmu_cxt->global_status |= msr_content`) and crashes Xen.
  - `shown`: Unlike line 517, line 526 does not check `cpu_online(vpmu->last_pcpu)`. If `last_pcpu` was offlined before `v` migrated and loaded VPMU on another pCPU, `on_selected_cpus(..., wait=1)` hits `ASSERT(cpumask_subset(selected, &cpu_online_map))` (`xen/common/smp.c:54`) in debug builds or spins forever holding `call_lock` (`xen/common/smp.c:69-70`) in release builds, hanging the host.

- **Preconditions under Qubes defaults:**
  Requires Xen booted with `vpmu=1` (off by default in Qubes) and an untrusted PV64 domain (such as a compromised PV64 stub domain, 1 vCPU suffices). XSM is off (dummy `xsm_pmu_op` allows `XENPMU_init`/`XENPMU_finish` via `XSM_HOOK`). The offline-CPU hang additionally requires a CPU offline event (e.g., dom0 CPU hot-unplug). Not established: exact probability of scheduling an unallocated Intel HVM guest onto pCPU `X` before another PMU-using vCPU runs on `X` (controllable by workload timing).

- **Decisive observation for a lab test:**
  With `vpmu=1`, have a PV64 guest on pCPU `X != 0` call `XENPMU_init`, read/write a PMU MSR (without migrating or blocking), and call `XENPMU_finish` for itself. Verify via Xen trace/debug logging that `vpmu_save_force` executes on pCPU `0` while hardware PMU control MSRs remain enabled and `APIC_LVTPC` remains unmasked on pCPU `X`; on Intel, scheduling an HVM/PVH guest that has not touched PMU MSRs onto pCPU `X` when the counter overflows produces a Xen page-fault panic at `core2_vpmu_do_interrupt`. With `last_pcpu` offlined first, `XENPMU_finish` hangs inside `on_selected_cpus`.

- **Duplicate search:**
  - `git log -L 520,535:xen/arch/x86/cpu/vpmu.c` and `git log -L 616,631:xen/arch/x86/cpu/vpmu.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): last touched by `75a16d4c5f`, `d95cf9d605`, and `be18e39d2f`; identical code remains unfixed.
  - `xsa-history.tsv`: `XSA-163` (`be18e39d2f`) moved `vpmu_cleanup` into `vpmu_destroy` and added `vpmu_reset(vpmu, VPMU_CONTEXT_ALLOCATED)`, but did not fix `last_pcpu` or `pvpmu_finish(self)`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory or issue for `vpmu_arch_destroy` / `pvpmu_finish`.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu.c:501-531,614-629`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_arch_destroy`: checked `vpmu_cleanup`, `amd_vpmu_destroy`, `core2_vpmu_destroy`, `arch_vcpu_destroy`, `pvpmu_finish`. `cpu_callback` (`vpmu.c:793-807`) also omits checking `vpmu->last_pcpu == cpu` before calling `vpmu_save_force(vcpu)`, though `cpu_callback` is dom0-only (`CPU_DYING`).
  - `xenidx.py query --tree r44 "on_selected_cpus vcpu last_pcpu save or destroy without checking cpu_online"`: checked `vpmu_save`, `altp2m_vcpu_destroy`, `cpu_callback`, `paging_vcpu_teardown`, `pv_vcpu_destroy`, `arch_vcpu_destroy`. Only `vpmu_arch_destroy` and disabled `mem_sharing.c:1683` (`CONFIG_MEM_SHARING` off) use `last_pcpu` with `on_selected_cpus`.

- **Optional features / Qubes defaults:**
  - `vpmu=` Xen command-line option: default off (`opt_vpmu_enabled = 0`, `vpmu_mode = XENPMU_MODE_OFF` at `vpmu.c:35-36`; `qubes-vmm-xen/xen.spec.in` sets only `smt=off` and grant-table limits in `GRUB_CMDLINE_XEN_DEFAULT`). Guest cannot change it.
  - `XENPMU_mode_set`: dom0-only (`XSM_PRIV`), cannot enable vPMU unless `opt_vpmu_enabled == 1` (`vpmu.c:649`).

- **Ratings:**
  - `defect: high` — Unambiguous stale-pCPU IPI, missing `cpu_online` check, cross-CPU counter disruption, and Intel host NULL-deref crash chain.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `vpmu=` is disabled by default and guests cannot enable it.

---

## LEAD X44-0027-02 | xen/arch/x86/cpu/vpmu.c:507 | vpmu_arch_destroy leaves VPMU_INITIALIZED set when !VPMU_CONTEXT_ALLOCATED, bypassing Intel pmu_version==0 disablement and breaking vpmu_count

- **Path from attacker:**
  1. On Intel with `vpmu=1`, an HVM/PVH domain is created: `arch_vcpu_create` (`domain.c:559`) -> `vpmu_initialise` (`vpmu.c:485-494`) -> `get_vpmu` (`vpmu_count++`, sets `VPMU_AVAILABLE`) and `vpmu_arch_initialise` (`vpmu.c:398-438`) -> `core2_vpmu_initialise` (`vpmu_intel.c:815-877`, does NOT allocate `vpmu->context` for HVM) -> sets `VPMU_INITIALIZED` (`vpmu.c:436`).
  2. Toolstack sets CPUID policy with `p->basic.pmu_version == 0` -> `domain_update_cpu_policy` (`domain.c:460-462`) -> `vpmu_destroy` (`vpmu.c:558-563`) -> `vpmu_cleanup` (`vpmu.c:542`) -> `vpmu_arch_destroy` (`vpmu.c:507-508`, returns early because `!VPMU_CONTEXT_ALLOCATED`, never calling `vpmu_clear`), then `put_vpmu` (`vpmu.c:474-475`, decrements `vpmu_count--` and clears `VPMU_AVAILABLE`).
  3. The guest executes `RDMSR`/`WRMSR` on any Intel PMU MSR -> `vmx_msr_{read,write}_intercept` (`vmx.c:3514,3825`) -> `vpmu_do_msr` (`vpmu.c:105,121-127`) -> `core2_vpmu_do_{rd,wr}msr` -> `core2_vpmu_msr_common_check` (`vpmu_intel.c:503-514`).

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/cpu/vpmu.c:503-508 */
  static void vpmu_arch_destroy(struct vcpu *v)
  {
      struct vpmu_struct *vpmu = vcpu_vpmu(v);

      if ( !vpmu_is_set(vpmu, VPMU_CONTEXT_ALLOCATED) )
          return;

  /* xen/arch/x86/cpu/vpmu.c:120-127 */
      vpmu = vcpu_vpmu(curr);
      if ( !vpmu_is_set(vpmu, VPMU_INITIALIZED) )
          goto nop;
  ```
  Consequences:
  - `shown`: `VPMU_INITIALIZED` (plus `VPMU_CPU_HAS_DS` / `VPMU_CPU_HAS_BTS` if set) remains set after `vpmu_destroy`, and `vpmu_do_msr` checks only `VPMU_INITIALIZED`, not `vpmu_available(curr)`. An HVM/PVH guest whose domain policy explicitly disabled VPMU (`pmu_version == 0`) still allocates `vpmu->context` on first MSR access, programs hardware PMU counters, and clears VMX MSR intercepts via `core2_vpmu_set_msr_bitmap` (`vpmu_intel.c:208-230,514`).
  - `shown`: Because `put_vpmu` already decremented `vpmu_count` to `0`, dom0 calling `XENPMU_mode_set(XENPMU_MODE_OFF)` or `XENPMU_mode_set(XENPMU_MODE_ALL)` succeeds (`vpmu.c:692`). Once `vpmu_mode` leaves `SELF | HV`, `vpmu_switch_from`/`vpmu_switch_to` (`asm/vpmu.h:125,131`) stop running, so `core2_vpmu_unset_msr_bitmap` is never called and the guest retains direct, unintercepted hardware `RDMSR`/`WRMSR` access to `MSR_CORE_PERF_FIXED_CTR*`, `MSR_IA32_PERFCTR*`, and `RDMSR` access to `EVNTSEL`/`FIXED_CTR_CTRL`/`DS_AREA` even while VPMU is `OFF` or dom0 is profiling the whole system in `XENPMU_MODE_ALL`.

- **Preconditions under Qubes defaults:**
  Requires Intel CPU, Xen booted with `vpmu=1` (off by default in Qubes), and an HVM/PVH domain configured with `pmu_version == 0` in CPUID policy; the unintercepted-after-mode-change consequence additionally requires dom0 to switch `vpmu_mode` to `OFF` or `ALL` while the guest runs.

- **Decisive observation for a lab test:**
  On Intel with `vpmu=1`, create an HVM/PVH guest with CPUID leaf `0xa` masked (`pmu_version == 0`). Observe in the guest that `WRMSR`/`RDMSR` to `MSR_P6_PERFCTR0` (`0xc1`) and `MSR_P6_EVNTSEL0` (`0x186`) still program and count hardware events (instead of returning 0 from `nop:`) and that `XENPMU_mode_set(XENPMU_MODE_ALL)` from dom0 succeeds without `-EBUSY` while the guest continues reading live physical counter MSRs directly without VM exits.

- **Duplicate search:**
  - `git log -L 503,512:xen/arch/x86/cpu/vpmu.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): last touched by `4a970125d1` and `ed80171556`; still unfixed.
  - `xsa-history.tsv`: `XSA-163` (`be18e39d2f`) touched `vpmu_arch_destroy` but left the early return at line 507 unchanged.
  - Tracker grep: no existing entry.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu.c:501-506`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_arch_destroy`: checked `amd_vpmu_destroy` (`vpmu_amd.c:414`) and `core2_vpmu_destroy` (`vpmu_intel.c:802`). Both call `vpmu_clear(vpmu)` when reached, and AMD allocates `vpmu->context` eagerly in `amd_vpmu_initialise` (`vpmu_amd.c:475-500`), so the early-return bypass hits Intel HVM/PVH specifically (and any PV vCPU whose `VPMU_CONTEXT_ALLOCATED` was lost via LEAD-05).
  - `xenidx.py query --tree r44 "on_selected_cpus vcpu last_pcpu save or destroy without checking cpu_online"`: checked `vpmu_save`, `arch_vcpu_destroy`, `pv_vcpu_destroy`; none share this flag-clearing omission.

- **Optional features / Qubes defaults:**
  - `vpmu=`: default off in Xen and Qubes (`vpmu.c:35-36`, `qubes-vmm-xen/xen.spec.in`); guest cannot change it.
  - Domain CPUID `pmu_version == 0`: controlled by toolstack/libxl domain config; guest cannot change it.

- **Ratings:**
  - `defect: high` — Directly breaks per-domain VPMU disablement, `vpmu_count` invariant, and VMX MSR-bitmap isolation across `XENPMU_mode_set`.
  - `trigger under Qubes defaults: low` — Requires non-default Xen `vpmu=1`.

---

## LEAD X44-0027-03 | xen/arch/x86/cpu/vpmu.c:92 | vpmu_lvtpc_update lets unprivileged HVM/PVH guests write physical APIC_LVTPC in XENPMU_MODE_ALL or without VPMU_INITIALIZED

- **Path from attacker:**
  1. HVM or PVH guest writes to its virtual LAPIC `APIC_LVTPC` register via MMIO (`vlapic_mmio_write` -> `vlapic_reg_write` `xen/arch/x86/hvm/vlapic.c:790,889`), x2APIC WRMSR (`guest_wrmsr_x2apic` -> `vlapic_reg_write`), or APICv write (`vlapic_apicv_write` `vlapic.c:980` -> `vlapic_reg_write`).
  2. `vlapic_reg_write` (`vlapic.c:888-889`) unconditionally calls `vpmu_lvtpc_update(val)` (`vpmu.c:87-103`).

- **What the attacker controls and what goes wrong:**
  The guest controls bit 16 (`APIC_LVT_MASKED`) of `val`.
  ```c
  /* xen/arch/x86/cpu/vpmu.c:87-103 */
  void vpmu_lvtpc_update(uint32_t val)
  {
      struct vpmu_struct *vpmu;
      struct vcpu *curr = current;

      if ( likely(vpmu_mode == XENPMU_MODE_OFF) )
          return;

      vpmu = vcpu_vpmu(curr);

      vpmu->hw_lapic_lvtpc = PMU_APIC_VECTOR | (val & APIC_LVT_MASKED);

      /* Postpone APIC updates for PV(H) guests if PMU interrupt is pending */
      if ( has_vlapic(curr->domain) || !vpmu->xenpmu_data ||
           !vpmu_is_set(vpmu, VPMU_CACHED) )
          apic_write(APIC_LVTPC, vpmu->hw_lapic_lvtpc);
  }
  ```
  Unlike `vpmu_do_msr` (`vpmu.c:115-122`), `vpmu_lvtpc_update` does not check `(vpmu_mode & XENPMU_MODE_ALL) && !is_hardware_domain(curr->domain)` and does not check `VPMU_INITIALIZED` or `vpmu_available(curr)`. Furthermore, `vpmu_save` (`vpmu.c:359-360,372`) returns early without masking `APIC_LVTPC` when `!VPMU_CONTEXT_LOADED`.
  Consequences:
  - `shown`: When dom0 enables host-wide profiling (`vpmu_mode == XENPMU_MODE_ALL`), `vpmu_switch_from`/`vpmu_switch_to` do not run (`asm/vpmu.h:125,131`). Any unprivileged HVM or PVH guest writing `APIC_LVTPC` directly overwrites the physical CPU's `APIC_LVTPC` register, masking dom0's PMU interrupts on that pCPU indefinitely or unmasking `APIC_LVTPC` while dom0 has `VPMU_CACHED` set.
  - `shown`: In `XENPMU_MODE_SELF`/`XENPMU_MODE_HV`, an HVM/PVH guest without `VPMU_CONTEXT_LOADED` (or without `VPMU_INITIALIZED`/`VPMU_AVAILABLE`) can unmask physical `APIC_LVTPC`, and `vpmu_save` skips line 372 on context switch out, leaving physical `APIC_LVTPC` unmasked for subsequent vCPUs.

- **Preconditions under Qubes defaults:**
  Requires Xen booted with `vpmu=1` (off by default in Qubes); for the `XENPMU_MODE_ALL` interference, dom0 must also set `XENPMU_MODE_ALL`. Any default HVM or PVH qube (has `X86_EMU_LAPIC`, i.e., `has_vlapic == true`) can trigger it with a single vLAPIC write.

- **Decisive observation for a lab test:**
  With `vpmu=1` and dom0 profiling in `XENPMU_MODE_ALL`, have an unprivileged HVM or PVH guest write `APIC_LVT_MASKED` (`0x10000`) to its vLAPIC `APIC_LVTPC` register (`0x340` / x2APIC MSR `0x834`). Observe that the host pCPU's physical `APIC_LVTPC` becomes masked (`0x10000 | PMU_APIC_VECTOR`) and dom0 stops receiving PMU interrupts from that pCPU even after context switches.

- **Duplicate search:**
  - `git log -L 87,103:xen/arch/x86/cpu/vpmu.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): last touched by `fee4100a9e`; unfixed.
  - `xsa-history.tsv`: not addressed by XSA-146/152/163/269.
  - Tracker grep: no existing entry.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu.c:85-101`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_lvtpc_update` and `xenidx.py query --tree r44 "write physical APIC LVTPC register from guest vlapic write without checking mode"`: checked `vlapic_reg_write` (`vlapic.c:888-889`), `vlapic_apicv_write` (`vlapic.c:966-983`, routes into `vlapic_reg_write`), `vlapic_mmio_write`, `is_vlapic_lvtpc_enabled`, `vlapic_do_init` (does not call `vpmu_lvtpc_update`). No other vLAPIC register writes directly to a physical LAPIC LVT entry.

- **Optional features / Qubes defaults:**
  - `vpmu=`: default off in Xen and Qubes (`vpmu.c:35-36`, `qubes-vmm-xen/xen.spec.in`); guest cannot change it.
  - `X86_EMU_LAPIC` (`has_vlapic`): on by default for all HVM and PVH domains (`libxl_x86.c:16`, `xen/arch/x86/include/asm/domain.h:514`).

- **Ratings:**
  - `defect: medium` — Clean cross-domain hardware LAPIC state violation in `XENPMU_MODE_ALL` and unmasked-LVTPC leak across context switches.
  - `trigger under Qubes defaults: low` — Requires non-default Xen `vpmu=1` (and `XENPMU_MODE_ALL` for dom0 profiling disruption).

---

## LEAD X44-0027-04 | xen/arch/x86/cpu/vpmu.c:389 | vpmu_load/XENPMU_flush unmask APIC_LVTPC with IRQs enabled before AMD context_load, leaking prior domain hardware counters and corrupting VPMU flags

- **Path from attacker:**
  1. Victim domain runs with AMD VPMU on pCPU `P`, then is context-switched out: `vpmu_switch_from` -> `vpmu_save` (`vpmu.c:367`) -> `amd_vpmu_save` (`vpmu_amd.c:281-282`) writes `0` to `ctrls[0..num_counters-1]` but leaves hardware `counters[0..num_counters-1]` holding the victim's counter values.
  2. Attacker PV64 guest (e.g., stub domain) runs on pCPU `P` and invokes `HYPERVISOR_xenpmu_op(XENPMU_flush)` (`vpmu.c:764-779`, clearing `VPMU_CACHED` at line 771, unmasking `APIC_LVTPC` via `vpmu_lvtpc_update` at line 772, and calling `vpmu_load(curr, 1)` at line 773) or is scheduled in via `context_switch` (`domain.c:2235`, interrupts enabled) -> `vpmu_switch_to` -> `vpmu_load` (`vpmu.c:375-396`).
  3. `vpmu_load` writes unmasked `APIC_LVTPC` at `vpmu.c:389` with interrupts enabled before calling `amd_vpmu_load` (`vpmu_amd.c:201,256-258`), which sets `VPMU_CONTEXT_LOADED` and calls `context_load` (`vpmu_amd.c:186,194-198`).
  4. Inside `context_load`, counter `0` overflows immediately after `wrmsrl(ctrls[0], ctrl_regs[0])` (before loop iterations `i = 1..num_counters-1`), firing `pmu_interrupt` (`apic.c:1328`) -> `vpmu_do_interrupt` (`vpmu.c:204-206`) -> `amd_vpmu_save(v, 1)` (`vpmu_amd.c:293,306-307`) -> `context_save` (`vpmu_amd.c:271-272`).

- **What the attacker controls and what goes wrong:**
  The PV64 guest controls `xenpmu_data->pmu.l.lapic_lvtpc` (`0`, unmasked) and `xenpmu_data->pmu.c.amd.regs[]` (`counter_regs[0]` near 48-bit overflow `0xffffffffffff`, `ctrl_regs[0]` with `EN | INT | OS | USR | cycles`).
  ```c
  /* xen/arch/x86/cpu/vpmu.c:389-393 */
  apic_write(APIC_LVTPC, vpmu->hw_lapic_lvtpc);
  /* Arch code needs to set VPMU_CONTEXT_LOADED */
  ret = alternative_call(vpmu_ops.arch_vpmu_load, v, from_guest);

  /* xen/arch/x86/cpu/vpmu_amd.c:194-198 */
  for ( i = 0; i < num_counters; i++ )
  {
      wrmsrl(counters[i], counter_regs[i]);
      wrmsrl(ctrls[i], ctrl_regs[i]);
  }
  ```
  Additionally, `vpmu_save` (`vpmu.c:365-372`) runs with IRQs enabled and masks `APIC_LVTPC` only at line 372 after `arch_vpmu_save`, allowing re-entrant `vpmu_do_interrupt` -> `arch_vpmu_save(v, 1)` during `vpmu_save`.
  Consequences:
  - `shown`: Because `wrmsrl` takes tens to hundreds of cycles, counter `0` overflows before `context_load` writes `counters[1..num_counters-1]`. `vpmu_do_interrupt` -> `amd_vpmu_save(v, 1)` -> `context_save` executes `rdmsrl(counters[0..num_counters-1])` and copies all slots into the attacker's shared `xenpmu_data`, disclosing the previous domain's unzeroed hardware PMU counter values `1..num_counters-1`.
  - `shown`: `vpmu_do_interrupt` clears `VPMU_CONTEXT_LOADED` and sets `VPMU_CACHED` (`vpmu.c:206,293`); when the interrupt returns, `context_load` finishes loop iterations `i = 1..num_counters-1`, enabling `ctrls[1..num_counters-1]` in hardware while `VPMU_CONTEXT_LOADED` is clear, so subsequent `vpmu_save` skips stopping them (`vpmu.c:359`).

- **Preconditions under Qubes defaults:**
  Requires AMD or Hygon CPU, Xen booted with `vpmu=1` (off by default in Qubes), and an untrusted PV64 domain (e.g., stub domain, 1 vCPU suffices) sharing a pCPU with another domain using PMU counters.

- **Decisive observation for a lab test:**
  On an AMD host with `vpmu=1`, have Domain A load known non-zero values into `PERFCTR1..5` and switch out; then have PV64 Domain B execute `XENPMU_flush` with `lapic_lvtpc = 0`, `counters[0] = 0xffffffffffff`, `ctrls[0]` enabled with `INT | OS | UnhaltedCycles`, and `counters[1..5] = 0`. Observe `VIRQ_XENPMU` firing during `XENPMU_flush` with Domain A's hardware `PERFCTR1..5` values appearing in Domain B's `xenpmu_data->pmu.c.amd.regs[1..5]` and hardware `ctrls[1..5]` left enabled after `VPMU_CONTEXT_LOADED` is cleared.

- **Duplicate search:**
  - `git log -L 354,396:xen/arch/x86/cpu/vpmu.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): `defa4e51d2` removed the old lazy-load IPIs in `vpmu_load` but kept `apic_write(APIC_LVTPC, ...)` before `arch_vpmu_load` with IRQs enabled and `apic_write` after `arch_vpmu_save`.
  - `xsa-history.tsv`: not fixed by XSA-146/152/163/269.
  - Tracker grep: no existing entry.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu.c:352-394`, `xen/arch/x86/cpu/vpmu_amd.c:186-199,256-282`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_load` and `xenidx.py query --tree r44 "unmask APIC LVTPC or enable interrupts before loading hardware PMU MSRs"`: checked `core2_vpmu_load` / `__core2_vpmu_load` (`vpmu_intel.c:305-340,401-435`). On Intel PV, `__core2_vpmu_load` writes `MSR_CORE_PERF_GLOBAL_CTRL` last (`vpmu_intel.c:334`), after all fixed/arch counters and controls, so Intel avoids the mid-loop counter leak (though `vpmu_load` still unmasks `APIC_LVTPC` before `__core2_vpmu_load` and `vpmu_save` masks it after `core2_vpmu_save`).

- **Optional features / Qubes defaults:**
  - `vpmu=`: default off in Xen and Qubes (`vpmu.c:35-36`, `qubes-vmm-xen/xen.spec.in`); guest cannot change it.

- **Ratings:**
  - `defect: high` — Deterministic cross-domain hardware register disclosure into guest-readable shared memory plus post-IRQ hardware counter state corruption.
  - `trigger under Qubes defaults: low` — Requires non-default Xen `vpmu=1` on an AMD/Hygon host.

---

## LEAD X44-0027-05 | xen/arch/x86/cpu/vpmu.c:600 | pvpmu_init races unpaused target vCPU on non-atomic vpmu->flags and leaks xenpmu_data / returns 0 on vpmu_arch_initialise failure

- **Path from attacker:**
  1. PV64 guest calls `HYPERVISOR_xenpmu_op(XENPMU_init)` -> `do_xenpmu_op` (`vpmu.c:749`) -> `pvpmu_init` (`vpmu.c:565-614`) targeting another vCPU (`params->vcpu != current->vcpu_id`).
  2. Concurrently, target vCPU `v` invokes `HYPERVISOR_xenpmu_op(XENPMU_flush)` (`vpmu.c:764-779`) or `XENPMU_lvtpc_set` (`vpmu.c:756-762`), which check only `xenpmu_data != NULL` without holding `vpmu->vpmu_lock` or checking `VPMU_INITIALIZED`.

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/cpu/vpmu.c:600-613 */
  v->arch.vpmu.xenpmu_data = __map_domain_page_global(page);
  if ( !v->arch.vpmu.xenpmu_data )
  {
      spin_unlock(&vpmu->vpmu_lock);
      put_page_and_type(page);
      return -ENOMEM;
  }

  if ( vpmu_arch_initialise(v) )
      put_vpmu(v);

  spin_unlock(&vpmu->vpmu_lock);

  return 0;
  ```
  Unlike `pvpmu_finish` (`vpmu.c:624-625`), `pvpmu_init` does not pause target vCPU `v` (nor serialize against `v`), yet publishes `v->arch.vpmu.xenpmu_data` before `vpmu_arch_initialise(v)`. All `vpmu_set`/`vpmu_reset` helpers (`asm/vpmu.h:77-84`) perform non-atomic `|=` / `&= ~` on `u32 flags`.
  Consequences:
  - `shown`: Between lines 600 and 611, target vCPU `v` running `XENPMU_flush` (`vpmu.c:771`) executes non-atomic `vpmu_reset(vpmu, VPMU_CACHED)` concurrently with `pvpmu_init` -> `vpmu_arch_initialise` executing non-atomic `vpmu_set(vpmu, VPMU_CONTEXT_ALLOCATED)` (`vpmu_amd.c:500` / `vpmu_intel.c:481`) and `vpmu_set(vpmu, VPMU_INITIALIZED)` (`vpmu.c:436`). A lost `VPMU_CONTEXT_ALLOCATED` bit causes subsequent `XENPMU_finish` -> `vpmu_arch_destroy` to return early at `vpmu.c:507`, leaking `vpmu->context` (and `priv_context` on Intel) and leaving `VPMU_INITIALIZED` set; a subsequent `XENPMU_init` then hits `ASSERT(!(vpmu->flags & ~VPMU_AVAILABLE) && !vpmu->context)` (`vpmu.c:411`) in debug builds or leaks Xen heap allocations repeatedly in release builds.
  - `shown`: If `vpmu_arch_initialise(v)` fails (e.g., `-ENOMEM`), lines 608-613 call `put_vpmu(v)` (decrementing `vpmu_count` and clearing `VPMU_AVAILABLE`), fail to unmap or release `v->arch.vpmu.xenpmu_data`, and return `0` (success) to the guest; the guest can continue calling `XENPMU_lvtpc_set` -> `vpmu_lvtpc_update` even after `vpmu_count == 0` allows dom0 to switch `vpmu_mode` to `XENPMU_MODE_ALL`.

- **Preconditions under Qubes defaults:**
  Requires Xen booted with `vpmu=1` (off by default in Qubes). The cross-vCPU race requires a PV64 domain with at least 2 vCPUs (note: default Qubes PV64 stub domains have `max_vcpus = 1` per `libxl_dm.c:2085`). The error-path bug triggers on any 1-vCPU PV64 guest if `vpmu_arch_initialise` returns an error (e.g., Xen heap allocation failure).

- **Decisive observation for a lab test:**
  On a 2-vCPU PV64 guest with `vpmu=1`, repeatedly race `XENPMU_init(vcpu=1)` / `XENPMU_finish(vcpu=1)` on vCPU 0 against tight `XENPMU_flush` calls on vCPU 1. Observe lost `VPMU_CONTEXT_ALLOCATED` leading to `ASSERT` failure at `vpmu.c:411` (debug build) or monotonic Xen `xmalloc` heap growth (`vpmu->context` leaks) across `init`/`finish` cycles (release build).

- **Duplicate search:**
  - `git log -L 590,614:xen/arch/x86/cpu/vpmu.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): last touched by `4a970125d1` and `a8b551321e`; unfixed.
  - `xsa-history.tsv`: not fixed by XSA-146/152/163/269.
  - Tracker grep: no existing entry.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu.c:598-611`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:pvpmu_init` and `xenidx.py query --tree r44 "map guest domain page onto vcpu pointer before initializing without pausing vcpu"`: checked `map_guest_area` (`xen/common/domain.c:1848-1958`), `viridian_map_guest_page` (`viridian.c:1047-1078`), and `event_fifo.c:map_guest_page`. `map_guest_area` properly acquires `hypercall_deadlock_mutex` and calls `vcpu_pause(v)` when `v != current` before publishing the mapped pointer and rolls back on error — highlighting the exact safeguards missing from `pvpmu_init` (and `hypercall_deadlock_mutex` missing from `pvpmu_finish`, see LEAD-10).

- **Optional features / Qubes defaults:**
  - `vpmu=`: default off in Xen and Qubes (`vpmu.c:35-36`, `qubes-vmm-xen/xen.spec.in`); guest cannot change it.
  - Multi-vCPU PV64 domain: Qubes PV64 stub domains default to `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`); guest cannot change it.

- **Ratings:**
  - `defect: medium` — Clear missing pause/synchronization race on non-atomic flags (heap leak / debug ASSERT) and broken error rollback returning `0`.
  - `trigger under Qubes defaults: low` — Requires non-default Xen `vpmu=1` (and 2-vCPU PV domain for the race).

---

## LEAD X44-0027-06 | xen/arch/x86/cpu/vpmu.c:572 | pvpmu_init and pvpmu_finish index d->vcpu[params->vcpu] without array_index_nospec()

- **Path from attacker:**
  1. PV64 guest invokes `HYPERVISOR_xenpmu_op(XENPMU_init | XENPMU_finish, arg)` -> `do_xenpmu_op` (`vpmu.c:640,663,749,753`) -> `pvpmu_init` (`vpmu.c:572,575`) or `pvpmu_finish` (`vpmu.c:620,623`).

- **What the attacker controls and what goes wrong:**
  `params->vcpu` is a guest-supplied `uint32_t` copied from `arg`.
  ```c
  /* xen/arch/x86/cpu/vpmu.c:572-576 */
  if ( (params->vcpu >= d->max_vcpus) || (d->vcpu[params->vcpu] == NULL) )
      return -EINVAL;

  v = d->vcpu[params->vcpu];
  vpmu = vcpu_vpmu(v);

  /* xen/arch/x86/cpu/vpmu.c:620-625 */
  if ( (params->vcpu >= d->max_vcpus) || (d->vcpu[params->vcpu] == NULL) )
      return;

  v = d->vcpu[params->vcpu];
  ```
  Xen provides `domain_vcpu(d, vcpu_id)` (`xen/include/xen/sched.h:1091-1097`) using `array_index_nospec(vcpu_id, d->max_vcpus)` for this exact lookup, and Qubes builds with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`. Neither `pvpmu_init` nor `pvpmu_finish` uses `domain_vcpu()` or `array_index_nospec()`.
  Consequences:
  - `shown`: Under speculative execution (Spectre v1), an out-of-bounds `params->vcpu >= d->max_vcpus` can speculatively load an out-of-bounds pointer from `d->vcpu[params->vcpu]` and dereference it (`vpmu_available(v)` at `vpmu.c:578` or `v->pause_count` inside `vcpu_pause(v)` at `vpmu.c:625`), forming a speculative bounds-check bypass gadget.

- **Preconditions under Qubes defaults:**
  Requires Xen booted with `vpmu=1` (off by default in Qubes) and an untrusted PV64 guest (e.g., stub domain, 1 vCPU suffices).

- **Decisive observation for a lab test:**
  Static inspection of compiled `pvpmu_init` and `pvpmu_finish` in `xen-syms` confirms the absence of `cmp`/`sbb`/`and` nospec masking between `params->vcpu >= d->max_vcpus` and the `d->vcpu[params->vcpu]` load, unlike `domain_vcpu()` call sites.

- **Duplicate search:**
  - `git log -L 565,580:xen/arch/x86/cpu/vpmu.c` and `git log -L 616,631:xen/arch/x86/cpu/vpmu.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): never converted to `domain_vcpu()`; still unfixed.
  - `xsa-history.tsv`: not addressed.
  - Tracker grep: no existing entry.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu.c:570-573,618-621`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:pvpmu_finish` and `xenidx.py query --tree r44 "index d->vcpu array with guest vcpu id without array_index_nospec"`: checked `domain_vcpu` (`xen/include/xen/sched.h:1091`, uses `array_index_nospec`), `choose_hwdom_vcpu` (`vpmu.c:151`, host-only `smp_processor_id() % max_vcpus`). Within `vpmu_amd.c:348-351`, `ctrl_rsvd[idx]` also omits `array_index_nospec` after range checks in `get_pmu_reg_type`, though callers already restrict `msr` to fixed switch constants.

- **Optional features / Qubes defaults:**
  - `vpmu=`: default off in Xen and Qubes (`vpmu.c:35-36`, `qubes-vmm-xen/xen.spec.in`); guest cannot change it.
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`: enabled in Qubes `xen/.config`.

- **Ratings:**
  - `defect: low` — Missing Spectre v1 `array_index_nospec` hardening where Xen provides `domain_vcpu()`.
  - `trigger under Qubes defaults: low` — Requires non-default Xen `vpmu=1`.

---

## LEAD X44-0027-07 | xen/arch/x86/cpu/vpmu.c:187 | vpmu_do_interrupt lacks VPMU_CONTEXT_ALLOCATED check and synchronization on sampling->arch.vpmu in XENPMU_MODE_ALL

- **Path from attacker:**
  1. Hardware PMU overflow triggers `pmu_interrupt` (`xen/arch/x86/apic.c:1328`) -> `vpmu_do_interrupt` (`vpmu.c:163-323`).
  2. Path A (Intel HVM/PVH without `VPMU_CONTEXT_ALLOCATED`): `sampling == current` has `VPMU_INITIALIZED` set (`vpmu.c:187`) and `vpmu->context == NULL`, falls through to `vpmu.c:307` -> `core2_vpmu_do_interrupt` (`vpmu_intel.c:779,787`).
  3. Path B (`vpmu_mode & XENPMU_MODE_ALL`): any untrusted guest running on pCPU `B` experiences a PMU overflow -> `sampling = choose_hwdom_vcpu()` (`vpmu.c:179`, `hardware_domain->vcpu[B % hardware_domain->max_vcpus]`) -> accesses `sampling->arch.vpmu` (`xenpmu_data`, `flags`, `context`) at `vpmu.c:194-295` with no lock while other pCPUs or dom0's `XENPMU_finish` concurrently modify/free them.
  4. Path C (PVH dom0 in `SELF`/`HV` mode on idle PMI): `sampled` is `DOMID_IDLE`, `sampling = choose_hwdom_vcpu()` has `has_vlapic == true`, skips line 191, hits `ASSERT(sampling == sampled)` at `vpmu.c:305`.

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/cpu/vpmu.c:186-206 */
  vpmu = vcpu_vpmu(sampling);
  if ( !vpmu_is_set(vpmu, VPMU_INITIALIZED) )
      return;

  /* PV(H) guest */
  if ( !has_vlapic(sampling->domain) || (vpmu_mode & XENPMU_MODE_ALL) )
  {
      const struct cpu_user_regs *cur_regs;
      uint64_t *flags = &vpmu->xenpmu_data->pmu.pmu_flags;
      domid_t domid;

      if ( !vpmu->xenpmu_data )
          return;

      if ( vpmu_is_set(vpmu, VPMU_CACHED) )
          return;

      /* PV guest will be reading PMU MSRs from xenpmu_data */
      vpmu_set(vpmu, VPMU_CONTEXT_SAVE | VPMU_CONTEXT_LOADED);
      alternative_vcall(vpmu_ops.arch_vpmu_save, sampling, 1);
      vpmu_reset(vpmu, VPMU_CONTEXT_SAVE | VPMU_CONTEXT_LOADED);
  ```
  Consequences:
  - `shown`: Missing `VPMU_CONTEXT_ALLOCATED` check at line 187 allows `core2_vpmu_do_interrupt` (`vpmu_intel.c:779,787`) to dereference `NULL` `vpmu->context` when a PMI arrives on an Intel HVM/PVH vCPU before first MSR access (directly reachable via LEAD-01).
  - `shown`: In `XENPMU_MODE_ALL`, `vpmu_do_interrupt` runs locklessly on `hardware_domain->vcpu[smp_processor_id() % max_vcpus]` while `pvpmu_finish` only pauses the dom0 vCPU (not remote pCPUs running guests). Concurrent guest-triggered PMIs on pCPU `B` race with `vpmu_cleanup` (`vpmu.c:542-554`) calling `unmap_domain_page_global(xenpmu_data)` and `xfree(vpmu->context)` -> use-after-free / unmapped page fault crashing Xen; when `nr_cpu_ids > hardware_domain->max_vcpus`, multiple pCPUs also concurrently corrupt `sampling->arch.vpmu.flags` and `xenpmu_data`.
  - `shown`: Line 194 evaluates `&vpmu->xenpmu_data->pmu.pmu_flags` before checking `if (!vpmu->xenpmu_data)` (C UB). Line 305 hits `ASSERT(sampling == sampled)` (or passes idle `current` with `vpmu->context == NULL` to `vpmu_ops.do_interrupt` in release builds) if `hardware_domain` is PVH in `SELF`/`HV` mode.

- **Preconditions under Qubes defaults:**
  Requires Xen booted with `vpmu=1` (off by default in Qubes). Path A is triggerable by a PV64 guest combined with an Intel HVM/PVH guest (via LEAD-01). Path B requires dom0 to use `XENPMU_MODE_ALL` (and either `nr_cpu_ids > dom0->max_vcpus` or dom0 calling `XENPMU_finish` while guests run). Path C requires PVH dom0 (Qubes uses PV dom0 by default).

- **Decisive observation for a lab test:**
  For Path A, combine with LEAD-01 on Intel and observe NULL-pointer dereference in `core2_vpmu_do_interrupt`. For Path B, run `XENPMU_MODE_ALL` on a host where `nr_cpu_ids > dom0->max_vcpus` (or cycle `XENPMU_init`/`XENPMU_finish` in dom0 while guests run busy loops generating PMIs) and observe concurrent `vpmu_do_interrupt` racing `unmap_domain_page_global` / `xfree(vpmu->context)` (page fault / use-after-free in Xen).

- **Duplicate search:**
  - `git log -L 175,208:xen/arch/x86/cpu/vpmu.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): last touched by `d95cf9d605`, `5e2bfc23f7`, `12ab91818b`; unfixed.
  - `xsa-history.tsv`: not fixed by XSA-146/152/163/269.
  - Tracker grep: no existing entry.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu.c:174-321`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_do_interrupt` and `xenidx.py query --tree r44 "interrupt handler accessing another vcpu context or shared page without locking"`: checked `core2_vpmu_do_interrupt` (`vpmu_intel.c:774-800`, dereferences `vpmu->context` without NULL check), `amd_vpmu_do_interrupt` (`vpmu_amd.c:181-184`, does not dereference `context`), `pi_wakeup_interrupt` (`vmx.c:2922-2951`, uses per-CPU `pi_blocked_vcpu_lock`).

- **Optional features / Qubes defaults:**
  - `vpmu=`: default off in Xen and Qubes (`vpmu.c:35-36`, `qubes-vmm-xen/xen.spec.in`); guest cannot change it.
  - `XENPMU_MODE_ALL`: opt-in via dom0 `XENPMU_mode_set`; guest cannot change it.

- **Ratings:**
  - `defect: high` — Hard-IRQ NULL dereference (Path A) and cross-CPU use-after-free / unmapped pointer dereference during `XENPMU_MODE_ALL` teardown (Path B).
  - `trigger under Qubes defaults: low` — Requires non-default Xen `vpmu=1` (and `XENPMU_MODE_ALL` for Path B).

---

## LEAD X44-0027-08 | xen/arch/x86/cpu/vpmu_amd.c:392 | amd_vpmu_do_wrmsr and amd_vpmu_do_rdmsr execute raw wrmsrl/rdmsrl on non-existent Fam15h MSRs on AMD Fam10h/12h/14h/16h

- **Path from attacker:**
  1. HVM or PVH guest executes `RDMSR` or `WRMSR` with `ECX` in `0xc0010200..0xc001020b` (`MSR_AMD_FAM15H_EVNTSEL0..MSR_AMD_FAM15H_PERFCTR5`) -> `svm_msr_read_intercept` (`xen/arch/x86/hvm/svm/svm.c:1799-1812`) or `svm_msr_write_intercept` (`svm.c:1969-1982`) -> `vpmu_do_rdmsr`/`vpmu_do_wrmsr` -> `vpmu_do_msr` (`vpmu.c:105,125,127`) -> `amd_vpmu_do_rdmsr` (`vpmu_amd.c:396,409`) or `amd_vpmu_do_wrmsr` (`vpmu_amd.c:343,392`).
  2. PV64 guest (after `XENPMU_init`) executes the same `RDMSR`/`WRMSR` -> `read_msr` (`xen/arch/x86/pv/emul-priv-op.c:1020-1027`) or `write_msr` (`emul-priv-op.c:1202-1213`) -> `vpmu_do_msr` -> `amd_vpmu_do_rdmsr`/`amd_vpmu_do_wrmsr`.

- **What the attacker controls and what goes wrong:**
  The guest controls `msr` (`0xc0010200..0xc001020b`) and `msr_content`. On AMD families `0x10`, `0x12`, `0x14`, and `0x16`, `amd_vpmu_init` (`vpmu_amd.c:572-580`) sets `num_counters = F10H_NUM_COUNTERS` (`4`), `counters = AMD_F10H_COUNTERS`, `ctrls = AMD_F10H_CTRLS`, and `k7_counters_mirrored = 0` because those CPUs lack Fam15h core performance counter MSRs (`0xc0010200..0xc001020b`).
  ```c
  /* xen/arch/x86/cpu/vpmu_amd.c:348-352,391-393 */
  int type = get_pmu_reg_type(msr, &idx);

  if ( (type == MSR_TYPE_CTRL ) &&
       ((msr_content & CTRL_RSVD_MASK) != ctrl_rsvd[idx]) )
      return -EINVAL;
  ...
  /* Write to hw counters */
  wrmsrl(msr, msr_content);
  return 0;

  /* xen/arch/x86/cpu/vpmu_amd.c:409-411 */
  rdmsrl(msr, *msr_content);
  return 0;
  ```
  Neither `amd_vpmu_do_wrmsr` nor `amd_vpmu_do_rdmsr` verifies that `msr` is supported on the host CPU (`k7_counters_mirrored` / `idx < num_counters`, or `type >= 0`), and both execute raw `wrmsrl`/`rdmsrl` (`xen/arch/x86/include/asm/msr.h:43-56`, no exception-table fixup) instead of rejecting unsupported MSRs or using `wrmsr_safe`/`rdmsr_safe`.
  Consequences:
  - `shown`: Any unprivileged HVM, PVH, or PV guest on AMD Family `0x10`, `0x12`, `0x14`, or `0x16` executing `RDMSR` or `WRMSR` on `0xc0010200..0xc001020b` causes an unhandled `#GP` fault inside Xen ring 0 -> immediate host panic (DoS). (Also reads uninitialized `ctrl_rsvd[4..5]` = `0` when `idx` is 4 or 5.)

- **Preconditions under Qubes defaults:**
  Requires AMD Family `0x10`, `0x12`, `0x14`, or `0x16` hardware AND Xen booted with `vpmu=1` (off by default in Qubes). Any unprivileged HVM, PVH, or PV guest can trigger it with one instruction (`rdmsr` or `wrmsr`).

- **Decisive observation for a lab test:**
  On an AMD Family `0x10`/`0x12`/`0x14`/`0x16` CPU (or QEMU/KVM nested CPU emulated as Family `0x10`/`0x16` without `PerfCtrExtCore`) booted with `vpmu=1`, execute `RDMSR 0xc0010200` or `WRMSR 0xc0010200, 0` inside an unprivileged HVM/PVH guest. Observe an unhandled `#GP` fatal trap in Xen at `amd_vpmu_do_rdmsr` / `amd_vpmu_do_wrmsr`.

- **Duplicate search:**
  - `git log -L 388,412:xen/arch/x86/cpu/vpmu_amd.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): last touched by `8ec706d902`, `23b477dfa6`, `1df002bb2f`; still unfixed.
  - `xsa-history.tsv`: `XSA-269` (`ea0c08bc77fe`) was the same class of guest-triggerable raw MSR `#GP` panic on `MSR_DEBUGCTL`, but did not audit `vpmu_amd.c`'s raw `rdmsrl`/`wrmsrl`.
  - Tracker grep: no existing entry.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu_amd.c:340-412`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu_amd.c:amd_vpmu_do_rdmsr` / `amd_vpmu_do_wrmsr` and `xenidx.py query --tree r44 "execute raw rdmsrl or wrmsrl on guest-selected MSR without checking CPU feature or safe helper"`: checked `core2_vpmu_do_rdmsr` (`vpmu_intel.c:695`, guards with `core2_vpmu_msr_common_check` -> `is_core2_vpmu_msr` checking `arch_pmc_cnt`/`fixed_pmc_cnt`), `vmce_amd_rdmsr`/`vmce_amd_wrmsr` (`mce_amd.c:261-273`, return `0` without accessing hardware MSRs), and `guest_wrmsr` (`msr.c`, checks CPU policy). Only `vpmu_amd.c` passes unvalidated Fam15h MSRs to raw `rdmsrl`/`wrmsrl`.

- **Optional features / Qubes defaults:**
  - `vpmu=`: default off in Xen and Qubes (`vpmu.c:35-36`, `qubes-vmm-xen/xen.spec.in`); guest cannot change it.
  - Host CPU family: requires AMD Family `0x10`/`0x12`/`0x14`/`0x16` (modern Ryzen/EPYC Zen 1-5 are families `0x17`/`0x19`/`0x1a` with 6 Fam15h counters).

- **Ratings:**
  - `defect: high` — Unconditional single-instruction guest-to-host `#GP` panic on four supported AMD CPU families (`amd_vpmu_init` explicitly enables them).
  - `trigger under Qubes defaults: low` — Requires both non-default Xen `vpmu=1` and older AMD Family `0x10`/`0x12`/`0x14`/`0x16` hardware.

---

## LEAD X44-0027-09 | xen/arch/x86/cpu/vpmu_amd.c:355 | amd_vpmu_do_wrmsr fails to clear EVNTSEL HostOnly (bit 41) for SVM guests, letting AMD guests count Xen hypervisor events

- **Path from attacker:**
  1. AMD HVM or PVH guest executes `WRMSR` to any `EVNTSEL` MSR (`MSR_K7_EVNTSEL0..3` or `MSR_AMD_FAM15H_EVNTSEL0..5`) with bit 41 (`HostOnly`) set -> `svm_msr_write_intercept` (`svm.c:1965-1982`) -> `vpmu_do_wrmsr` -> `vpmu_do_msr` (`vpmu.c:125`) -> `amd_vpmu_do_wrmsr` (`vpmu_amd.c:343-394`).
  2. AMD PV64 guest executes `WRMSR` (same path via `pv/emul-priv-op.c:1211`) or `HYPERVISOR_xenpmu_op(XENPMU_flush)` -> `vpmu_load(curr, 1)` -> `amd_vpmu_load` (`vpmu_amd.c:221-258`) with bit 41 (`HostOnly`) or bit 17 (`OS`, CPL0) set.

- **What the attacker controls and what goes wrong:**
  `CTRL_RSVD_MASK` (`vpmu_amd.c:78-79`) masks bits `[63:42]`, `[39:36]`, `21`, and `19`, leaving bit 41 (`HostOnly`) and bit 17 (`OS`) unmasked.
  ```c
  /* xen/arch/x86/cpu/vpmu_amd.c:77-79 */
  /* Bits [63:42], [39:36], 21 and 19 are reserved */
  #define CTRL_RSVD_MASK ((-1ULL & (~((1ULL << 42) - 1))) | \
                          (0xfULL << 36) | (1ULL << 21) | (1ULL << 19))

  /* xen/arch/x86/cpu/vpmu_amd.c:350-359 */
  if ( (type == MSR_TYPE_CTRL ) &&
       ((msr_content & CTRL_RSVD_MASK) != ctrl_rsvd[idx]) )
      return -EINVAL;

  /* For all counters, enable guest only mode for HVM guest */
  if ( is_svm_vcpu(v) && (type == MSR_TYPE_CTRL) &&
       !is_guest_mode(msr_content) )
  {
      set_guest_mode(msr_content);
  }
  ```
  In AMD64 APM Vol. 2 (`PERF_CTL` bits `[41:40]`, `HostGuestOnly`; cf. Linux KVM `arch/x86/kvm/svm/pmu.c:169`: `(data & ~AMD64_EVENTSEL_HOSTONLY) | AMD64_EVENTSEL_GUESTONLY`), `01b` (`GO=1, HO=0`) counts GuestOnly, whereas `11b` (`GO=1, HO=1`) counts **both host and guest**. Unlike Intel VMX (which zeroes `MSR_CORE_PERF_GLOBAL_CTRL` on every VMEXIT via `vmx_add_host_load_msr` at `vpmu_intel.c:445`), AMD SVM relies solely on `EVNTSEL` GuestOnly to stop counters in host mode.
  (Secondary logic bugs in the same function: line 367 tests `is_msr_bitmap_on(vpmu)` instead of `!is_msr_bitmap_on(vpmu)`, making `amd_vpmu_set_msr_bitmap` dead code, and lines 372-375 clear `VPMU_RUNNING` whenever any single `EVNTSEL` MSR is written with `EN=0` even if other counters remain enabled.)
  Consequences:
  - `shown`: Any unprivileged AMD HVM or PVH guest (including modern Zen 1/2/3/4/5 families `0x17`/`0x19`/`0x1a` and Hygon `0x18`) setting bit 41 (`HostOnly`) in `EVNTSEL` causes Xen to write `[41:40] == 11b` to hardware, bypassing GuestOnly isolation and counting Xen hypervisor execution events (retired instructions, branches, cache misses) during VMEXITs and hypercalls.
  - `shown`: Unprivileged AMD PV64 guests in `XENPMU_MODE_SELF` can set `OS` (bit 17, CPL0 = Xen) and/or `HostOnly` (bit 41) via `WRMSR` or `XENPMU_flush` (`amd_vpmu_load:236`) to count Xen ring-0 events.

- **Preconditions under Qubes defaults:**
  Requires AMD (any supported family `0x10`..`0x1a`, including Zen 5) or Hygon `0x18` CPU AND Xen booted with `vpmu=1` (off by default in Qubes). Triggerable by any unprivileged HVM, PVH, or PV guest with a single `WRMSR`.

- **Decisive observation for a lab test:**
  On an AMD Zen host with `vpmu=1`, have an HVM/PVH guest write `EVNTSEL0` with `EN | OS | USR | UnhaltedCycles` and compare delta counts across a hypercall/CPUID VMEXIT with bit 41 clear (`GO=1, HO=0`, counting guest only) versus bit 41 set (`GO=1, HO=1`, `[41:40] == 11b`). Observe that bit 41 is accepted without `#GP`, retained on `RDMSR`, and causes `PERFCTR0` to increment by Xen's VMEXIT handler execution count.

- **Duplicate search:**
  - `git log -L 343,365:xen/arch/x86/cpu/vpmu_amd.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): last touched by `69e8aaf9cc`, `cddbee85d0`, `8ec706d902`; bit 41 has never been cleared.
  - `xsa-history.tsv`: not addressed by XSA-269.
  - Tracker grep: no existing entry.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu_amd.c:76-78,340-360`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu_amd.c:amd_vpmu_do_wrmsr` and `xenidx.py query --tree r44 "AMD SVM event select MSR guest only bit without clearing host only bit"`: checked `core2_vpmu_do_wrmsr` (`vpmu_intel.c:519-686`, VMX isolates host mode via `vmx_add_host_load_msr(..., MSR_CORE_PERF_GLOBAL_CTRL, 0)` at `vpmu_intel.c:445`, though Intel PV `ARCH_CTRL_MASK` at `vpmu_intel.c:73` also does not mask bit 17 `OS`).

- **Optional features / Qubes defaults:**
  - `vpmu=`: default off in Xen and Qubes (`vpmu.c:35-36`, `qubes-vmm-xen/xen.spec.in`); guest cannot change it.

- **Ratings:**
  - `defect: medium` — Clean hypervisor/guest PMU isolation bypass on all supported AMD/Hygon CPUs (including Zen 5), violating the explicit GuestOnly enforcement intent.
  - `trigger under Qubes defaults: low` — Requires non-default Xen `vpmu=1` on an AMD/Hygon host.

---

## LEAD X44-0027-10 | xen/arch/x86/cpu/vpmu.c:624 | pvpmu_finish calls vcpu_pause(v) without hypercall_deadlock_mutex, enabling permanent A-B/B-A pCPU deadlock

- **Path from attacker:**
  1. Two vCPUs (`vCPU 0` and `vCPU 1`) of a PV64 domain concurrently invoke `HYPERVISOR_xenpmu_op(XENPMU_finish)` targeting each other (`vCPU 0` passes `params.vcpu = 1`; `vCPU 1` passes `params.vcpu = 0`).
  2. `do_xenpmu_op` (`vpmu.c:640,649,652,663,753`) -> `pvpmu_finish` (`vpmu.c:616,624-625`) -> `vcpu_pause(v)` (`xen/common/domain.c:1564-1568`) -> `vcpu_sleep_sync(v)` (`xen/common/sched/core.c:964-969`).

- **What the attacker controls and what goes wrong:**
  `params->vcpu` is guest-controlled. Notice `do_xenpmu_op` checks only `!opt_vpmu_enabled` (not `vpmu_mode == XENPMU_MODE_OFF`), and `pvpmu_finish` does not check `vpmu_available(v)` or `xenpmu_data != NULL`, and does not acquire `d->hypercall_deadlock_mutex` (contrast `map_guest_area` at `xen/common/domain.c:1896-1904` and `domain_pause_except_self` at `xen/common/domain.c:1748-1753`).
  ```c
  /* xen/arch/x86/cpu/vpmu.c:623-630 */
  v = d->vcpu[params->vcpu];
  if ( v != current )
      vcpu_pause(v);

  vpmu_cleanup(v);

  if ( v != current )
      vcpu_unpause(v);

  /* xen/common/sched/core.c:968-969 (called from vcpu_pause) */
  while ( !vcpu_runnable(v) && v->is_running )
      cpu_relax();
  ```
  Consequences:
  - `shown`: When `vCPU 0` calls `vcpu_pause(vCPU 1)` and `vCPU 1` simultaneously calls `vcpu_pause(vCPU 0)` on two pCPUs, both increment each other's `pause_count` (making `!vcpu_runnable(v)` true) and spin forever in ring 0 waiting for each other's `v->is_running` to clear. Neither hypercall can return, permanently deadlocking both pCPUs (or all `N` pCPUs for an `N`-vCPU cycle). Because `vpmu_init` (`vpmu.c:825`) is mutually exclusive with `opt_watchdog`, the NMI watchdog cannot even break the lockup; any subsequent host-wide IPI (`on_each_cpu` / `stop_machine`) or `domain_pause` hangs the entire host.
  - `shown`: Because `do_xenpmu_op` checks `opt_vpmu_enabled` rather than `vpmu_mode`, this triggers even after dom0 switches `vpmu_mode` to `XENPMU_MODE_OFF` or `XENPMU_MODE_ALL` on a host booted with `vpmu=1`, and requires no prior `XENPMU_init`.

- **Preconditions under Qubes defaults:**
  Requires Xen booted with `vpmu=1` (off by default in Qubes) and an untrusted PV64 domain with at least 2 vCPUs (note: default Qubes PV64 stub domains have `max_vcpus = 1` per `libxl_dm.c:2085`). Works on both Intel and AMD hosts, regardless of `vpmu_mode`.

- **Decisive observation for a lab test:**
  On any x86 host booted with `vpmu=1`, run a 2-vCPU PV64 guest where vCPU 0 and vCPU 1 synchronize on a shared flag and simultaneously invoke `HYPERVISOR_xenpmu_op(XENPMU_finish)` with `params.vcpu = 1` and `params.vcpu = 0` respectively. Observe both pCPUs spin permanently inside `vcpu_sleep_sync` (`pvpmu_finish` -> `vcpu_pause`) and `xl destroy` / dom0 management operations hang when trying to pause the domain.

- **Duplicate search:**
  - `git log -L 616,631:xen/arch/x86/cpu/vpmu.c` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): last touched by `be18e39d2f`, `f46b619734`, `4a970125d1`; `hypercall_deadlock_mutex` was never added.
  - `xsa-history.tsv`: not addressed by XSA-146/152/163/269.
  - Tracker grep: no existing entry.

- **Other tree (`r43`):**
  Same code in `r43` (`xen/arch/x86/cpu/vpmu.c:614-629`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:pvpmu_finish` and `xenidx.py query --tree r44 "hypercall calls vcpu_pause on another vcpu without hypercall_deadlock_mutex"`: checked `map_guest_area` (`domain.c:1896`, uses `hypercall_deadlock_mutex`), `domain_pause_except_self` (`domain.c:1748`, uses `hypercall_deadlock_mutex`), `domctl_lock_acquire` (`domctl.c:122`, uses `hypercall_deadlock_mutex`), and `altp2m_vcpu_destroy` (`altp2m.c:43`, called during teardown/domctl, outside this chunk). `pvpmu_finish` is the lone guest-callable `vcpu_pause` in this chunk without `hypercall_deadlock_mutex`.

- **Optional features / Qubes defaults:**
  - `vpmu=`: default off in Xen and Qubes (`vpmu.c:35-36`, `qubes-vmm-xen/xen.spec.in`); guest cannot change it.
  - Multi-vCPU PV64 domain: Qubes PV64 stub domains default to `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`); guest cannot change it.

- **Ratings:**
  - `defect: high` — Trivial, deterministic permanent ring-0 pCPU/host deadlock from two concurrent hypercalls, requiring no prior VPMU setup and working on both Intel and AMD.
  - `trigger under Qubes defaults: low` — Requires both non-default Xen `vpmu=1` and a PV64 domain with >= 2 vCPUs.
