# Findings: X44-0028 (`xen/arch/x86/cpu/vpmu_intel.c:1-974`)

Note on reachability under Qubes OS defaults: `xen/arch/x86/cpu/vpmu_intel.c` is only initialized when Xen is booted with `vpmu=1` (or `vpmu=ipc`, `vpmu=arch`, `vpmu=bts`) on an Intel Family 6 CPU (`xen/arch/x86/cpu/vpmu.c:35-36, 821, 847`). Under Qubes OS defaults, `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:778-783`) does not enable `vpmu`, so `opt_vpmu_enabled == 0` and `vpmu_mode == XENPMU_MODE_OFF`, and Xen's `SUPPORT.md:869-881` marks x86 vPMU as "Supported, Not security supported" (XSA-163). No unprivileged domain can enable `vpmu` at runtime. Accordingly, every lead below has `trigger under Qubes defaults: low` (requires non-default Xen boot parameter `vpmu=1` or equivalent). All seven leads are real defects in `vpmu_intel.c` when `vpmu` is enabled.

## LEAD X44-0028-01 | xen/arch/x86/cpu/vpmu_intel.c:695 | core2_vpmu_do_rdmsr returns 0 without initializing *msr_content when common check fails, leaking 8 bytes of Xen stack

- **Path from attacker to line**:
  - PV64 guest (e.g., PV64 Linux stub domain under Qubes) executes `RDMSR` with `ECX` set to an Intel PMU MSR index outside the host's hardware counter count (e.g., `MSR_P6_PERFCTR(4..7)` or `MSR_P6_EVNTSEL(4..7)` on an Intel CPU with `arch_pmc_cnt < 8`, or `MSR_CORE_PERF_FIXED_CTR0 + i` with `i >= fixed_pmc_cnt`):
    1. Guest `#GP` -> `do_general_protection()` (`xen/arch/x86/traps.c:1461`)
    2. `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1360, 1393`)
    3. `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1532` declares uninitialized `uint64_t msr_val;`, line `3869` calls `ops->read_msr(_regs.ecx, &msr_val, ctxt)`, lines `3871-3872` return `msr_val` in guest `RDX:RAX`)
    4. `read_msr()` (`xen/arch/x86/pv/emul-priv-op.c:1012-1027`) dispatches `MSR_P6_PERFCTR(0)...MSR_P6_PERFCTR(7)`, `MSR_P6_EVNTSEL(0)...MSR_P6_EVNTSEL(7)`, `MSR_CORE_PERF_FIXED_CTR0...2`, and `MSR_CORE_PERF_FIXED_CTR_CTRL...MSR_CORE_PERF_GLOBAL_OVF_CTRL` to `vpmu_do_rdmsr(reg, val)`
    5. `vpmu_do_msr()` (`xen/arch/x86/cpu/vpmu.c:127`) -> `core2_vpmu_do_rdmsr()` (`xen/arch/x86/cpu/vpmu_intel.c:688-726`)
  - HVM/PVH guest path via emulated `RDMSR` (e.g., real-mode emulation `vmx/realmode.c:105` -> `hvm_emulate_one()` -> `x86_emulate.c:3869` -> `hvmemul_read_msr()` `hvm/emulate.c:2419` -> `hvm_msr_read_intercept()` -> `vmx_msr_read_intercept()` `vmx.c:3508-3514` -> `vpmu_do_rdmsr()`, where `msr_val` at `x86_emulate.c:1532` is likewise uninitialized; note direct VMX `EXIT_REASON_MSR_READ` at `vmx.c:4630` initializes `msr_content = 0`).

- **What the attacker controls and what goes wrong**:
  The guest controls `msr` (`regs->ecx`). When `core2_vpmu_msr_common_check(msr, &type, &index)` returns `0` — either because `is_core2_vpmu_msr()` returns `0` (for example `MSR_P6_PERFCTR(4..7)` or `MSR_P6_EVNTSEL(4..7)` when `arch_pmc_cnt == 4`, which is standard on Intel CPUs with 4 programmable counters per logical processor or older Core CPUs) or because `core2_vpmu_alloc_resource()` fails — and `msr != MSR_IA32_MISC_ENABLE`, `core2_vpmu_do_rdmsr()` skips both branches and returns `0` without writing `*msr_content`:
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:695-726 */
  if ( core2_vpmu_msr_common_check(msr, &type, &index) )
  {
      ...
  }
  else if ( msr == MSR_IA32_MISC_ENABLE )
  {
      ...
  }

  return 0;
  ```
  Consequences:
  - `shown`: `vpmu_do_rdmsr()` returns `0`, `read_msr()` (`pv/emul-priv-op.c:1025-1027`) returns `X86EMUL_OKAY` without touching `*val`, and `x86_emulate()` (`x86_emulate.c:3869-3872`) copies the uninitialized 8-byte stack local `uint64_t msr_val;` (`x86_emulate.c:1532`) into guest `EDX:EAX`, leaking 8 bytes of hypervisor stack memory to the guest. (Contrast with `core2_vpmu_do_wrmsr()` at line 528-529, which returns `-EINVAL`, and `vpmu_do_msr()`'s `nop:` label at `vpmu.c:145-146`, which zeroes `*msr_content = 0`.)
  - `shown`: Instead of injecting `#GP` for a non-existent PMC MSR, Xen silently succeeds with uninitialized stack contents (or `0` on direct VMX exit).

