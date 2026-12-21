# Findings — X43-0006

Note on `scope.tsv` reachability: `scope.tsv` describes all three files in `X43-0006` (`op_model_p4.c`, `op_model_ppro.c`, `xen/arch/x86/oprofile/xenoprof.c`) as reachable via `xenoprof_op`. In the actual `r43` source:
- `HYPERVISOR_xenoprof_op` is wired only for PV64 (`xen/include/hypercall-defs.c:269`; `CONFIG_PV32` is disabled in Qubes `xen/.config`, and HVM/PVH have `-`), and every `xenoprof_op` sub-op that reaches functions in this chunk (`XENOPROF_counter`, `XENOPROF_ibs_counter`, `reserve_counters`, `setup_events`, `enable_virq`, `start`, `stop`) is restricted to `xenoprof_primary_profiler` (`xen/common/xenoprof.c:704`), which only `is_hardware_domain(d)` (dom0) can acquire (`xen/common/xenoprof.c:647-651`).
- Conversely, `scope.tsv` omits the actual guest-reachable entry point into `op_model_ppro.c`: `vmx_msr_read_intercept()` (`xen/arch/x86/hvm/vmx/vmx.c:3409`), `vmx_msr_write_intercept()` (`vmx.c:3723`), and `vmx_vcpu_destroy()` (`vmx.c:681`), which invoke `passive_domain_do_rdmsr()`, `passive_domain_do_wrmsr()`, and `passive_domain_destroy()` for any HVM or PVH guest on Intel VMX, even when dom0 never initializes xenoprof.

---

## LEAD X43-0006-01 | xen/arch/x86/oprofile/op_model_ppro.c:237 | ppro_allocate_msr() overwrites vpmu->context and clears VPMU flags without checking is_passive() or existing VPMU allocation

- **Path from attacker to the line:**
  1. At boot on Intel CPUs with architectural performance monitoring (`cpu_has_arch_perfmon`, family 6 model not 14/15), `__initcall(nmi_init)` (`xen/arch/x86/oprofile/nmi_int.c:474`) calls `arch_perfmon_init()` (`nmi_int.c:378-387,456`), setting `model = &op_arch_perfmon_spec` and calling `arch_perfmon_setup_counters()` (`xen/arch/x86/oprofile/op_model_ppro.c:297-317`), which sets `num_counters = min_t(u8, cpuid_eax(0xa).num_counters, OP_MAX_COUNTER)` (8 on modern Intel CPUs with `smt=off`).
  2. An untrusted HVM or PVH guest (AppVM, driver domain) executes `RDMSR` with `ECX` set to `MSR_P6_EVNTSEL(4..7)` (`0x18a..0x18d`).
  3. VMExit `EXIT_REASON_MSR_READ` (`xen/arch/x86/hvm/vmx/vmx.c:4523-4527`) -> `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3554,3653`) -> `vmx_msr_read_intercept()` (`vmx.c:3336`).
  4. `vmx_msr_read_intercept()` only matches `case MSR_P6_EVNTSEL(0)...MSR_P6_EVNTSEL(3):` (`vmx.c:3400`, vs `0..7` on the write side at `vmx.c:3714`), so `0x18a..0x18d` falls into `default:` and calls `passive_domain_do_rdmsr(msr, msr_content)` (`vmx.c:3409`).
  5. `passive_domain_do_rdmsr()` (`nmi_int.c:59-68`) calls `passive_domain_msr_op_checks()` (`nmi_int.c:43-57`), which does not check `is_passive(current->domain)` or whether xenoprof is active; `ppro_is_arch_pmu_msr()` (`op_model_ppro.c:209-227`) returns `1` for `0x18a..0x18d` whenever `num_counters >= 5`; because `VPMU_PASSIVE_DOMAIN_ALLOCATED` is unset, `nmi_int.c:53-55` calls `model->allocated_msr(current)` -> `ppro_allocate_msr(current)` (`op_model_ppro.c:229-246`).

