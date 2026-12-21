# Findings — X43-0005

## `scope.tsv` Reachability Corrections

`scope.tsv` lists `backtrace.c`, `nmi_int.c`, and `op_model_athlon.c` as class `G` reachable via `xenoprof_op` gated by xenoprof's active and passive domain lists. That note is inaccurate in three ways:

1. `HYPERVISOR_xenoprof_op` is PV-only (`xen/include/hypercall-defs.c:269` has `-` for `hvm32`/`hvm64`; `CONFIG_PV32` is unset in `r43`), and every privileged op (`reserve_counters`, `counter`, `setup_events`, `start`, `stop`, `release_counters`, `set_backtrace`, `ibs_counter`, `get_ibs_caps`) plus `XENOPROF_enable_virq`'s call to `nmi_enable_virq()` (`xen/common/xenoprof.c:836`) requires `current->domain == xenoprof_primary_profiler`, restricted to `is_hardware_domain(d)` (dom0, `xen/common/xenoprof.c:666-669,734`) rather than active/passive lists.
2. `backtrace.c` and `op_model_athlon.c` have no guest-reachable paths under Qubes defaults (effective class `D0`/`BOOT`, not `G`).
3. For `nmi_int.c`, `scope.tsv` omits the non-hypercall Intel VMX HVM/PVH entry points: `vmx_msr_read_intercept()` (`xen/arch/x86/hvm/vmx/vmx.c:3410` -> `passive_domain_do_rdmsr()`), `vmx_msr_write_intercept()` (`vmx.c:3725` -> `passive_domain_do_wrmsr()`), and `vmx_vcpu_destroy()`/`svm_vcpu_destroy()` (`vmx.c:681`, `svm.c:1152` -> `passive_domain_destroy()`). Only `xenoprof_arch_init()` (`nmi_int.c:476`) is guest-reachable via `HYPERVISOR_xenoprof_op` (PV64 stubdomains via `NONPRIV_OP` `XENOPROF_init`).

---

## LEAD X43-0005-01 | xen/arch/x86/oprofile/nmi_int.c:43 | `passive_domain_msr_op_checks` omits `is_passive()` and VPMU state checks, letting Intel VMX HVM/PVH guests trigger passive-domain allocation and corrupt active vPMU state