- **Preconditions under Qubes defaults**:
  - Requires non-default Xen boot parameter `vpmu=1` (or `vpmu=ipc` / `vpmu=arch` / `vpmu=bts`) on an Intel Family 6 host with `arch_pmc_cnt < 8` (e.g., 4 programmable counters; note with Qubes' `smt=off`, Skylake/IceLake+ CPUs may expose 8 programmable counters, whereas Broadwell/Haswell/older Core CPUs expose 4 even without HT, or any CPU with `fixed_pmc_cnt < 3`, or OOM in `core2_vpmu_alloc_resource()`).
  - For PV64 (stub domain): must first call `HYPERVISOR_xenpmu_op(XENPMU_init, ...)` (permitted by `xsm_pmu_op` `XSM_HOOK` in `xen/include/xsm/dummy.h:700-704`) so `VPMU_INITIALIZED` is set.
  - Not established: exact stack slot contents left in `x86_emulate()`'s `msr_val` on GCC 14.3.1 Fedora 41 release builds without compiling/inspecting `x86_emulate.o`.

- **Decisive observation for a lab test**:
  On an Intel host booted with `vpmu=1` where `arch_pmc_cnt < 8` (e.g., 4), a PV64 guest after `XENPMU_init` (or an HVM guest executing emulated `RDMSR` in real mode) executes `RDMSR` with `ECX = 0xc5` (`MSR_P6_PERFCTR(4)`) or `0x18a` (`MSR_P6_EVNTSEL(4)`); observe that `RDMSR` does not `#GP` and returns non-zero stale hypervisor stack bytes in `EDX:EAX` (varying with prior hypercall/trap stack activity) rather than faulting or returning `0`.

- **Duplicate search**:
  - `git log -L 688,726:xen/arch/x86/cpu/vpmu_intel.c` in newest upstream `/srv/qubes-lab/repos/xen` (4.23-unstable): last touched by `cddbee85d0` (`is_hvm_vcpu` -> `is_vmx_vcpu`); bug is still present and unfixed upstream.
  - `xsa-history.tsv`: only `XSA-269` (`MSR_IA32_DEBUGCTLMSR`), unrelated.
  - Tracker `/srv/qubes-lab/tracker`: no hits for `core2_vpmu_do_rdmsr`.

- **Other tree (`r43`)**:
  Same defect is present verbatim in `r43` (`xen/arch/x86/cpu/vpmu_intel.c:690-727`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu_intel.c:core2_vpmu_do_rdmsr`:
    - `amd_vpmu_do_rdmsr()` (`vpmu_amd.c:396-412`): always runs `rdmsrl(msr, *msr_content)` (no early-exit skip path, though has its own caller-whitelist trust assumption).
    - `vpmu_do_msr()` (`vpmu.c:105-149`): explicitly sets `*msr_content = 0` on the `nop:` path (line 146).
    - `core2_vpmu_do_wrmsr()` (`vpmu_intel.c:528-529`): returns `-EINVAL` when `core2_vpmu_msr_common_check()` returns `0` (does not suffer this bug).
  - `xenidx.py query --tree r44 "MSR read handler returns success without setting output value"`:
    - Checked `read_msr()` (`pv/emul-priv-op.c:893-1060`), `vmx_msr_read_intercept()` (`vmx.c:3445-3544`), `hvm_msr_read_intercept()` (`hvm.c:3529-3640`), `hvmemul_read_msr()` (`hvm/emulate.c:2414-2425`): all other branches either assign `*val`/`*msr_content` or return an exception/unhandleable status.

- **Optional features / Qubes defaults**:
  - `vpmu` Xen command-line option (`xen/arch/x86/cpu/vpmu.c:35, 85`): Qubes default is **off** (`qubes-anaconda/qubesos.conf:56` sets `GRUB_CMDLINE_XEN_DEFAULT="console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"` with no `vpmu=`). Guest cannot change it (`do_xenpmu_op` rejects all ops when `!opt_vpmu_enabled`, and `XENPMU_mode_set` requires `XSM_PRIV`).
  - `smt=off` in Qubes default Xen cmdline (`qubes-vmm-xen/xen.spec.in:779`): on Intel CPUs where `smt=off` exposes 8 programmable counters instead of 4, `MSR_P6_PERFCTR(4..7)` become valid hardware counters; CPUs with only 4 programmable counters (Haswell/Broadwell/etc.) or `fixed_pmc_cnt < 3` still hit `is_core2_vpmu_msr() == 0`.

- **Ratings**:
  - `defect: high` — Clear uninitialized stack information leak (8 bytes of hypervisor stack returned to guest on valid RDMSR path) directly proven from source (`x86_emulate.c:1532, 3869-3872` + `vpmu_intel.c:695-725`).
  - `trigger under Qubes defaults: low` — Completely unreachable under Qubes OS defaults because `vpmu` is disabled on the Xen command line and not security supported.

---

## LEAD X44-0028-02 | xen/arch/x86/cpu/vpmu_intel.c:229 | Unconditional MSR_IA32_DS_AREA / MSR_IA32_PEBS_ENABLE read access without VPMU_CPU_HAS_DS or host support

- **Path from attacker to line**:
  - Path A (trapped RDMSR): HVM/PVH guest executes `RDMSR` on `MSR_IA32_DS_AREA` (`0x600`) or `MSR_IA32_PEBS_ENABLE` (`0x3f1`) -> `EXIT_REASON_MSR_READ` -> `hvm_msr_read_intercept()` -> `vmx_msr_read_intercept()` (`xen/arch/x86/hvm/vmx/vmx.c:3512-3514`) -> `vpmu_do_rdmsr()` (`vpmu.c:127`) -> `core2_vpmu_do_rdmsr()` (`vpmu_intel.c:695, 713`) -> `core2_vpmu_msr_common_check()` (`vpmu_intel.c:500-515`) -> `is_core2_vpmu_msr()` (`vpmu_intel.c:167-170`) returns `1` -> `rdmsrl(msr, *msr_content)` at line `713`.
  - Path B (VMX MSR bitmap passthrough): Any HVM/PVH PMU MSR read or write triggers `core2_vpmu_msr_common_check()` (`vpmu_intel.c:508-515`) -> `core2_vpmu_set_msr_bitmap()` (`vpmu_intel.c:229`) -> `vmx_clear_msr_intercept(v, MSR_IA32_DS_AREA, VMX_MSR_R)`. Subsequent guest `RDMSR(0x600)` executes directly on hardware without VM-exit.

- **What the attacker controls and what goes wrong**:
  `is_core2_vpmu_msr()` unconditionally classifies `MSR_IA32_DS_AREA` and `MSR_IA32_PEBS_ENABLE` as valid vPMU MSRs regardless of `vpmu_features` or `VPMU_CPU_HAS_DS`:
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:166-170 */
  case MSR_CORE_PERF_FIXED_CTR_CTRL:
  case MSR_IA32_DS_AREA:
  case MSR_IA32_PEBS_ENABLE:
      *type = MSR_TYPE_CTRL;
      return 1;
  ```
  `core2_vpmu_set_msr_bitmap()` unconditionally clears the VMX read intercept for `MSR_IA32_DS_AREA`:
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:228-229 */
  vmx_clear_msr_intercept(v, MSR_CORE_PERF_FIXED_CTR_CTRL, VMX_MSR_R);
  vmx_clear_msr_intercept(v, MSR_IA32_DS_AREA, VMX_MSR_R);
  ```
  And `core2_vpmu_do_rdmsr()` executes an unchecked `rdmsrl(msr, *msr_content)` in its `default:` case (line 713), while `__core2_vpmu_load()` only writes `MSR_IA32_DS_AREA` when `VPMU_CPU_HAS_DS` is set (lines 327-328).
  Consequences:
  - `shown`: When `vpmu=1` (or `vpmu=ipc` / `vpmu=arch`) is active WITHOUT `bts`, `VPMU_CPU_HAS_DS` is never set (`core2_vpmu_initialise()` lines 828-829 jump to `func_out`), so `__core2_vpmu_load()` never context-switches `MSR_IA32_DS_AREA`. An HVM/PVH guest reading `MSR_IA32_DS_AREA` (both via line 713 on first access and directly on hardware after line 229) reads the raw physical CPU `MSR_IA32_DS_AREA` register (potential host/cross-domain virtual address leak if anything on the host ever populated `IA32_DS_AREA`).
  - `shown`: On any Intel CPU (or nested/virtualized Intel CPU) where `X86_FEATURE_DS` is absent or `MSR_IA32_DS_AREA` / `MSR_IA32_PEBS_ENABLE` is unimplemented (note PEBS is unconditionally reported unavailable in `MSR_IA32_MISC_ENABLE` at `vmx.c:3505` and `vpmu_intel.c:722`), the unchecked `rdmsrl(msr, *msr_content)` at line 713 raises a host `#GP` and panics Xen (unlike `core2_vpmu_do_wrmsr()`, which checks `XENPMU_FEATURE_INTEL_BTS` and `VPMU_CPU_HAS_DS` at lines 558-560 and rejects `MSR_IA32_PEBS_ENABLE` under `IPC_ONLY|ARCH_ONLY` at lines 550-552).

- **Preconditions under Qubes defaults**:
  - Requires non-default Xen boot parameter `vpmu=1` (or `vpmu=ipc` / `vpmu=arch`) on an Intel host and an HVM or PVH guest.
  - Host `#GP` consequence additionally requires a host CPU without `MSR_IA32_PEBS_ENABLE` or `MSR_IA32_DS_AREA` implemented (e.g., certain Atom/virtualized/PEBS-disabled Intel parts; most desktop/server Intel Core CPUs implement both MSRs even when PEBS/BTS is unused).

- **Decisive observation for a lab test**:
  Under `vpmu=1` (without `bts`), verify that (a) an HVM/PVH guest reading `MSR_IA32_DS_AREA` (`0x600`) or `MSR_IA32_PEBS_ENABLE` (`0x3f1`) succeeds instead of receiving `#GP`, returning the physical CPU's raw `IA32_DS_AREA` value even though `VPMU_CPU_HAS_DS` is clear and `MSR_IA32_DS_AREA` is never saved/restored across vCPU context switches; and (b) on a CPU where `0x3f1` or `0x600` `#GP`s on RDMSR, the read panics Xen at `core2_vpmu_do_rdmsr+...`.

- **Duplicate search**:
  - `git log -L 208,230` and `688,726` in newest upstream `/srv/qubes-lab/repos/xen`: unchanged since `8294252657` / `cddbee85d0`; unfixed.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior entry for `MSR_IA32_DS_AREA` / `MSR_IA32_PEBS_ENABLE` read handling.

- **Other tree (`r43`)**:
  Same code in `r43` (`xen/arch/x86/cpu/vpmu_intel.c:228-229, 713`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu_intel.c:core2_vpmu_set_msr_bitmap` & query `"clear VMX MSR bitmap intercept without checking feature flag"`: checked `amd_vpmu_set_msr_bitmap()` (`vpmu_amd.c:153-165`), which only clears intercepts for hardware `counters[]` and `ctrls[]` (no DS/PEBS equivalent on AMD).

- **Optional features / Qubes defaults**:
  - `vpmu` Xen boot parameter: Qubes default is **off** (`qubes-anaconda/qubesos.conf:56`); guest cannot enable it.

- **Ratings**:
  - `defect: medium` — Clear asymmetry between write and read validation (unchecked `rdmsrl` and unconditional VMX bitmap passthrough of `MSR_IA32_DS_AREA` when `VPMU_CPU_HAS_DS` is unset), though real-world host `#GP` depends on a CPU lacking the MSR and DS leak requires another entity setting host `IA32_DS_AREA`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`vpmu` off).

---

## LEAD X44-0028-03 | xen/arch/x86/cpu/vpmu_intel.c:322 | Missing arch counter bitwidth validation in core2_vpmu_verify causes host #GP panic on full_width_write CPUs

- **Path from attacker to line**:
  - PV64 guest (e.g., PV64 Linux stub domain under Qubes) on an Intel CPU with `MSR_IA32_PERF_CAPABILITIES.FW_WRITE` (bit 13) set (`full_width_write == true`, present on Haswell and all newer Intel CPUs):
    1. Guest calls `HYPERVISOR_xenpmu_op(XENPMU_init, &params)` -> `do_xenpmu_op()` (`vpmu.c:736`) -> `pvpmu_init()` (`vpmu.c:565-610`) -> maps guest `xenpmu_data` page and sets `VPMU_INITIALIZED` + allocates `vpmu->context`.
    2. Guest sets `xenpmu_data->pmu.c.intel.regs[fixed_pmc_cnt + 0]` (i.e. `arch_counters[0].counter`) to a value with bits set above the CPU's architectural counter bitwidth (e.g., `0xffffffffffffffffULL`, since Intel arch PMCs are typically 48 bits wide, so bits `63:48` are reserved).
    3. Guest triggers `VPMU_RUNNING` (e.g., sets `global_ctrl = 1` and `arch_counters[0].control = ARCH_CNTR_ENABLED` in `xenpmu_data` or via WRMSR) and ensures `VPMU_CONTEXT_LOADED` is clear (either after a PMU interrupt sets `VPMU_CACHED` and clears `VPMU_CONTEXT_LOADED` at `vpmu.c:206`, or right after `XENPMU_init` before any WRMSR/RDMSR, or after a context switch).
    4. Guest invokes `HYPERVISOR_xenpmu_op(XENPMU_flush, NULL)` -> `do_xenpmu_op()` (`vpmu.c:752-766`) -> `vpmu_load(curr, 1)` (`vpmu.c:375-396`) -> `core2_vpmu_load(curr, 1)` (`vpmu_intel.c:401-435`) -> `memcpy` from `xenpmu_data` (`414-416`) -> `core2_vpmu_verify(curr)` (`418`) -> returns `0` -> `__core2_vpmu_load(curr)` (`432`) -> `wrmsrl(MSR_IA32_A_PERFCTR0 + i, xen_pmu_cntr_pair[i].counter)` (`316-322`).

- **What the attacker controls and what goes wrong**:
  The PV guest directly controls `xen_pmu_cntr_pair[i].counter` via the shared `xenpmu_data` page. In `core2_vpmu_verify()`, fixed counters are checked against `fixed_counters_mask` (lines 367-368), and architectural control registers are checked against `ARCH_CTRL_MASK` (lines 378-379), but `xen_pmu_cntr_pair[i].counter` is **never checked at all**:
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:365-382 */
  for ( i = 0; i < fixed_pmc_cnt; i++ )
  {
      if ( fixed_counters[i] & fixed_counters_mask )
          return -EINVAL;
      ...
  }
  ...
  for ( i = 0; i < arch_pmc_cnt; i++ )
  {
      uint64_t control = xen_pmu_cntr_pair[i].control;

      if ( control & ARCH_CTRL_MASK )
          return -EINVAL;
      if ( control & ARCH_CNTR_ENABLED )
          enabled_cntrs |= (1ULL << i);
  }
  ```
  Then `__core2_vpmu_load()` writes `xen_pmu_cntr_pair[i].counter` to the full-width alias MSR `MSR_IA32_A_PERFCTR0 + i` (`0x4c1 + i`) using unchecked `wrmsrl()`:
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:316-324 */
  if ( full_width_write )
      pmc_start = MSR_IA32_A_PERFCTR0;
  else
      pmc_start = MSR_IA32_PERFCTR0;
  for ( i = 0; i < arch_pmc_cnt; i++ )
  {
      wrmsrl(pmc_start + i, xen_pmu_cntr_pair[i].counter);
      wrmsrl(MSR_P6_EVNTSEL(i), xen_pmu_cntr_pair[i].control);
  }
  ```
  Per Intel SDM Vol. 3B (Section "Full-Width Writes to Performance Counter Registers"), writing to `IA32_A_PMCx` (`0x4c1 + i`) requires bits `63:W` (where `W = CPUID.0AH:EAX[23:16]`, typically 48) to be `0`; setting any bit `>= W` causes `#GP(0)` (unlike legacy `IA32_PMCx` `0xc1 + i`, which sign-extends bit 31 and ignores bits `63:32`).
  Consequences:
  - `shown`: Because `core2_vpmu_init()` never computes an `arch_counters_mask` from `PMU_GENERAL_WIDTH_MASK` (which is even defined at line 42 as `PMU_GENERAL_WIDTH_MASK` and never used!) and `core2_vpmu_verify()` does not check `xen_pmu_cntr_pair[i].counter`, `__core2_vpmu_load()` executes an unchecked `wrmsrl(0x4c1, guest_val)` with bits `63:48` set, triggering an unhandled `#GP` in Xen ring 0 and immediately panicking the host.
  - Note on `vpmu_load()` precondition: `vpmu_load()` (`vpmu.c:384`) checks `if ( !vpmu_is_set(vpmu, VPMU_RUNNING) ... ) return 0;`, so the PV guest must first have `VPMU_RUNNING` set once (easily achieved via a valid WRMSR to `MSR_P6_EVNTSEL(0)` and `MSR_CORE_PERF_GLOBAL_CTRL` to start a counter, followed by a context switch or PMU interrupt to clear `VPMU_CONTEXT_LOADED`, and then `XENPMU_flush` with the poisoned `xenpmu_data` counter).

- **Preconditions under Qubes defaults**:
  - Requires non-default Xen boot parameter `vpmu=1` (or `vpmu=ipc` / `vpmu=arch` / `vpmu=bts`) on an Intel Family 6 CPU with `PDCM` and `MSR_IA32_PERF_CAPABILITIES[13]` (`FW_WRITE`) == 1 (all modern Intel CPUs since Haswell, where `W == 48 < 64`).
  - Requires a PV domain (e.g., PV64 stub domain in Qubes; HVM/PVH domains cannot call `do_xenpmu_op()` because `has_vlapic(current->domain)` returns `-EOPNOTSUPP` at `vpmu.c:648`).

- **Decisive observation for a lab test**:
  On an Intel host with `FW_WRITE=1` booted with `vpmu=1`, a PV64 guest calls `XENPMU_init`, enables counter 0 via WRMSR so `VPMU_RUNNING` is set, waits for context switch (or PMU IRQ), sets `arch_counters[0].counter = 1ULL << 63` in its shared `xenpmu_data` page, and calls `HYPERVISOR_xenpmu_op(XENPMU_flush, NULL)`. Observe an immediate Xen host panic (`GENERAL PROTECTION FAULT` at `__core2_vpmu_load` / `core2_vpmu_load` `wrmsr` to `0x4c1`).

- **Duplicate search**:
  - `git log -L 342,399:xen/arch/x86/cpu/vpmu_intel.c` in newest upstream `/srv/qubes-lab/repos/xen`: `arch_counters[i].counter` has never been validated; `PMU_GENERAL_WIDTH_MASK` (line 42) is unused across the entire file.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior report.

- **Other tree (`r43`)**:
  Same defect in `r43` (`xen/arch/x86/cpu/vpmu_intel.c:315-323, 373-381`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu_intel.c:core2_vpmu_verify` & query `"verify guest shared PMU context before writing hardware MSR with wrmsrl"`:
    - Checked `amd_vpmu_load()` (`vpmu_amd.c:221-258`): AMD performance counter MSRs (`0xc0010004..7`, `0xc0010201..`) accept arbitrary 64-bit writes (upper bits 48..63 are ignored/sign-extended on AMD rather than `#GP`ing; only control MSRs have reserved bits, which `amd_vpmu_load` checks against `CTRL_RSVD_MASK`).
    - Checked `core2_vpmu_do_wrmsr()` (`vpmu_intel.c:531-677`): `vmx.c:3819` and `pv/emul-priv-op.c:1194` only dispatch `MSR_P6_PERFCTR(0..7)` (`0xc1..0xc8`), NOT `MSR_IA32_A_PERFCTR0+` (`0x4c1+`), so WRMSR traps cannot write `0x4c1+` through `core2_vpmu_do_wrmsr()`; only `__core2_vpmu_load()` writes `0x4c1+` on `full_width_write` CPUs. (For HVM/PVH guests, `core2_vpmu_set_msr_bitmap()` passes `0x4c1+` straight through to hardware so a bad guest write faults in the guest, not Xen.)

- **Optional features / Qubes defaults**:
  - `vpmu` Xen boot parameter: Qubes default is **off** (`qubes-anaconda/qubesos.conf:56`); guest cannot enable it.

- **Ratings**:
  - `defect: high` — Unambiguous missing validation before unchecked ring-0 `wrmsrl(MSR_IA32_A_PERFCTR0 + i)` on guest-supplied 64-bit value, causing deterministic host `#GP` DoS from a PV guest whenever `vpmu` is enabled on modern Intel CPUs.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`vpmu` off).

---

## LEAD X44-0028-04 | xen/arch/x86/cpu/vpmu_intel.c:374 | core2_vpmu_verify completely omits XENPMU_FEATURE_IPC_ONLY and XENPMU_FEATURE_ARCH_ONLY filters, allowing PV guests to bypass PMC restrictions

- **Path from attacker to line**:
  - PV64 guest (e.g., PV64 stub domain) when Xen is booted with `vpmu=ipc` or `vpmu=arch` (or dom0 sets `XENPMU_FEATURE_IPC_ONLY` / `XENPMU_FEATURE_ARCH_ONLY` via `XENPMU_feature_set`):
    1. Guest calls `HYPERVISOR_xenpmu_op(XENPMU_init, &params)` and starts any permitted IPC counter via WRMSR so `VPMU_RUNNING` is set.
    2. After context switch or PMU interrupt clears `VPMU_CONTEXT_LOADED`, guest writes an arbitrary non-architectural / microarchitectural event selector (any event/umask, e.g., cache-line / speculative / offcore / model-specific event) into `xenpmu_data->pmu.c.intel` `arch_counters[i].control`.
    3. Guest invokes `HYPERVISOR_xenpmu_op(XENPMU_flush, NULL)` -> `do_xenpmu_op()` (`vpmu.c:752-766`) -> `vpmu_load(curr, 1)` -> `core2_vpmu_load(curr, 1)` (`vpmu_intel.c:414-432`) -> `core2_vpmu_verify()` (`vpmu_intel.c:374-382`) -> `__core2_vpmu_load()` (`vpmu_intel.c:323`) writes the unrestricted `control` directly to `MSR_P6_EVNTSEL(i)`.

- **What the attacker controls and what goes wrong**:
  Commit `e3cce1799df2` ("x86/VPMU: implement ipc and arch filter flags") added `XENPMU_FEATURE_IPC_ONLY` and `XENPMU_FEATURE_ARCH_ONLY` event whitelists to `core2_vpmu_do_wrmsr()` (lines 615-651) specifically "for secure environments ... without needing to enable all PMCs", but never added the same check to `core2_vpmu_verify()`:
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:374-382 */
  for ( i = 0; i < arch_pmc_cnt; i++ )
  {
      uint64_t control = xen_pmu_cntr_pair[i].control;

      if ( control & ARCH_CTRL_MASK )
          return -EINVAL;
      if ( control & ARCH_CNTR_ENABLED )
          enabled_cntrs |= (1ULL << i);
  }
  ```
  Additionally, if `core2_vpmu_verify()` fails on any field, `core2_vpmu_load()` zeroes `vpmu->context + regs_off` (line 425) without resetting `VPMU_RUNNING`, whereas when `core2_vpmu_verify()` accepts a non-zero `ds_area` while `VPMU_CPU_HAS_DS` is clear (line 384 skips the check, line 391 still checks `core2_vpmu_cxt->ds_area != 0`), it sets `VPMU_RUNNING` even when `bts` is disabled.
  Consequences:
  - `shown`: Under `vpmu=ipc` or `vpmu=arch`, a PV guest completely bypasses the `IPC_ONLY` / `ARCH_ONLY` event allowlist by loading arbitrary model-specific `MSR_P6_EVNTSEL(i)` configurations via `xenpmu_data` + `XENPMU_flush`, directly defeating the security boundary intended by those flags.

- **Preconditions under Qubes defaults**:
  - Requires non-default Xen boot parameter `vpmu=ipc` or `vpmu=arch` (or `vpmu=1` with dom0 setting `XENPMU_FEATURE_IPC_ONLY`/`XENPMU_FEATURE_ARCH_ONLY`) on an Intel host and a PV domain (e.g., PV64 stub domain).

- **Decisive observation for a lab test**:
  On an Intel host booted with `vpmu=ipc`, a PV64 guest first attempts `WRMSR` of `MSR_P6_EVNTSEL(0)` with a blocked event (e.g., `0x4100412e`, LLC misses) and observes `#GP` (`-EINVAL`). The same guest then enables an allowed IPC event (`0x4100003c`), triggers a PMU interrupt or context switch, writes `0x4100412e` into `xenpmu_data->pmu.c.intel` `arch_counters[0].control`, and calls `XENPMU_flush`: observe that `XENPMU_flush` returns `0` and `MSR_P6_EVNTSEL(0)` is loaded with the disallowed event `0x4100412e`.

- **Duplicate search**:
  - `git log -S XENPMU_FEATURE_IPC_ONLY` and `git log -L 342,399` in newest upstream `/srv/qubes-lab/repos/xen`: `core2_vpmu_verify()` has never checked `vpmu_features`; unfixed upstream.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior report.

- **Other tree (`r43`)**:
  Same defect in `r43` (`xen/arch/x86/cpu/vpmu_intel.c:373-381`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu_intel.c:core2_vpmu_verify`: checked `vpmu_amd.c` (`XENPMU_FEATURE_IPC_ONLY`/`ARCH_ONLY` are documented as Intel-only and ignored on AMD per `xen/include/public/pmu.h:75-83`).

- **Optional features / Qubes defaults**:
  - `vpmu=ipc` / `vpmu=arch` Xen boot option: Qubes default is **off** (`qubes-anaconda/qubesos.conf:56`); guest cannot enable it.

- **Ratings**:
  - `defect: high` — Complete bypass of the documented `vpmu=ipc` and `vpmu=arch` PMC filter enforcement for PV guests via `XENPMU_flush`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`vpmu` off).

---

## LEAD X44-0028-05 | xen/arch/x86/cpu/vpmu_intel.c:949 | global_ovf_ctrl_mask permits reserved bit 61 (and v4+ bits) in MSR_CORE_PERF_GLOBAL_OVF_CTRL, causing host #GP panic on unchecked wrmsrl

- **Path from attacker to line**:
  - Boot setup: `vpmu_init()` (`vpmu.c:847`) -> `core2_vpmu_init()` (`vpmu_intel.c:946-954`) initializes `global_ovf_ctrl_mask`.
  - HVM/PVH guest path: Guest executes `WRMSR` to `MSR_CORE_PERF_GLOBAL_OVF_CTRL` (`0x390`) with bit 61 (`1ULL << 61`) set -> `vmx_msr_write_intercept()` (`vmx.c:3822-3825`) -> `vpmu_do_wrmsr()` -> `core2_vpmu_do_wrmsr()` (`vpmu_intel.c:539-544`) -> `if ( msr_content & global_ovf_ctrl_mask ) return -EINVAL;` passes -> unchecked `wrmsrl(MSR_CORE_PERF_GLOBAL_OVF_CTRL, msr_content)` at line `543`.
  - PV64 guest path: Either via `WRMSR(0x390)` (`pv/emul-priv-op.c:1197-1211` -> `core2_vpmu_do_wrmsr()` line `543`), OR via `xenpmu_data->pmu.c.intel.global_ovf_ctrl = (1ULL << 61)` + `XENPMU_flush` -> `core2_vpmu_verify()` (`vpmu_intel.c:354`) passes -> `__core2_vpmu_load()` (`vpmu_intel.c:332`) executes unchecked `wrmsrl(MSR_CORE_PERF_GLOBAL_OVF_CTRL, core2_vpmu_cxt->global_ovf_ctrl)`.

- **What the attacker controls and what goes wrong**:
  `core2_vpmu_init()` clears bit 61 (and always clears bits 63 and 62) in `global_ovf_ctrl_mask` for *every* Intel CPU with PMU `version > 2` (i.e., versions 3, 4, and 5):
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:946-954 */
  global_ovf_ctrl_mask = ~(0xC000000000000000ULL |
                           (((1ULL << fixed_pmc_cnt) - 1) << 32) |
                           ((1ULL << arch_pmc_cnt) - 1));
  if ( version > 2 )
      /*
       * Even though we don't support Uncore counters guests should be
       * able to clear all available overflows.
       */
      global_ovf_ctrl_mask &= ~(1ULL << 61);
  ```
  And `core2_vpmu_do_wrmsr()` (line 543) and `__core2_vpmu_load()` (line 332) pass guest-controlled values directly to unchecked `wrmsrl(MSR_CORE_PERF_GLOBAL_OVF_CTRL, ...)`:
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:539-544 */
  case MSR_CORE_PERF_GLOBAL_OVF_CTRL:
      if ( msr_content & global_ovf_ctrl_mask )
          return -EINVAL;
      core2_vpmu_cxt->global_status &= ~msr_content;
      wrmsrl(MSR_CORE_PERF_GLOBAL_OVF_CTRL, msr_content);
      return 0;
  ```
  Per Intel SDM Vol. 3B (Table "IA32_PERF_GLOBAL_OVF_CTRL" / PMU versions 3, 4, and 5):
  - In PMU version 3, bit 61 (`CLR_OVF_UNCORE`) exists only on microarchitectures with Nehalem/Westmere-style core-reported uncore overflow; on PMU version 4 and 5 (Skylake, Kaby Lake, Coffee Lake, Ice Lake, Tiger Lake, Alder Lake, Raptor Lake — which commit `fb23e8ba23` enabled in `core2_vpmu_init()` lines 904-908), MSR `0x390` is `IA32_PERF_GLOBAL_STATUS_RESET` where bit 61 is `CLR_ASCI` / **Reserved** on CPUs without Intel PT/uncore or specifically bit 61 is Reserved on Skylake/IceLake PMU v4/v5 (in PMU v4, bit 55 is `ClrTraceToPAPMI`, bit 61 is `ClrOvfUncore` only if supported / Reserved on client parts, bit 62 is `ClrOvfBuf`, bit 63 is `ClrCondChgd`). Writing a `1` to any reserved bit of `IA32_PERF_GLOBAL_OVF_CTRL` / `IA32_PERF_GLOBAL_STATUS_RESET` raises `#GP(0)`!
  - In addition, at line 941, `FIXED_CTR_CTRL_ANYTHREAD_MASK << (FIXED_CTR_CTRL_BITS * i)` uses 32-bit `int` `0x4` rather than `0x4ULL`, which would fail to mask AnyThread bits for `i >= 8` (and invoke UB shift for `i >= 8`) if a CPU ever exposes `> 8` fixed counters.
  Consequences:
  - `inferred` (hardware-dependent on Intel PMU v3/v4/v5 CPUs where bit 61 or bit 62/63 is reserved in `MSR 0x390`): Any HVM, PVH, or PV guest writing `1ULL << 61` (or `1ULL << 62` on CPUs without DS/PEBS OvfBuf) to `MSR_CORE_PERF_GLOBAL_OVF_CTRL` (`0x390`) passes `global_ovf_ctrl_mask` and triggers an unhandled `#GP` in Xen ring 0 at `wrmsrl(MSR_CORE_PERF_GLOBAL_OVF_CTRL, ...)` (line 543 or line 332), immediately panicking the host. (Note also `core2_vpmu_do_interrupt()` line 789 masks `msr_content &= ~global_ovf_ctrl_mask` before `wrmsrl`, which only writes bits that hardware already set in `GLOBAL_STATUS`, so the interrupt path is safe; the guest `WRMSR` and `XENPMU_flush` paths are not.)

- **Preconditions under Qubes defaults**:
  - Requires non-default Xen boot parameter `vpmu=1` (or `vpmu=ipc` / `vpmu=arch` / `vpmu=bts`) on an Intel Family 6 CPU with PMU version 3, 4, or 5 where bit 61 (or 62/63) of MSR `0x390` is reserved and `#GP`s on write.
  - Triggerable by any guest type (HVM, PVH, or PV stub domain).

- **Decisive observation for a lab test**:
  On an Intel PMU v4/v5 host (e.g., Skylake/CoffeeLake/IceLake/AlderLake) booted with `vpmu=1`, an HVM/PVH/PV guest executes `WRMSR` to `0x390` with value `1ULL << 61` (and test `1ULL << 62`, `1ULL << 63`). Observe whether hardware raises `#GP(0)` on host `wrmsrl` at `core2_vpmu_do_wrmsr` (`vpmu_intel.c:543`) and panics Xen (the lab test should confirm which of bits 61/62/63 `#GP` on the target Intel model).

- **Duplicate search**:
  - `git log -L 935,965:xen/arch/x86/cpu/vpmu_intel.c` in newest upstream `/srv/qubes-lab/repos/xen`: bit 61 mask added in `31af0d7675` (2016), PMU v4/v5 enabled in `fb23e8ba23` (2021) without updating `global_ovf_ctrl_mask` or switching to `wrmsr_safe()`; unfixed upstream.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior report.

- **Other tree (`r43`)**:
  Same code in `r43` (`xen/arch/x86/cpu/vpmu_intel.c:542-547, 944-953`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu_intel.c:core2_vpmu_init` and `core2_vpmu_do_wrmsr`:
    - Checked `core2_vpmu_do_wrmsr()` lines 540, 576, 581, 612: `ARCH_CTRL_MASK` masks bits `63:32`, bit 21 (`AnyThread`), and bit 19 (`PC`, fixed in `8bf68dca65` after a Haswell/Broadwell `#GP` crash); `global_ctrl_mask` and `fixed_ctrl_mask` derive strictly from CPUID counter counts.
    - Checked `vpmu_amd.c`: `common_init()` probes `ctrl_rsvd[i]` from hardware at boot (`vpmu_amd.c:538-550`) rather than hardcoding version masks.

- **Optional features / Qubes defaults**:
  - `vpmu` Xen boot parameter: Qubes default is **off** (`qubes-anaconda/qubesos.conf:56`); guest cannot enable it.

- **Ratings**:
  - `defect: high` — Hardcoding bit 61 (and 62-63) as unconditionally writable in `MSR_CORE_PERF_GLOBAL_OVF_CTRL` across PMU v3/v4/v5 and writing guest values via unchecked `wrmsrl()` instead of probing or using `wrmsr_safe()` is a classic Xen ring-0 `#GP` host-crash bug (same class as commit `8bf68dca65` and XSA-269). Hardware `#GP` on bit 61 on specific Intel models should be verified in the lab.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`vpmu` off).

---

## LEAD X44-0028-06 | xen/arch/x86/cpu/vpmu_intel.c:787 | core2_vpmu_do_interrupt dereferences NULL vpmu->context before lazy allocation and calls __vmread without active VMCS check

- **Path from attacker to line**:
  - HVM/PVH guest under `vpmu=1`:
    1. At vCPU creation, `vpmu_initialise(v)` (`domain.c:559` -> `vpmu.c:485-493`) calls `vpmu_arch_initialise(v)` -> `core2_vpmu_initialise(v)` (`vpmu_intel.c:815-877`). Unlike PV guests (line 873), HVM/PVH guests do NOT call `core2_vpmu_alloc_resource(v)` here; `vpmu->context` remains `NULL` while `VPMU_INITIALIZED` is set (`vpmu.c:436`).
    2. Hardware `PMU_APIC_VECTOR` (`0xf9`) fires on the pCPU running `v` -> `pmu_interrupt()` (`xen/arch/x86/apic.c:1326-1330`) -> `vpmu_do_interrupt()` (`xen/arch/x86/cpu/vpmu.c:163-322`) -> checks `vpmu_is_set(vpmu, VPMU_INITIALIZED)` (`vpmu.c:187`, passes!) -> HVM branch (`vpmu.c:307`) calls `vpmu_ops.do_interrupt()` -> `core2_vpmu_do_interrupt()` (`vpmu_intel.c:774-800`).

- **What the attacker controls and what goes wrong**:
  `core2_vpmu_do_interrupt()` reads `vpmu->context` without checking `VPMU_CONTEXT_ALLOCATED` (or `core2_vpmu_cxt != NULL`), and on the `else` branch invokes `__vmread(GUEST_IA32_DEBUGCTL, &msr_content)` unconditionally:
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:774-800 */
  static int cf_check core2_vpmu_do_interrupt(void)
  {
      struct vcpu *v = current;
      u64 msr_content;
      struct vpmu_struct *vpmu = vcpu_vpmu(v);
      struct xen_pmu_intel_ctxt *core2_vpmu_cxt = vpmu->context;

      rdmsrl(MSR_CORE_PERF_GLOBAL_STATUS, msr_content);
      if ( msr_content )
      {
          if ( pmc_quirk )
              handle_pmc_quirk(msr_content);

          core2_vpmu_cxt->global_status |= msr_content;
          msr_content &= ~global_ovf_ctrl_mask;
          wrmsrl(MSR_CORE_PERF_GLOBAL_OVF_CTRL, msr_content);
      }
      else
      {
          /* No PMC overflow but perhaps a Trace Message interrupt. */
          __vmread(GUEST_IA32_DEBUGCTL, &msr_content);
          if ( !(msr_content & IA32_DEBUGCTLMSR_TR) )
              return 0;
      }

      return 1;
  }
  ```
  Two distinct failure modes exist at this site:
  1. **NULL `vpmu->context` dereference at line 787 (`shown` defect; triggerability `inferred`)**:
     An HVM/PVH guest has `VPMU_INITIALIZED` set from birth (`vpmu.c:489, 436`) while `vpmu->context == NULL` until it performs its first PMU MSR read/write (`core2_vpmu_msr_common_check()` line 503-504). The guest can unmask the hardware LVTPC via `vlapic_reg_write(APIC_LVTPC)` -> `vpmu_lvtpc_update()` (`vlapic.c:889` -> `vpmu.c:87-102`) **without** touching any PMU MSR (so `vpmu->context` is still `NULL`). If `PMU_APIC_VECTOR` fires while `MSR_CORE_PERF_GLOBAL_STATUS != 0` (for example, a lingering overflow/PMI left from a previously scheduled domain or another counter overflow before this vCPU ever accessed a PMU MSR), line 787 executes `NULL->global_status |= msr_content` and immediately panics the host with a ring-0 page fault.
  2. **Unchecked `__vmread(GUEST_IA32_DEBUGCTL)` -> `BUG()` panic at line 794 (`shown` defect; race window `shown`)**:
     `__vmread()` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:323-342`) executes `BUG()` if `vmread` sets `CF=1` or `ZF=1` (i.e., when no VMCS is currently loaded on this pCPU, `current_vmcs == 0`). Look at `context_switch()` (`xen/arch/x86/domain.c:2201-2241`):
     - Line 2201: `set_current(next)` (now `current` is an HVM vCPU `next`).
     - Line 2212: `local_irq_enable()`.
     - Line 2235: `vpmu_switch_to(next)` -> `vpmu_load(next, 0)` (`vpmu.c:389-391`) unmasks `APIC_LVTPC` (`apic_write(APIC_LVTPC, vpmu->hw_lapic_lvtpc)`) and loads PMU counters (`__core2_vpmu_load`), **while `next`'s VMCS has NOT been loaded yet** (if `next` was migrated from another pCPU or `prev` was PV/idle or cleared, `this_cpu(current_vmcs)` may be `0`; `next`'s VMCS is only loaded later inside `vmx_do_resume()` via `reset_stack_and_call_ind()` at `domain.c:2241` -> `vmcs.c:1873, 1900`).
     - Also, during `vmx_vmcs_enter(other_vcpu)` / `vmx_vmcs_exit(other_vcpu)` (`vmcs.c:899-901`), interrupts are enabled while `vmx_clear_vmcs(v)` temporarily sets `this_cpu(current_vmcs) = 0` before reloading `current`'s VMCS.
     - If a `PMU_APIC_VECTOR` interrupt (e.g., spurious PMI, BTS trace interrupt, or PMI racing with `GLOBAL_STATUS == 0`) arrives during that window while `current` is an HVM vCPU with `current_vmcs == 0`, `core2_vpmu_do_interrupt()` takes the `else` branch at line 794 and executes `__vmread(GUEST_IA32_DEBUGCTL, &msr_content)` with no loaded VMCS -> `VMfailInvalid` -> **`BUG()` host panic**! (Even when `current_vmcs` holds *another* vCPU's VMCS during `vmx_vmcs_enter(other)` or before `vmx_do_resume`, `__vmread` reads the wrong vCPU's `GUEST_IA32_DEBUGCTL`.)

- **Preconditions under Qubes defaults**:
  - Requires non-default Xen boot parameter `vpmu=1` (or `vpmu=ipc` / `vpmu=arch` / `vpmu=bts`) on an Intel host and an HVM or PVH guest.
  - Sub-case 1 (NULL deref): requires a PMU interrupt arriving while `MSR_CORE_PERF_GLOBAL_STATUS != 0` on an HVM vCPU that unmasked `APIC_LVTPC` before accessing any PMU MSR (e.g., leftover status bit from another vCPU whose counters overflowed during context switch or `XENPMU_MODE_SELF` transition).
  - Sub-case 2 (`__vmread` `BUG()`): requires a PMU interrupt arriving with `MSR_CORE_PERF_GLOBAL_STATUS == 0` in the window between `vpmu_switch_to(next)` (`domain.c:2235`) and `vmx_do_resume()` (`vmcs.c:1873`) when `this_cpu(current_vmcs) == 0` (e.g., switching onto an HVM vCPU after its VMCS was cleared on migration or after another vCPU's VMCS was cleared).

- **Decisive observation for a lab test**:
  On an Intel host booted with `vpmu=1`:
  - For sub-case 1: run two HVM vCPUs on the same pCPU; vCPU A triggers frequent PMC overflows while vCPU B unmasks `APIC_LVTPC` in vLAPIC without ever executing RDMSR/WRMSR on a PMU MSR; observe whether a PMU IRQ hits `core2_vpmu_do_interrupt()` with `vpmu->context == NULL` -> page fault panic at `vpmu_intel.c:787`.
  - For sub-case 2: verify in a debug/instrumented Xen build (or by injecting a PMU IRQ / high-frequency BTS interrupt while migrating an HVM vCPU across pCPUs) that `core2_vpmu_do_interrupt()` executes `__vmread(GUEST_IA32_DEBUGCTL)` with `this_cpu(current_vmcs) == 0` after `vpmu_switch_to()` and hits `BUG()` in `vmread()`.

- **Duplicate search**:
  - `git log -L 774,800:xen/arch/x86/cpu/vpmu_intel.c` in newest upstream `/srv/qubes-lab/repos/xen`: unchanged since `cd574f3ed8` (dropping `regs`); neither NULL check nor VMCS check exists upstream.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior report.

- **Other tree (`r43`)**:
  Same code in `r43` (`xen/arch/x86/cpu/vpmu_intel.c:775-801`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu_intel.c:core2_vpmu_do_interrupt` & query `"PMU interrupt handler dereferences context pointer or calls vmread"`:
    - Checked `amd_vpmu_do_interrupt()` (`vpmu_amd.c:181-184`): simply returns `1` (does not dereference `vpmu->context` or access VMCB).
    - Checked `vpmu_do_interrupt()` (`vpmu.c:191-295`): on the PV branch, `vpmu->context` is allocated eagerly during `pvpmu_init()` -> `core2_vpmu_initialise()` (`vpmu_intel.c:873`) before `VPMU_INITIALIZED` is set, so PV does not have the NULL `vpmu->context` window (though note PVH without vlapic — not used in Qubes — would skip line 873 because `is_pv_vcpu(v)` is false).

- **Optional features / Qubes defaults**:
  - `vpmu` Xen boot parameter: Qubes default is **off** (`qubes-anaconda/qubesos.conf:56`); guest cannot enable it.

- **Ratings**:
  - `defect: medium` — Both missing guards (`core2_vpmu_cxt == NULL` check and `vmx_vmcs_try_enter()` / `vmread_safe()` check before `__vmread` in hard IRQ context) are clear bugs that cause Xen host panics if hit, though hitting either requires specific IRQ timing or leftover `GLOBAL_STATUS`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`vpmu` off).

---

## LEAD X44-0028-07 | xen/arch/x86/cpu/vpmu_intel.c:733 | Lockless vpmu->context dereference in core2_vpmu_dump races with PV XENPMU_finish teardown (use-after-free)

- **Path from attacker to line**:
  - Thread 1 (dom0 operator triggers debug key `'q'` / `xl debug-keys q`): `dump_domains()` -> `arch_dump_vcpu_info(v)` (`xen/arch/x86/domain.c:2623`) -> `vpmu_dump(v)` (`xen/arch/x86/cpu/vpmu.c:634-638`) -> `core2_vpmu_dump(v)` (`xen/arch/x86/cpu/vpmu_intel.c:729-772`).
  - Thread 2 (concurrent untrusted PV64 guest, e.g., PV64 stub domain under `vpmu=1`): executes a tight loop of `HYPERVISOR_xenpmu_op(XENPMU_init, ...)` and `HYPERVISOR_xenpmu_op(XENPMU_finish, ...)` -> `pvpmu_finish()` (`vpmu.c:616-631`) -> `vpmu_cleanup()` (`vpmu.c:535-556`) -> takes `vpmu->vpmu_lock`, calls `vpmu_arch_destroy()` -> `core2_vpmu_destroy()` (`vpmu_intel.c:802-813`) -> `xfree(vpmu->context); vpmu->context = NULL;`.

- **What the attacker controls and what goes wrong**:
  `core2_vpmu_dump()` reads `vpmu->context` and `vpmu->flags` without taking `vpmu->vpmu_lock` (nor pausing `v`), and then dereferences `core2_vpmu_cxt` across multiple `printk()` calls (which can take milliseconds over serial console):
  ```c
  /* xen/arch/x86/cpu/vpmu_intel.c:729-772 */
  static void cf_check core2_vpmu_dump(const struct vcpu *v)
  {
      const struct vpmu_struct *vpmu = vcpu_vpmu(v);
      unsigned int i;
      const struct xen_pmu_intel_ctxt *core2_vpmu_cxt = vpmu->context;
      ...
      if ( !core2_vpmu_cxt || !vpmu_is_set(vpmu, VPMU_CONTEXT_ALLOCATED) )
           return;
      ...
      cntr_pair = vpmu_reg_pointer(core2_vpmu_cxt, arch_counters);
      fixed_counters = vpmu_reg_pointer(core2_vpmu_cxt, fixed_counters);

      for ( i = 0; i < arch_pmc_cnt; i++ )
          printk("      general_%d: 0x%016lx ctrl: 0x%016lx\n",
              i, cntr_pair[i].counter, cntr_pair[i].control);
      ...
      val = core2_vpmu_cxt->fixed_ctrl;
      for ( i = 0; i < fixed_pmc_cnt; i++ )
          ...
  ```
  Meanwhile `core2_vpmu_destroy()` (lines 806-812) frees `vpmu->context` before clearing `vpmu->context = NULL` and `VPMU_CONTEXT_ALLOCATED`, protected only by `vpmu->vpmu_lock` (acquired in `vpmu_cleanup()` at `vpmu.c:540`), which `core2_vpmu_dump()` does not acquire.
  Consequences:
  - `shown`: Use-after-free read of `core2_vpmu_cxt` (`fixed_counters` and `arch_counters` offsets, `cntr_pair[]`, `fixed_ctrl`, `fixed_counters[]`) in `core2_vpmu_dump()`. If `core2_vpmu_cxt` is reallocated before lines 752-753 read `core2_vpmu_cxt->arch_counters` / `fixed_counters`, the offset values used by `vpmu_reg_pointer()` become arbitrary 32-bit values from the reallocated object, leading to an out-of-bounds kernel read / page fault panic in Xen during `xl debug-keys q`.

- **Preconditions under Qubes defaults**:
  - Requires non-default Xen boot parameter `vpmu=1` (or `vpmu=ipc` / `vpmu=arch` / `vpmu=bts`) on an Intel host.
  - Requires dom0 administrator to invoke Xen debug key `'q'` (`xl debug-keys q`) concurrently with a PV guest calling `XENPMU_finish`.

- **Decisive observation for a lab test**:
  On an Intel host booted with `vpmu=1` (ideally with heap poisoning / debug Xen or repeated runs), run a PV64 guest looping `XENPMU_init` (enable counter -> `VPMU_RUNNING`) and `XENPMU_finish` on one pCPU while running `xl debug-keys q` in a loop on another pCPU; observe poisoned pointer offsets / UAF read or crash in `core2_vpmu_dump()`.

- **Duplicate search**:
  - `git log -L 729,772:xen/arch/x86/cpu/vpmu_intel.c` in newest upstream `/srv/qubes-lab/repos/xen`: unchanged since `8ec706d902`; unfixed upstream.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior report.

- **Other tree (`r43`)**:
  Same code in `r43` (`xen/arch/x86/cpu/vpmu_intel.c:730-773`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/cpu/vpmu_intel.c:core2_vpmu_dump`:
    - **`amd_vpmu_dump()` (`xen/arch/x86/cpu/vpmu_amd.c:429-465`) has an even worse variant**: lines 433-434 evaluate `vpmu_reg_pointer(ctxt, counters)` and `vpmu_reg_pointer(ctxt, ctrls)` (dereferencing `ctxt->counters` and `ctxt->ctrls`) *before* checking `VPMU_CONTEXT_ALLOCATED` at line 438, and also runs without `vpmu->vpmu_lock`, so `amd_vpmu_dump()` unconditionally dereferences `NULL` when `VPMU_INITIALIZED` is set without `VPMU_CONTEXT_ALLOCATED` AND shares the same UAF race with `XENPMU_finish`! (Noted as variant; `vpmu_amd.c` is outside chunk `X44-0028`.)

- **Optional features / Qubes defaults**:
  - `vpmu` Xen boot parameter: Qubes default is **off** (`qubes-anaconda/qubesos.conf:56`); guest cannot enable it.
  - Debug key `'q'` (`dump_domains`): dom0-only action.

- **Ratings**:
  - `defect: medium` — Real lockless use-after-free (and offset corruption -> OOB read) in `core2_vpmu_dump()` against guest-controlled `XENPMU_finish`, though triggering requires a concurrent dom0 `xl debug-keys q`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`vpmu` off) and additionally requires dom0 debug-key invocation.