- **What the attacker controls and what goes wrong:**
  The guest controls the MSR number (`ECX = 0x18a..0x18d`) and when it invokes `RDMSR` relative to VPMU state transitions. `ppro_allocate_msr()` does not take `vpmu->vpmu_lock`, does not check `is_passive(v->domain)`, and does not check whether `vpmu->context` or `VPMU_CONTEXT_ALLOCATED` is already set:
  ```c
  // xen/arch/x86/oprofile/op_model_ppro.c:229-246
  static int cf_check ppro_allocate_msr(struct vcpu *v)
  {
      struct vpmu_struct *vpmu = vcpu_vpmu(v);
      struct arch_msr_pair *msr_content;

      msr_content = xzalloc_array(struct arch_msr_pair, num_counters);
      if ( !msr_content )
          goto out;
      vpmu->context = (void *)msr_content;
      vpmu_clear(vpmu);
      vpmu_set(vpmu, VPMU_PASSIVE_DOMAIN_ALLOCATED);
      return 1;
  out:
      printk(XENLOG_G_WARNING "Insufficient memory for oprofile,"
             " oprofile is unavailable on dom%d vcpu%d\n",
             v->vcpu_id, v->domain->domain_id);
      return 0;
  }
  ```
  Consequences:
  - `shown` (under Qubes defaults, `vpmu=0`): Any non-passive HVM or PVH guest on Intel hardware with `num_counters >= 5` bypasses the expected `#GP` on `RDMSR(0x18a..0x18d)`, allocates `num_counters * sizeof(struct arch_msr_pair)` (128 bytes for 8 counters) per vCPU on the Xen heap, sets `VPMU_PASSIVE_DOMAIN_ALLOCATED`, and receives `0` (`X86EMUL_OKAY`). This allocation is bounded to one per vCPU and freed by `vmx_vcpu_destroy()` -> `passive_domain_destroy()` -> `ppro_free_msr()` (`op_model_ppro.c:248-256`). It also enables the default-reachable entry to `LEAD X43-0006-02`.
  - `shown` (when Xen `vpmu=1` / `XENPMU_MODE_SELF` is enabled, non-default): If the guest first triggers VPMU allocation (e.g., `RDMSR(0xc1)` -> `core2_vpmu_alloc_resource()` at `xen/arch/x86/cpu/vpmu_intel.c:436-485`, acquiring `PMU_OWNER_HVM`, allocating `vpmu->context` and `vpmu->priv_context`, setting `VPMU_CONTEXT_ALLOCATED`), gets context-switched out while `!VPMU_RUNNING` (causing `vpmu_save()` at `xen/arch/x86/cpu/vpmu.c:361` to set `per_cpu(last_vcpu, pcpu) = v` and `core2_vpmu_save()` at `vpmu_intel.c:292` to re-enable VMX read intercepts for `MSR_P6_EVNTSEL(0..arch_pmc_cnt-1)`), and then executes `RDMSR(0x18a)`:
    1. `ppro_allocate_msr()` overwrites `vpmu->context` and calls `vpmu_clear(vpmu)`, leaking `core2_vpmu_cxt` and `vpmu->priv_context` on the Xen heap.
    2. Because `vpmu_clear(vpmu)` clears `VPMU_CONTEXT_ALLOCATED`, `vpmu_arch_destroy()` (`vpmu.c:505-506`) returns immediately during vCPU teardown, skipping `core2_vpmu_destroy()` -> `release_pmu_ownership(PMU_OWNER_HVM)` (permanently leaking PMU ownership) and skipping `vpmu_clear_last()` (`vpmu.c:515-518`).
    3. After the domain is destroyed and `free_vcpu_struct(v)` runs, `per_cpu(last_vcpu, pcpu)` remains a dangling pointer to the freed `struct vcpu`. On subsequent CPU offline (e.g., S3 suspend or `xen-hptool cpu-offline`), `cpu_callback()` (`vpmu.c:784-805`) dereferences `vcpu_vpmu(vcpu)` on that freed `struct vcpu` (use-after-free).
  - `inferred` (when `vpmu=1` and freed `struct vcpu` memory is reclaimed): If the reclaimed memory has bit `VPMU_CONTEXT_ALLOCATED` (`0x0002`) set at the `vpmu.flags` offset, `cpu_callback()` (`vpmu.c:795-800`) executes `vpmu_save_force(vcpu)` -> `__core2_vpmu_save(vcpu)` (`vpmu_intel.c:253-275`), writing hardware PMU MSR values through a corrupted `vpmu->context` pointer (host crash or arbitrary Xen memory corruption).
  - `inferred` (when dom0 enables xenoprof on a passive domain): Lines 237-239 store `vpmu->context = msr_content` and update `vpmu->flags` (`vpmu_clear` + `vpmu_set`) without a compiler barrier (`barrier()` / `WRITE_ONCE`). If the compiler merges the flag updates and reorders the `flags` store ahead of `vpmu->context`, an NMI firing in between runs `ppro_check_ctrs()` (`op_model_ppro.c:140,150-158`), sees `VPMU_PASSIVE_DOMAIN_ALLOCATED` set, and dereferences `msrs_content == NULL`.
  - `shown` (minor defect): `op_model_ppro.c:242-244` passes `v->vcpu_id, v->domain->domain_id` to `"dom%d vcpu%d"`, swapping the two identifiers in the warning log.