- **Path from attacker to line:**
  1. Unprivileged Intel VMX HVM or PVH guest executes `RDMSR` with `ECX` in `0x18a..0x18d` (`MSR_P6_EVNTSEL(4..7)`).
  2. `vmx_vmexit_handler()` -> `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3554,3653`) -> `vmx_msr_read_intercept()` (`xen/arch/x86/hvm/vmx/vmx.c:3399-3411`). Because line 3400 matches only `MSR_P6_EVNTSEL(0)...MSR_P6_EVNTSEL(3)`, `MSR_P6_EVNTSEL(4..7)` fall into `default:` at `vmx.c:3409-3410`.
  3. `vmx.c:3410` calls `passive_domain_do_rdmsr(msr, msr_content)` (`xen/arch/x86/oprofile/nmi_int.c:59-68`).
  4. `nmi_int.c:63` calls `passive_domain_msr_op_checks(msr, &type, &index)` (`nmi_int.c:43-57`).
  5. At boot on Intel CPUs with architectural performance monitoring (`cpu_has_arch_perfmon`), `__initcall(nmi_init)` (`nmi_int.c:474`) -> `arch_perfmon_init()` (`nmi_int.c:378-387,456`) sets `model = &op_arch_perfmon_spec` and `arch_perfmon_setup_counters()` (`xen/arch/x86/oprofile/op_model_ppro.c:311`) sets `num_counters = min_t(u8, cpuid_eax(0xa).num_counters, OP_MAX_COUNTER)` (8 on modern Intel CPUs and with Qubes' default `smt=off`).
  6. `nmi_int.c:50` calls `ppro_is_arch_pmu_msr(msr, typep, indexp)` (`op_model_ppro.c:218-224`), which returns `1` for `msr` in `[0x186, 0x186 + num_counters)`.
  7. `nmi_int.c:53-55` sees `VPMU_PASSIVE_DOMAIN_ALLOCATED` unset and calls `model->allocated_msr(current)` -> `ppro_allocate_msr(current)` (`op_model_ppro.c:229-246`).

- **What the attacker controls and what goes wrong:**
  The guest controls `msr` (`ECX`) on `RDMSR`. `passive_domain_msr_op_checks()` never checks `is_passive(current->domain)` and never checks whether `vpmu` already owns an allocated vPMU context (`VPMU_CONTEXT_ALLOCATED` or `vpmu->context != NULL`):

  ```c
  // xen/arch/x86/oprofile/nmi_int.c:43-57
  static int passive_domain_msr_op_checks(unsigned int msr, int *typep, int *indexp)
  {
      struct vpmu_struct *vpmu = vcpu_vpmu(current);
      if ( model == NULL )
          return 0;
      if ( model->is_arch_pmu_msr == NULL )
          return 0;
      if ( !model->is_arch_pmu_msr(msr, typep, indexp) )
          return 0;

      if ( !vpmu_is_set(vpmu, VPMU_PASSIVE_DOMAIN_ALLOCATED) )
          if ( ! model->allocated_msr(current) )
              return 0;
      return 1;
  }
  ```

  `ppro_allocate_msr()` (`op_model_ppro.c:234-240`) then allocates `arch_msr_pair[num_counters]`, unconditionally overwrites `vpmu->context`, and calls `vpmu_clear(vpmu)` (which clears every flag in `vpmu->flags` except `VPMU_AVAILABLE`, `xen/arch/x86/include/asm/vpmu.h:85-89`) before setting `VPMU_PASSIVE_DOMAIN_ALLOCATED`.

  Consequences:
  - `(shown)` Under Qubes defaults (`CONFIG_XENOPROF=y`, `vpmu` off): any unprivileged Intel VMX HVM/PVH guest allocates a per-vCPU xenheap array (`num_counters * 16` bytes, up to 128 bytes/vCPU, freed on vCPU teardown in `passive_domain_destroy`) and receives `0` instead of `#GP` on `RDMSR(0x18a..0x18d)` even though xenoprof is inactive and the domain is not passive; this also activates the `vpmu->context` backing buffer used by `LEAD X43-0005-02`.
  - `(shown)` If `vpmu=1` is enabled (non-default; upstream marks vPMU "Supported, Not security supported" in `SUPPORT.md:847-851`): after the guest allocates a real vPMU context (`core2_vpmu_alloc_resource`, `vpmu_intel.c:436-485`) and triggers a save (`vpmu_save`, `vpmu.c:361`, storing `per_cpu(last_vcpu, pcpu) = v`), issuing `RDMSR(0x18a)` invokes `ppro_allocate_msr`, which overwrites `vpmu->context` (leaking `xen_pmu_intel_ctxt`) and clears `VPMU_CONTEXT_ALLOCATED`, `VPMU_CONTEXT_LOADED`, `VPMU_RUNNING`, and `VPMU_INITIALIZED`. On teardown, `vpmu_arch_destroy()` (`vpmu.c:505`) sees `VPMU_CONTEXT_ALLOCATED` unset and returns early, skipping `vpmu_clear_last` (`vpmu.c:515-518`) and `core2_vpmu_destroy()` (`vpmu.c:528`): this leaks `vpmu->priv_context`, leaks `pmu_hvm_refcount` (`PMU_OWNER_HVM`), leaves VMX MSR bitmap intercepts cleared (`core2_vpmu_unset_msr_bitmap` skipped), and leaves `per_cpu(last_vcpu, pcpu)` pointing to the freed `struct vcpu` (dereferenced in `cpu_callback()` on CPU offline at `vpmu.c:788-795`).
  - `(inferred)` Under `vpmu=1`, while the vCPU continues running with `VPMU_CONTEXT_ALLOCATED`/`VPMU_INITIALIZED` cleared but VMX MSR bitmap pass-through still cleared by `core2_vpmu_set_msr_bitmap()`, hardware PMU counters remain directly accessible to the guest across context switches because `vpmu_save`/`vpmu_load` no longer run for that vCPU.

- **Preconditions under Qubes defaults:**
  - Attacker: any HVM or PVH qube or HVM driver domain (kernel code able to execute `RDMSR`) on an Intel VMX host running Qubes 4.3 (`r43`, `CONFIG_XENOPROF=y`) whose CPU exposes `cpu_has_arch_perfmon` and `cpuid_eax(0xa).num_counters > 4` (standard on modern Intel CPUs, especially with Qubes' default `smt=off`).
  - XSM: off (`CONFIG_XSM` not set); this path bypasses XSM entirely.
  - Under default Qubes (`vpmu` off), impact is limited to minor per-vCPU xenheap allocation, missing `#GP` on `IA32_PERFEVTSEL4..7`, and enabling the speculative-read surface (`LEAD X43-0005-02`). Full context/refcount leak and `last_vcpu` use-after-free require non-default `vpmu=1` on the Xen command line.
  - Could not establish: whether any Qubes host or user configuration enables `vpmu=1` alongside `r43`.

- **Decisive observation for a lab test:**
  On an Intel Qubes 4.3 host with `num_counters > 4` and `CONFIG_XENOPROF=y`, an unprivileged HVM or PVH guest reading `MSR_P6_EVNTSEL(4)` (`0x18a`) observes `0` without `#GP` (whereas `MSR_P6_EVNTSEL(8)` returns `#GP`), confirming entry into `passive_domain_do_rdmsr()` and `ppro_allocate_msr()`. With `vpmu=1`, performing a vPMU MSR access followed by `RDMSR(0x18a)` clears `VPMU_CONTEXT_ALLOCATED` while keeping `VPMU_PASSIVE_DOMAIN_ALLOCATED` set, leaving `pmu_hvm_refcount` elevated and `per_cpu(last_vcpu, pcpu)` non-NULL after domain destruction.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, QubesOS/xen dev-qubes): `xen/arch/x86/oprofile/` was completely removed in commit `69e8aaf9cc` ("xen: Drop xenoprofile support", 2026-01-05). Prior `git log -L 43,79:xen/arch/x86/oprofile/nmi_int.c 69e8aaf9cc~1` shows `passive_domain_msr_op_checks` was split out in `523540cc9b` without ever adding an `is_passive()` or vPMU conflict check.
  - `xsa-history.tsv`: no XSA recorded on `nmi_int.c`; `xen/common/xenoprof.c` had XSA-146/151/152/313 (unrelated to `passive_domain_msr_op_checks`).
  - Tracker grep (`/srv/qubes-lab/tracker` and `EXP-U26`): **duplicate / already known** — `EXP-U26/finding-01/report.md` already observed this exact HVM/PVH `RDMSR(0x18a..0x18d)` -> `passive_domain_do_rdmsr` -> `ppro_allocate_msr` path live on `perf3bm` (and noted `vpmu->context` overwrite under `vpmu=1`, recommending `CONFIG_XENOPROF=n` in `qubes-vmm-xen` `release4.3`). Cross-chunk wave lane `XF43-0006` also recorded the callee half (`ppro_allocate_msr` in `op_model_ppro.c`).

- **Other tree (`r44`) comparison:**
  Absent from `r44`: Xen 4.22 (`r44`) deleted `xen/arch/x86/oprofile/` and `passive_domain_do_rdmsr` (`69e8aaf9cc`). Note that `r44`'s `xen/arch/x86/hvm/vmx/vmx.c:3509` still has `case MSR_P6_EVNTSEL(0)...MSR_P6_EVNTSEL(3):`, so `4..7` fall through to `default:` and `#GP` safely in `r44` because `passive_domain_do_rdmsr` is gone.

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/oprofile/nmi_int.c:passive_domain_msr_op_checks`: checked top hits `passive_domain_do_rdmsr` (`nmi_int.c:59`), `passive_domain_do_wrmsr` (`nmi_int.c:70`; architecturally unreachable because `vmx.c:3714-3715` catches `0..7` and `num_counters <= 8`), `core2_vpmu_msr_common_check` (`vpmu_intel.c:499`; gated by `vpmu_mode != XENPMU_MODE_OFF` and `VPMU_INITIALIZED`), `ppro_is_arch_pmu_msr` (`op_model_ppro.c:209`), `ppro_allocate_msr` (`op_model_ppro.c:229`; the callee performing the destructive overwrite and `vpmu_clear`), and `passive_domain_destroy` (`nmi_int.c:81`).
  - `xenidx.py query --tree r43 "MSR intercept allocates vpmu context without checking domain passive state or existing vpmu allocation"`: checked `core2_vpmu_alloc_resource` (`vpmu_intel.c:436`, checks `VPMU_CONTEXT_ALLOCATED` via caller `core2_vpmu_msr_common_check:506` and acquires `PMU_OWNER_HVM`), `amd_vpmu_do_wrmsr`/`rdmsr` (`vpmu_amd.c:340,396`, gated by `vpmu_mode`/`VPMU_INITIALIZED` and `svm.c` never calls `passive_domain_do_rdmsr/wrmsr`), and `pvpmu_init` (`vpmu.c:563`, checks `vpmu->vpmu_lock` and `vpmu_available`). No other passive-domain MSR hook exists.

- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_XENOPROF=y`: Qubes 4.3 default in `qubes-vmm-xen` `release4.3` `config:82` (`r43/xen/.config`); guest cannot change it.
  - `smt=off`: Qubes default appended to `GRUB_CMDLINE_XEN_DEFAULT` in `qubes-vmm-xen/xen.spec.in:779`; guest cannot change it (on Intel CPUs this yields 8 general-purpose PMU counters, guaranteeing `num_counters > 4`).
  - `vpmu`: defaults to `XENPMU_MODE_OFF` (`xen/arch/x86/cpu/vpmu.c:34`); Qubes does not pass `vpmu=` in `xen.spec.in` or `qubes-core-admin`; guest cannot change it (`do_xenpmu_op` returns `-EOPNOTSUPP` when `!opt_vpmu_enabled`).

- **Ratings:**
  - `defect: high` — missing `is_passive()` and VPMU conflict guards allow an unprivileged guest to invoke xenoprof's passive-domain allocator and clobber active `vpmu->context`/flags, causing memory/refcount leaks and a `last_vcpu` UAF when vPMU is active.
  - `trigger under Qubes defaults: low` — the `RDMSR(0x18a..0x18d)` allocation path triggers trivially on Intel Qubes 4.3 hosts, but with `vpmu` off by default the destructive UAF/leak consequence is unreachable (only minor bounded per-vCPU xenheap allocation and exposure of `LEAD X43-0005-02` occur under defaults).

---

## LEAD X43-0005-02 | xen/arch/x86/oprofile/nmi_int.c:66 | `passive_domain_do_rdmsr` forwards guest-MSR-derived `index` to `model->load_msr` without `array_index_nospec` or `evaluate_nospec`

- **Path from attacker to line:**
  1. Unprivileged Intel VMX HVM or PVH guest executes `RDMSR` on `MSR_P6_EVNTSEL(4)` (`0x18a`) to trigger `ppro_allocate_msr()` and initialize `vpmu->context` (`LEAD X43-0005-01`), then executes `RDMSR` with out-of-range MSR numbers that also hit `vmx_msr_read_intercept()` `default:` (`vmx.c:3409-3410`).
  2. `vmx.c:3410` -> `passive_domain_do_rdmsr(msr, msr_content)` (`xen/arch/x86/oprofile/nmi_int.c:59-68`).
  3. `nmi_int.c:63` calls `passive_domain_msr_op_checks(msr, &type, &index)` -> `ppro_is_arch_pmu_msr(msr, typep, indexp)` (`op_model_ppro.c:209-227`).
  4. `nmi_int.c:66` calls `model->load_msr(current, type, index, msr_content)` -> `ppro_load_msr()` (`op_model_ppro.c:258-271`), which dereferences `msrs[index].counter` or `msrs[index].control` (`vpmu->context` array of `struct arch_msr_pair`).

- **What the attacker controls and what goes wrong:**
  The guest controls the 32-bit `msr` (`ECX`). Neither `passive_domain_msr_op_checks()` (`nmi_int.c:43-57`) nor `passive_domain_do_rdmsr()` (`nmi_int.c:59-68`) nor `ppro_is_arch_pmu_msr()`/`ppro_load_msr()` applies `evaluate_nospec()` or `array_index_nospec()` before indexing `msrs[index]`:

  ```c
  // xen/arch/x86/oprofile/nmi_int.c:59-68
  int passive_domain_do_rdmsr(unsigned int msr, uint64_t *msr_content)
  {
      int type, index;

      if ( !passive_domain_msr_op_checks(msr, &type, &index))
          return 0;

      model->load_msr(current, type, index, msr_content);
      return 1;
  }
  ```

  Contrast with Xen's own guest-MSR array indexing in `xen/arch/x86/msr.c:288,602`, `xen/arch/x86/hvm/hvm.c:3620,3627,3637`, and `xen/arch/x86/hvm/viridian/synic.c:264`, all of which wrap MSR-derived offsets in `array_index_nospec()`/`array_access_nospec()`.
  - `(shown)` On branch misprediction of the range check in `ppro_is_arch_pmu_msr()` (`op_model_ppro.c:218-222`) and the boolean branch at `nmi_int.c:63`, `index` (signed `int`, `msr - 0x186`) is passed unsanitized to `ppro_load_msr()` (`op_model_ppro.c:268`), which speculatively reads `((struct arch_msr_pair *)vpmu->context)[index].control` at an attacker-chosen offset from the xenheap allocation.
  - `(inferred)` Combined with speculative execution side channels (Spectre v1), this provides a speculative out-of-bounds read gadget in Xen heap/directmap space reachable from any unprivileged HVM/PVH guest on Intel Qubes 4.3 hosts without `vpmu=1` or dom0 profiling (though practical exploitability depends on whether a usable transient disclosure transmitter exists downstream of `*msr_content` before architectural abort). Note that `passive_domain_do_wrmsr` (`nmi_int.c:70-79`) is the symmetric write path (`vmx.c:3714-3715` handles `0..7` architecturally, so it cannot train on an in-range WRMSR but shares the same unguarded `passive_domain_msr_op_checks` branch).

- **Preconditions under Qubes defaults:**
  - Attacker: any HVM or PVH qube or HVM driver domain on an Intel VMX host running Qubes 4.3 (`CONFIG_XENOPROF=y`) with `cpu_has_arch_perfmon` and `num_counters > 4` (Qubes default `smt=off` gives 8 counters on modern Intel CPUs).
  - XSM: off; bypassed by VMX MSR intercept.
  - Could not establish: whether downstream instructions on `*msr_content` in `vmx_msr_read_intercept` / `hvm_msr_read_intercept` form a practical speculative disclosure gadget on target Intel CPUs without lab microarchitectural testing.

- **Decisive observation for a lab test:**
  Confirming `RDMSR(0x18a)` allocates `vpmu->context` on an Intel Qubes 4.3 host (`CONFIG_XENOPROF=y`) and inspecting the compiled `xen-syms` disassembly of `passive_domain_do_rdmsr` / `ppro_is_arch_pmu_msr` / `ppro_load_msr` shows no `lfence` or `sbb`/masking (`array_index_nospec`) between the `msr_index` bounds comparison and the `msrs[index]` load.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`): removed in `69e8aaf9cc` ("xen: Drop xenoprofile support").
  - `xsa-history.tsv`: no XSA recorded on `nmi_int.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): cross-chunk wave lane `XF43-0006` recorded the callee half (`ppro_load_msr` / `ppro_save_msr` in `op_model_ppro.c`).