- **Preconditions under Qubes defaults (and what could not be established):**
  - Domain type: Any untrusted HVM or PVH qube (AppVM, sys-net, sys-usb) on Intel VMX.
  - Host CPU: Intel CPU with architectural perfmon (`cpu_has_arch_perfmon`) reporting `CPUID.0xA.EAX[15:8] >= 5` (8 general-purpose counters on Skylake, Cascade Lake, Ice Lake, Tiger Lake, Alder Lake, Raptor Lake, and Xeon CPUs when SMT is disabled).
  - Config: `CONFIG_XENOPROF=y` (enabled in Qubes 4.3 `xen/.config`), `smt=off` (Qubes 4.3 default), dummy XSM (no XSM gate on VMX MSR intercepts).
  - For the heap leak, PMU ownership leak, and dangling `last_vcpu` UAF: additionally requires non-default Xen boot parameter `vpmu=1` (`XENPMU_MODE_SELF`) and (for the UAF dereference) a subsequent CPU offline or S3 suspend event.
  - Could not establish from source alone: whether GCC 14.3.1 in the shipped Fedora 41 Qubes `xen-syms` actually reorders lines 237-239 in `ppro_allocate_msr()`, or which specific older Intel SKUs report `num_counters <= 4` even with `smt=off`.

- **Decisive observation for a lab test:**
  1. Under Qubes 4.3 defaults (`vpmu=0`, `smt=off`) on an Intel host where `CPUID.0xA.EAX[15:8] >= 5`: an HVM or PVH guest executing `RDMSR` on `0x18a..0x18d` (`MSR_P6_EVNTSEL(4..7)`) observes `X86EMUL_OKAY` returning `0` instead of `#GP` (whereas `0x18e` raises `#GP`), and inspecting the guest vCPU's `vpmu.flags` shows `VPMU_PASSIVE_DOMAIN_ALLOCATED` set with non-NULL `vpmu.context`.
  2. On the same Intel host booted with `vpmu=1`: an HVM/PVH guest executes `RDMSR(0xc1)` (allocating `core2_vpmu_cxt`), yields/triggers a context switch with counters stopped (setting `per_cpu(last_vcpu, pcpu)` and re-enabling read intercepts), executes `RDMSR(0x18a)` (clobbering `vpmu->context` and clearing `VPMU_CONTEXT_ALLOCATED`), and is then destroyed; observe that `vpmu_arch_destroy()` returns early without clearing `per_cpu(last_vcpu, pcpu)` or calling `release_pmu_ownership(PMU_OWNER_HVM)`, and a subsequent CPU offline / S3 suspend triggers `cpu_callback()` dereferencing the freed `struct vcpu` pointer (fault/crash or ASan/poison-pattern crash on debug/instrumented builds).

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes` on `aws:/srv/qubes-lab/repos/xen`): `xen/arch/x86/oprofile/op_model_ppro.c` and all of xenoprofile were deleted in upstream commit `69e8aaf9cce2` (`xen: Drop xenoprofile support`, 2026-01-05). Before removal, the last change to `ppro_allocate_msr()` was `c1811b988f` (`x86/oprofile: switch to xv[mz]alloc_array()`); the missing `is_passive()` and `vpmu->context` overwrite checks were never fixed prior to removal. `vmx.c`'s asymmetric `MSR_P6_EVNTSEL(0)...MSR_P6_EVNTSEL(3)` (read) vs `0..7` (write) dates back to `23b477dfa6` and remains in `r44` (harmless there once `passive_domain_do_rdmsr` was removed).
  - `xsa-history.tsv`: No XSAs listed for `xen/arch/x86/oprofile/op_model_ppro.c` (subsystem `xen/common/xenoprof.c` has XSA-146, XSA-151, XSA-152, XSA-313).
  - Tracker grep (`/srv/qubes-lab/tracker`): **Partial duplicate of `EXP-U26`** (`/srv/qubes-lab/tracker/work/EXP-U26/finding-01/report.md`, `notes/03-xenoprof.md`, `covered-clean.md`). `EXP-U26` already identified and live-tested on bare-metal `perf3bm` (Xeon E-2386G, `num_events=8`) that HVM/PVH reads of `IA32_PERFEVTSEL4..7` enter `passive_domain_do_rdmsr()` -> `ppro_allocate_msr()`, and noted that under non-default `vpmu=1` this overwrites and leaks `vpmu->context`. **New beyond `EXP-U26`**: `EXP-U26` missed that `vpmu_clear(vpmu)` clearing `VPMU_CONTEXT_ALLOCATED` causes `vpmu_arch_destroy()` to skip `vpmu_clear_last()` and `release_pmu_ownership(PMU_OWNER_HVM)`, leaving a **dangling `per_cpu(last_vcpu, pcpu)` use-after-free** triggered by `cpu_callback()` on CPU offline / S3 suspend (plus the missing compiler barrier vs NMI `ppro_check_ctrs` and swapped `printk` args).

- **Comparison with `r44`:**
  `r44` (`Xen 4.22.0`) does **not** have `xen/arch/x86/oprofile/` or `passive_domain_do_rdmsr()` (removed in `69e8aaf9cce2`). `r44` still has `case MSR_P6_EVNTSEL(0)...MSR_P6_EVNTSEL(3):` at `xen/arch/x86/hvm/vmx/vmx.c:3509` (vs `0..7` at `:3820`), so `RDMSR(0x18a..0x18d)` falls to `default:` and injects `#GP` cleanly without invoking any oprofile code. This defect is **`r43`-only**.

- **Variants checked (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r43:xen/arch/x86/oprofile/op_model_ppro.c:ppro_allocate_msr -k 10`:
    - `xen/arch/x86/oprofile/nmi_int.c:43-57` (`passive_domain_msr_op_checks`): directly participates in this defect by omitting `is_passive(current->domain)` before invoking `model->allocated_msr(current)`.
    - `xen/arch/x86/oprofile/op_model_ppro.c:248-256` (`ppro_free_msr`): omits `vpmu->context = NULL` after `xfree()`, but only runs in offline `vmx_vcpu_destroy()` before `free_vcpu_struct()`.
    - `xen/arch/x86/oprofile/nmi_int.c:155-179` (`allocate_msrs`): dom0-only (`XENOPROF_reserve_counters`), frees partial allocations on error, does not touch `vpmu->context`.
    - `xen/arch/x86/cpu/vpmu_intel.c:436-497` (`core2_vpmu_alloc_resource`): guarded by `!vpmu_is_set(vpmu, VPMU_CONTEXT_ALLOCATED)` in `core2_vpmu_msr_common_check()` (`vpmu_intel.c:506`) or called once on PV init; clean against self-overwrite, though vulnerable to `ppro_allocate_msr()` clobbering it.
    - `xen/common/xenoprof.c:239-326` (`alloc_xenoprof_struct`): guarded by `if ( d->xenoprof == NULL )` (`xen/common/xenoprof.c:667`).
  - `xenidx.py query --tree r43 "overwrite vpmu context without checking allocated or freeing previous context" -k 10`:
    - `xen/arch/x86/cpu/vpmu_amd.c:472-508` (`amd_vpmu_initialise`): called only once during `vpmu_arch_initialise()` (`vpmu.c:409` asserts `!vpmu->context`); also has the same swapped `v->vcpu_id, v->domain->domain_id` in OOM `printk` at `vpmu_amd.c:486` (and `vpmu_intel.c:494`).
    - `xen/arch/x86/cpu/vpmu.c:324-332` (`vpmu_allocate_context`): guarded by `CONFIG_MEM_SHARING` (disabled in Qubes `xen/.config`).
    - `xen/arch/x86/cpu/vpmu_intel.c:803-815` (`core2_vpmu_destroy`) and `vpmu.c:335-394,462-481`: clean on their own; rely on `VPMU_CONTEXT_ALLOCATED` not being cleared behind their backs.

- **Optional features, modes, and parameters this depends on:**
  - `CONFIG_XENOPROF`: Qubes 4.3 default is **`y`** (`QubesOS/qubes-vmm-xen` `release4.3` `config:82`, mirrored in `/srv/lanes/xenwave/trees/r43/xen/.config`). Guest cannot change it.
  - Xen command line `smt=off`: Qubes 4.3 default is **`smt=off`** (`QubesOS/qubes-vmm-xen` `xen.spec.in:769-779` adds `smt=off` to `/boot/efi/EFI/qubes/xen.cfg` and `/etc/default/grub`), which exposes 8 GP counters (`> 4`) on Skylake+ Intel CPUs. Guest cannot change it.
  - Xen command line `vpmu=...`: Qubes 4.3 default is **off** (`vpmu_mode = XENPMU_MODE_OFF` at `xen/arch/x86/cpu/vpmu.c:34`; no `vpmu=` option set by Qubes `xen.spec.in` or `qubes-core-admin`; Xen `SUPPORT.md:851` marks x86 HVM vPMU "Supported, Not security supported"). Guest cannot change it.
  - Host CPU architectural perfmon (`cpu_has_arch_perfmon` and `CPUID.0xA.EAX[15:8] >= 5`): hardware-dependent on Intel family 6 CPUs (confirmed `num_events=8` on bare-metal Xeon E-2386G in `EXP-U26`). Guest cannot change it.

- **Ratings:**
  - `defect: high` — Unconditional overwrite of `vpmu->context` and clearing of `VPMU_CONTEXT_ALLOCATED` without `is_passive()` or lock checks directly causes Xen heap leaks, permanent `PMU_OWNER_HVM` leak, and a dangling `per_cpu(last_vcpu, pcpu)` use-after-free in `cpu_callback()` when `vpmu` is enabled.
  - `trigger under Qubes defaults: low` — Although any HVM/PVH guest on modern Intel hardware reaches `ppro_allocate_msr()` under Qubes 4.3 defaults (`CONFIG_XENOPROF=y`, `smt=off`), Qubes disables `vpmu` by default (`vpmu_mode == XENPMU_MODE_OFF`) and does not run xenoprof, so under defaults only the bounded 128-byte/vCPU xenheap allocation (freed on vCPU teardown) occurs; the UAF and leaks require non-default `vpmu=1`.

---

## LEAD X43-0006-02 | xen/arch/x86/oprofile/op_model_ppro.c:265 | ppro_load_msr() and ppro_save_msr() index vpmu->context[index] with guest-MSR-derived signed int index without array_index_nospec()

- **Path from attacker to the line:**
  1. On an Intel host with `cpu_has_arch_perfmon` and `num_counters >= 5` (8 on modern Intel CPUs under Qubes's default `smt=off`), `__initcall(nmi_init)` (`nmi_int.c:456,474`) sets `model = &op_arch_perfmon_spec`.
  2. An untrusted HVM or PVH guest executes `RDMSR` with `ECX = 0x18a` (`MSR_P6_EVNTSEL(4)`) once to trigger `ppro_allocate_msr()` (`LEAD X43-0006-01`), allocating `vcpu_vpmu(current)->context` and setting `VPMU_PASSIVE_DOMAIN_ALLOCATED`, and to train the bounds branch in `ppro_is_arch_pmu_msr()` (`op_model_ppro.c:218-224`) and `passive_domain_msr_op_checks()` (`nmi_int.c:50`).
  3. The guest then executes `RDMSR` (or `WRMSR` for `ppro_save_msr()`) with an out-of-bounds 32-bit `ECX` that is not caught by earlier `switch` cases in `hvm.c` or `vmx.c` (e.g., `ECX = 0x186 + offset`, including `ECX >= 0x80000186` yielding a negative signed 32-bit `index`).
  4. `vmx_vmexit_handler` (`vmx.c:4527` / `:4542`) -> `hvm_msr_read_intercept` (`hvm.c:3554,3653`) / `hvm_msr_write_intercept` (`hvm.c:3667`) -> `vmx_msr_read_intercept` (`vmx.c:3409`) / `vmx_msr_write_intercept` (`vmx.c:3723`) -> `passive_domain_do_rdmsr` (`nmi_int.c:59-68`) / `passive_domain_do_wrmsr` (`nmi_int.c:70-79`) -> `passive_domain_msr_op_checks` (`nmi_int.c:43-57`) -> `ppro_is_arch_pmu_msr` (`op_model_ppro.c:209-227`) -> `ppro_load_msr` (`op_model_ppro.c:258-271`) / `ppro_save_msr` (`op_model_ppro.c:273-287`).

- **What the attacker controls and what goes wrong:**
  The guest controls the full 32-bit `ECX` (`msr_index`). `ppro_is_arch_pmu_msr()` computes signed `int *index` directly from `msr_index` without `array_index_nospec()`, and `ppro_load_msr()` / `ppro_save_msr()` index `msrs[index]` without `array_index_nospec(index, num_counters)`:
  ```c
  // xen/arch/x86/oprofile/op_model_ppro.c:209-227
  static int cf_check ppro_is_arch_pmu_msr(u64 msr_index, int *type, int *index)
  {
      if ( (msr_index >= MSR_IA32_PERFCTR0) &&
           (msr_index < (MSR_IA32_PERFCTR0 + num_counters)) )
      {
          *type = MSR_TYPE_ARCH_COUNTER;
          *index = msr_index - MSR_IA32_PERFCTR0;
          return 1;
      }
      if ( (msr_index >= MSR_P6_EVNTSEL(0)) &&
           (msr_index < (MSR_P6_EVNTSEL(num_counters))) )
      {
          *type = MSR_TYPE_ARCH_CTRL;
          *index = msr_index - MSR_P6_EVNTSEL(0);
          return 1;
      }

      return 0;
  }

  // xen/arch/x86/oprofile/op_model_ppro.c:258-287
  static void cf_check ppro_load_msr(
      struct vcpu *v, int type, int index, u64 *msr_content)
  {
      struct arch_msr_pair *msrs = vcpu_vpmu(v)->context;
      switch ( type )
      {
      case MSR_TYPE_ARCH_COUNTER:
          *msr_content = msrs[index].counter;
          break;
      case MSR_TYPE_ARCH_CTRL:
          *msr_content = msrs[index].control;
          break;
      }
  }

  static void cf_check ppro_save_msr(
      struct vcpu *v, int type, int index, u64 msr_content)
  {
      struct arch_msr_pair *msrs = vcpu_vpmu(v)->context;

      switch ( type )
      {
      case MSR_TYPE_ARCH_COUNTER:
          msrs[index].counter = msr_content;
          break;
      case MSR_TYPE_ARCH_CTRL:
          msrs[index].control = msr_content;
          break;
      }
  }
  ```
  Consequences:
  - `shown`: `index` is a guest-controlled signed `int` (`msr_index - 0xc1` or `msr_index - 0x186`, sign-extended to 64 bits and scaled by `sizeof(struct arch_msr_pair) == 16`, spanning +/- 32 GiB around `vpmu->context`) used to index `msrs[index]` without `array_index_nospec()`, whereas Xen hardens comparable guest-MSR-derived array indices with `array_index_nospec()` in `xen/arch/x86/hvm/hvm.c:3620,3627,3637` (MTRR MSRs) and `xen/arch/x86/msr.c:288,602` (DR mask MSRs).
  - `inferred`: On Intel CPUs where Xen uses native indirect calls (eIBRS rather than LFENCE-serializing retpoline, which includes Cascade Lake / Ice Lake / Tiger Lake / Alder Lake / Raptor Lake), branch misprediction on `msr_index < MSR_P6_EVNTSEL(num_counters)` / `!model->is_arch_pmu_msr(...)` allows speculative out-of-bounds memory loads from `msrs[index].control` in `ppro_load_msr()` (and speculative out-of-bounds stores in `ppro_save_msr()`, though `ppro_save_msr()` is architecturally unreachable because `vmx.c:3713-3714` catches `0..7` and `num_counters <= 8`). Caveat: `*msr_content` is written to a stack variable and returned to `msr_split(regs, msr_content)` rather than feeding a direct second secret-dependent memory dereference inside Xen, so observable leakage depends on secondary microarchitectural forwarding/cache effects; on CPUs using LFENCE-based retpoline, the indirect calls `model->is_arch_pmu_msr` and `model->load_msr` serialize speculation.

- **Preconditions under Qubes defaults (and what could not be established):**
  - Domain type: Any untrusted HVM or PVH qube (AppVM, sys-net, sys-usb) on Intel VMX.
  - Config: Qubes 4.3 defaults (`CONFIG_XENOPROF=y`, `smt=off`, `vpmu=0`, dummy XSM).
  - Host CPU: Intel CPU with architectural perfmon (`cpu_has_arch_perfmon`), `CPUID.0xA.EAX[15:8] >= 5` (8 counters under `smt=off`), and native indirect calls (eIBRS) rather than LFENCE-serializing retpoline.
  - Could not establish from source alone: whether the speculative load in `ppro_load_msr()` reaches an observable covert channel in practice on real eIBRS Intel silicon without a downstream dependent memory access inside Xen.

- **Decisive observation for a lab test:**
  1. Disassemble `ppro_is_arch_pmu_msr`, `passive_domain_do_rdmsr`, and `ppro_load_msr` in the shipped Qubes 4.3 `xen-syms`: confirm absence of `sbb`/`cmov`/`lfence` (`array_index_nospec`) guarding `index` before the `mov 8(%rax,%rcx,16), ...` load, and confirm on an eIBRS Intel host (`spec-ctrl` boot log showing `IBRS` / no retpoline) that `RDMSR(0x18a)` allocates `vpmu->context` and returns `0` under defaults.
  2. On a bare-metal eIBRS Intel Qubes 4.3 host, check via PMU/speculation instrumentation (or architectural cache-line timing of a target xenheap line at known offset from `vpmu->context` if testing in a debug/instrumented lab) whether repeated `RDMSR(0x18a)` training followed by out-of-bounds `RDMSR(0x186 + offset)` speculatively fetches `msrs[offset].control` into L1D cache.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes` on `aws:/srv/qubes-lab/repos/xen`): `op_model_ppro.c` was deleted in commit `69e8aaf9cce2` (`xen: Drop xenoprofile support`, 2026-01-05). `ppro_load_msr()` / `ppro_save_msr()` were never hardened with `array_index_nospec()` before removal.
  - `xsa-history.tsv`: No XSAs listed for `op_model_ppro.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **Not previously reported.** `EXP-U26` documented the `RDMSR(0x18a..0x18d)` -> `ppro_allocate_msr()` -> `ppro_load_msr()` reachability, but did not report the missing `array_index_nospec()` speculative OOB indexing in `ppro_load_msr()` / `ppro_save_msr()`.

- **Comparison with `r44`:**
  `r44` (`Xen 4.22.0`) does **not** have `op_model_ppro.c` or `passive_domain_do_rdmsr()` (removed in `69e8aaf9cce2`). This defect is **`r43`-only**.

- **Variants checked (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r43:xen/arch/x86/oprofile/op_model_ppro.c:ppro_load_msr -k 10`:
    - `xen/arch/x86/oprofile/op_model_ppro.c:273-287` (`ppro_save_msr`): same missing `array_index_nospec()` pattern (included in this lead).
    - `xen/arch/x86/cpu/vpmu_intel.c:159-205,607-668` (`is_core2_vpmu_msr`, `core2_vpmu_do_wrmsr`): `tmp = msr - MSR_P6_EVNTSEL(0); if (tmp >= 0 && tmp < arch_pmc_cnt)` indexes `xen_pmu_cntr_pair[tmp].control` (write) without `array_index_nospec()`, gated by `vpmu=1` and already noted in `XF44-0028`.
    - `xen/arch/x86/cpu/vpmu_intel.c:690-727` (`core2_vpmu_do_rdmsr`): does not index an array with `index` (uses `rdmsrl(msr, *msr_content)` or `core2_vpmu_cxt->global_status`).
  - `xenidx.py query --tree r43 "guest MSR index converted to array offset without array_index_nospec" -k 10`:
    - `xen/arch/x86/include/asm/hvm/vmx/vmcs.h:613-657` (`vmx_read_guest_msr`, `vmx_write_guest_msr`): linear/binary search in `vmx_find_msr()`, returns pointer or `NULL`, no guest-derived index.
    - `xen/arch/x86/traps.c:987-1057` (`guest_rdmsr_xen`, `guest_wrmsr_xen`): switches on `idx - base` with only `case 0:`, no array indexing.
    - `xen/arch/x86/hvm/viridian/viridian.c:392-461` (`guest_rdmsr_viridian`): lines 433-443 (`HV_X64_MSR_CRASH_P0..P4`) index `vv->crash_param[idx - HV_X64_MSR_CRASH_P0]` after a `switch` without `array_index_nospec()` (outside this chunk; viridian-enabled HVM guests only).
    - `xen/arch/x86/msr.c:43-318` (`guest_rdmsr`): properly uses `array_index_nospec()` at `msr.c:288` (and `msr.c:602` in `guest_wrmsr`).