- **Other tree (`r44`) comparison:**
  Absent from `r44` (`xen/arch/x86/oprofile/` removed in `69e8aaf9cc`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/oprofile/nmi_int.c:passive_domain_do_rdmsr`: checked `passive_domain_do_wrmsr` (`nmi_int.c:70`, symmetric unhardened caller of `save_msr`), `core2_vpmu_do_rdmsr` (`vpmu_intel.c:690`, gated by `vpmu_mode`, does not index arrays by `msr`), `guest_rdmsr` (`msr.c:43`, uses `array_index_nospec` at line 288).
  - `xenidx.py query --tree r43 "guest RDMSR index subtracted from MSR base used to index array without array_index_nospec"`: checked `viridian_synic_rdmsr` (`synic.c:264`, uses `array_access_nospec`), `guest_rdmsr` (`msr.c:288`, uses `array_index_nospec`), `hvm_msr_read_intercept` (`hvm.c:3620,3627,3637`, uses `array_index_nospec`), `mca_rdmsr` (`mce.h:78`, no guest-indexed array), and `core2_vpmu_do_wrmsr` (`vpmu_intel.c:607`, checks `tmp < arch_pmc_cnt` without `array_index_nospec`, gated by non-default `vpmu=1`).

- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_XENOPROF=y`: Qubes 4.3 default (`qubes-vmm-xen` `release4.3` `config:82`); guest cannot change it.
  - `smt=off`: Qubes default (`qubes-vmm-xen/xen.spec.in:779`), exposing `num_counters = 8 > 4` on modern Intel CPUs; guest cannot change it.

- **Ratings:**
  - `defect: medium` — omits Xen's standard `array_index_nospec`/`evaluate_nospec` hardening on a guest-MSR-derived array index, though the architectural check prevents architectural OOB access and a separate disclosure transmitter is required for data leakage.
  - `trigger under Qubes defaults: high` — any Intel VMX HVM/PVH qube on Qubes 4.3 with `num_counters > 4` reaches `passive_domain_do_rdmsr` -> `ppro_load_msr` directly via `RDMSR` with no non-default flags (though removing `CONFIG_XENOPROF=y` eliminates the entire subsystem).

---

## Non-Security / Dom0-Only Defects Noted (Not Leads Under Threat Model)

- `xen/arch/x86/oprofile/backtrace.c:64,69` (`dump_guest_backtrace`): called from NMI context (`nmi_callback` -> `xenoprof_log_event` -> `xenoprof_backtrace`), yet invokes `raw_copy_from_guest()` -> `copy_from_user_hvm()` -> `hvm_copy_from_guest_linear()` -> `get_page_from_gfn()`, which acquires P2M locks that are unsafe in NMI context (self-deadlock hazard). Dom0-only: requires dom0 to start xenoprof with `backtrace_depth > 0`.
- `xen/arch/x86/oprofile/nmi_int.c:162` (`allocate_msrs`): iterates `for_each_online_cpu` without holding `cpu_maps` lock, racing with CPU hotplug if dom0 reserves counters.
- `xen/arch/x86/oprofile/nmi_int.c:297` (`nmi_cpu_stop`): calls `mdelay(5000)` inside an `on_each_cpu()` IPI callback when `APIC_LVTPC` is masked or not NMI mode (dom0-only).
- `xen/arch/x86/oprofile/op_model_athlon.c:49` (`CTRL_SET_EVENT`): shifts event bits 11:8 down (`(e >> 8) & 0xf`) and ORs them into bits 3:0 instead of shifting to bits 35:32 (dom0-only legacy AMD bug).