- **Optional features, modes, and parameters this depends on:**
  - `CONFIG_XENOPROF`: Qubes 4.3 default is **`y`** (`QubesOS/qubes-vmm-xen` `release4.3` `config:82`). Guest cannot change it.
  - Xen command line `smt=off`: Qubes 4.3 default is **`smt=off`** (`QubesOS/qubes-vmm-xen` `xen.spec.in:769-779`), giving 8 GP counters on Skylake+ Intel CPUs. Guest cannot change it.
  - Xen `spec-ctrl` / indirect-branch mitigation mode: default auto-selects native indirect calls with eIBRS on Cascade Lake+ / Ice Lake+ / Alder Lake+ / Raptor Lake Intel CPUs (and retpoline on older Skylake/Kaby Lake). Guest cannot change it.
  - `vpmu`: **not required** (reaches `ppro_load_msr()` with Qubes's default `vpmu=0`).

- **Ratings:**
  - `defect: medium` — Missing `array_index_nospec()` on a guest-MSR-derived signed `int` array index in `ppro_load_msr()` / `ppro_save_msr()`, inconsistent with Xen's own MSR handlers (`hvm.c:3620-3639`, `msr.c:288,602`), though without an immediate dependent second memory dereference inside Xen.
  - `trigger under Qubes defaults: medium` — Directly reachable by any HVM or PVH qube under Qubes 4.3 defaults (`CONFIG_XENOPROF=y`, `smt=off`, `vpmu=0`) on modern Intel CPUs with `num_counters >= 5`, subject to eIBRS (no LFENCE retpoline) and a microarchitectural side channel to observe the speculatively loaded value.
