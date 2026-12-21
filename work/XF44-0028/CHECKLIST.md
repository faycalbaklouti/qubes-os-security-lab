# Bug-Class Checklist: X44-0028 (`xen/arch/x86/cpu/vpmu_intel.c:1-974`)

Scope note check (`scope.tsv`): `scope.tsv` marks `xen/arch/x86/cpu/vpmu_intel.c` as class `G` with the note "HVM/PVH emulation and VM exit handling ... nested virtualisation and vPMU are off by default". Checking against the code confirms that under Qubes OS defaults (Xen command line `GRUB_CMDLINE_XEN_DEFAULT="console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"` in `qubes-anaconda/qubesos.conf:56`, no `vpmu=` option), `opt_vpmu_enabled` stays `0`, `vpmu_mode` stays `XENPMU_MODE_OFF`, `vpmu_init()` (`xen/arch/x86/cpu/vpmu.c:821`) returns early without calling `core2_vpmu_init()`, `vpmu_ops` remains zeroed, and every entry point (`vpmu_do_msr`, `vpmu_lvtpc_update`, `vpmu_arch_initialise`, `do_xenpmu_op`, `vpmu_switch_from`, `vpmu_switch_to`, `vpmu_dump`, `vpmu_do_interrupt`) exits before reaching `vpmu_intel.c`. No guest (HVM, PVH, PV stub domain, or driver domain) can enable `vpmu` at runtime (`XENPMU_mode_set` and `XENPMU_feature_set` require `XSM_PRIV` and also return `-EOPNOTSUPP` when `!opt_vpmu_enabled`). Every defect below therefore requires non-default `vpmu=1` (or `vpmu=ipc` / `vpmu=arch` / `vpmu=bts`) on the Xen boot command line on an Intel Family 6 host.

## a. Sizes, counts, and indices from a guest
- Checked `is_core2_vpmu_msr()` (lines 160-206): validates guest `msr_index` against `[MSR_CORE_PERF_FIXED_CTR0, MSR_CORE_PERF_FIXED_CTR0 + fixed_pmc_cnt)`, `[MSR_P6_EVNTSEL(0), MSR_P6_EVNTSEL(arch_pmc_cnt))`, and masked `msr_index & MSR_PMC_ALIAS_MASK` against `[MSR_IA32_PERFCTR0, MSR_IA32_PERFCTR0 + arch_pmc_cnt)`. No signedness or off-by-one issue on the MSR ranges (`msr_index` is `u32`; `arch_pmc_cnt` and `fixed_pmc_cnt` are 8-bit and 5-bit CPUID values, bounded by the `PAGE_SIZE` check at lines 963-970).
- Checked `core2_vpmu_do_wrmsr()` (lines 604-605): `int tmp = msr - MSR_P6_EVNTSEL(0); if ( tmp >= 0 && tmp < arch_pmc_cnt )`. Safe because `msr` was already accepted by `is_core2_vpmu_msr()` and `arch_pmc_cnt <= 255`.
- Checked `core2_vpmu_alloc_resource()` (lines 452-470): `vpmu->context_size` is derived only from host CPUID counts (`fixed_pmc_cnt`, `arch_pmc_cnt`) already checked against `PAGE_SIZE` in `core2_vpmu_init()` (lines 963-970). Alignment passed to `_xzalloc()` is `sizeof(struct xen_pmu_intel_ctxt)` = 64 bytes (power of two).
- Checked `core2_vpmu_init()` (lines 937-955):
  - `FIXED_CTR_CTRL_ANYTHREAD_MASK` (`0x4`, `int`) is left-shifted by `FIXED_CTR_CTRL_BITS * i` at line 941; this truncates at 32 bits if `fixed_pmc_cnt > 8` (real Intel CPUs currently have 3-4 fixed counters).
  - `1ull << core2_get_bitwidth_fix_count()` (line 943) and `1ULL << arch_pmc_cnt` / `1ULL << fixed_pmc_cnt` (lines 944-948) have no width guard against `>= 64` (or `>= 32` for `arch_pmc_cnt` shifting into fixed-counter bits 32+), though bounded by real Intel CPUID values.
  - `global_ovf_ctrl_mask` (lines 946-954) clears bit 61 on every `version > 2` CPU even when bit 61 is reserved in `MSR_CORE_PERF_GLOBAL_OVF_CTRL`, and `core2_vpmu_init()` never computes an `arch_counters_mask` for `full_width_write` (lines 933-935, 316-322, 374-382).
- Leads produced: `LEAD X44-0028-03`, `LEAD X44-0028-05`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing site in `vpmu_intel.c`:
  - `core2_vpmu_do_wrmsr()` line 664: `xen_pmu_cntr_pair[tmp].control = msr_content;` where `tmp = msr - MSR_P6_EVNTSEL(0)` is guest-controlled and range-checked at line 605 (`if ( tmp >= 0 && tmp < arch_pmc_cnt )`) without `array_index_nospec()`. Note that this is a store (write) rather than a secret-bearing load fed into a cache gadget, and `msr` was already dispatched via a constant `switch` in `vmx.c:3820` / `pv/emul-priv-op.c:1195` covering only `0..7`.
  - All other array indices (`fixed_counters[i]`, `xen_pmu_cntr_pair[i]`, `cntr_pair[i]`) use host-bounded loop counters `0..fixed_pmc_cnt-1` or `0..arch_pmc_cnt-1` (`handle_pmc_quirk`, `core2_vpmu_set_msr_bitmap`, `core2_vpmu_unset_msr_bitmap`, `__core2_vpmu_save`, `__core2_vpmu_load`, `core2_vpmu_verify`, `core2_vpmu_dump`).
- Leads produced: none.

## c. Guest memory double-fetch, private copies, and guest handle access
- `vpmu_intel.c` makes no `copy_from_guest` / `copy_to_guest` / `__copy_*` calls; PV shared-memory exchange happens via the globally mapped guest page `vpmu->xenpmu_data`.
- Checked `core2_vpmu_load()` (lines 408-428): when `from_guest` is true, it copies `regs_sz` bytes from `v->arch.vpmu.xenpmu_data->pmu.c.intel + regs_off` into the hypervisor-private `vpmu->context + regs_off` *once* via `memcpy()` (lines 414-416) before running `core2_vpmu_verify(v)` (line 418) and `__core2_vpmu_load(v)` (line 432). The fixed/arch offset header fields (`fixed_counters`, `arch_counters`) are in the first `regs_off` (8) bytes of `vpmu->context` and are never overwritten from `xenpmu_data`, preventing guest-controlled pointer-offset corruption or shared-page TOCTOU on the register payload.
- Checked `core2_vpmu_save()` (lines 295-300) and `core2_vpmu_alloc_resource()` (lines 474-479): one-way writes from private `vpmu->context` to `vpmu->xenpmu_data`.
- Checked `core2_vpmu_verify()` (lines 342-399) and `__core2_vpmu_load()` (lines 305-340): while the private copy avoids TOCTOU, `core2_vpmu_verify()` fails to validate `xen_pmu_cntr_pair[i].counter` against architectural counter width before `__core2_vpmu_load()` writes it with unchecked `wrmsrl(MSR_IA32_A_PERFCTR0 + i, ...)` when `full_width_write` is true, and omits `XENPMU_FEATURE_IPC_ONLY` / `XENPMU_FEATURE_ARCH_ONLY` checks on `xen_pmu_cntr_pair[i].control`.
- Leads produced: `LEAD X44-0028-03`, `LEAD X44-0028-04`.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `vpmu->vpmu_lock` usage across `vpmu.c` and `vpmu_intel.c`:
  - `pvpmu_init()` (`vpmu.c:588-608`) and `vpmu_cleanup()` (`vpmu.c:540-546`) take `vpmu->vpmu_lock`, and `pvpmu_finish()` pauses remote vCPUs (`vpmu.c:624-625`) before calling `vpmu_cleanup()` -> `core2_vpmu_destroy()`.
  - `core2_vpmu_dump()` (lines 729-772, invoked from `vpmu_dump()` <- `arch_dump_vcpu_info()` <- dom0 keyhandler `'q'` `dump_domains()`) reads `vpmu->context`, checks `VPMU_CONTEXT_ALLOCATED`, and dereferences `core2_vpmu_cxt` without taking `vpmu->vpmu_lock` and without pausing `v`. Meanwhile a PV guest (such as a PV stub domain under `vpmu=1`) can concurrently execute `XENPMU_finish` -> `pvpmu_finish()` -> `vpmu_cleanup()` -> `core2_vpmu_destroy()`, which calls `xfree(vpmu->context)` at line 806 before clearing `vpmu->context = NULL` at line 807 and `VPMU_CONTEXT_ALLOCATED` at line 812 / `vpmu.c:532`. This is a use-after-free on `vpmu->context` during a concurrent `'q'` dump.
  - Checked `core2_vpmu_do_interrupt()` (lines 774-800): executes in hard IRQ context (`pmu_interrupt`, `apic.c:1326`) for an HVM guest whose `vpmu->context` is NULL until first PMU MSR access, and calls `__vmread(GUEST_IA32_DEBUGCTL)` while `current_vmcs` may be unloaded between `vpmu_switch_to()` (`domain.c:2235`) and `vmx_do_resume()` (`vmcs.c:1873`).
  - Checked `ds_warned` (line 819): non-atomic static bool read/written in `core2_vpmu_initialise()` without lock; only guards `printk` rate/dedup, benign.
- Leads produced: `LEAD X44-0028-06`, `LEAD X44-0028-07`.

## e. Reference counts
- Checked all functions in `vpmu_intel.c`: no page, domain, or grant reference counting is performed directly in `vpmu_intel.c` (shared page refcounting lives in `vpmu.c:pvpmu_init`/`vpmu_cleanup`).
- Checked `core2_vpmu_alloc_resource()` (lines 437-494) and `core2_vpmu_destroy()` (lines 802-813): `vpmu->context` and `vpmu->priv_context` are freed on OOM error path (`out_err`, lines 487-488) and in `core2_vpmu_destroy()` (lines 806-809). Note that `vmx_add_host_load_msr()` at line 445 is not rolled back if `vmx_add_guest_msr()` at line 448 or `_xzalloc()` at line 460 fails, but the VMX MSR area is freed at vCPU teardown and `vmx_add_msr()` is idempotent on retry (no memory leak).
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `core2_vpmu_load()` (lines 418-427): if `core2_vpmu_verify()` returns `-EINVAL`, lines 425-426 zero `vpmu->context + regs_off` and return the error, leaving any previously set `VPMU_RUNNING` flag and `*priv_context` untouched (note: `do_xenpmu_op(XENPMU_flush)` restores `VPMU_CACHED` so `vpmu_load()` skips loading while cached, and a subsequent successful `XENPMU_flush` overwrites both; if the guest instead does a `WRMSR`/`RDMSR`, `core2_vpmu_msr_common_check()` loads the zeroed context).
- Checked `core2_vpmu_initialise()` (lines 831-876): if `XENPMU_FEATURE_INTEL_BTS` is enabled and `core2_vpmu_alloc_resource(v)` fails at line 873 (OOM on PV `XENPMU_init`), `VPMU_CPU_HAS_DS` and `VPMU_CPU_HAS_BTS` set at lines 840/852 remain set in `vpmu->flags` even though `core2_vpmu_initialise()` returns `-EIO` (and `pvpmu_init()` in `vpmu.c:605-606` also fails to unmap `xenpmu_data` on `vpmu_arch_initialise()` error, though that is in `vpmu.c`).
- Checked `core2_vpmu_msr_common_check()` (lines 496-517) + `core2_vpmu_do_rdmsr()` (lines 688-726): on `core2_vpmu_msr_common_check()` returning 0 (e.g., unsupported PMC index or allocation failure), `core2_vpmu_do_rdmsr()` returns `0` without writing `*msr_content`.
- Checked `core2_vpmu_do_wrmsr()` (lines 528-575): `core2_vpmu_msr_common_check()` at line 528 runs *before* checking whether the write is valid (e.g. `MSR_IA32_DS_AREA` without `XENPMU_FEATURE_INTEL_BTS`), so an invalid WRMSR still loads PMU context and calls `core2_vpmu_set_msr_bitmap()`, which unconditionally clears the VMX read intercept for `MSR_IA32_DS_AREA` at line 229.
- Leads produced: `LEAD X44-0028-01`, `LEAD X44-0028-02`.

## g. Hypercall continuations and preemption
- Checked all loops in `vpmu_intel.c`: every loop iterates up to `arch_pmc_cnt` or `fixed_pmc_cnt` (hardware constants bounded by `PAGE_SIZE`, realistically `<= 8` and `<= 4`). No guest-controlled loop count, no hypercall continuation, and no unbounded work.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `ASSERT()` sites: lines 297 (`ASSERT(!has_vlapic(v->domain))`), 412 (`ASSERT(!has_vlapic(v->domain))`), 477 (`ASSERT(vpmu->xenpmu_data)`). All three match caller invariants (`vpmu.c:191`, `vpmu.c:648`, `vpmu.c:596`).
- Checked unchecked hardware instructions that trigger host `#GP` / `BUG()` panics in release builds:
  - `wrmsrl()` at line 322 (`__core2_vpmu_load`), line 332 (`__core2_vpmu_load`), line 543 (`core2_vpmu_do_wrmsr`), line 670 (`core2_vpmu_do_wrmsr`): Xen's `wrmsrl()` has no exception fixup table entry, so any `#GP` from writing reserved bits or non-canonical values panics the hypervisor. Reachable via `LEAD X44-0028-03` (unchecked `arch_counters[i].counter` upper bits with `full_width_write`) and `LEAD X44-0028-05` (bit 61 / reserved bits in `MSR_CORE_PERF_GLOBAL_OVF_CTRL`).
  - `rdmsrl()` at line 713 (`core2_vpmu_do_rdmsr`): unchecked `rdmsrl(msr, *msr_content)` for `MSR_IA32_DS_AREA` / `MSR_IA32_PEBS_ENABLE` without checking `VPMU_CPU_HAS_DS` or host MSR availability (`LEAD X44-0028-02`).
  - `__vmread(GUEST_IA32_DEBUGCTL, &msr_content)` at line 794 (`core2_vpmu_do_interrupt`): expands to `vmread()` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:323-336`), which executes `BUG()` if `CF==1 || ZF==1` (no active VMCS loaded on the pCPU), reachable if a PMU interrupt arrives after `vpmu_switch_to()` and before `vmx_do_resume()` reloads the VMCS (`LEAD X44-0028-06`).
  - Null pointer dereference of `vpmu->context` at line 787 (`core2_vpmu_do_interrupt`) when an HVM guest has `VPMU_INITIALIZED` set but has not yet lazily allocated `vpmu->context` (`LEAD X44-0028-06`).
- Leads produced: `LEAD X44-0028-02`, `LEAD X44-0028-03`, `LEAD X44-0028-05`, `LEAD X44-0028-06`.

## i. Uninitialized data copied/returned to a guest
- Checked `core2_vpmu_do_rdmsr()` (lines 688-726): when `core2_vpmu_msr_common_check()` returns `0` and `msr != MSR_IA32_MISC_ENABLE`, `core2_vpmu_do_rdmsr()` does not write `*msr_content` and returns `0` (success). For PV guests (`pv/emul-priv-op.c:1025` -> `x86_emulate.c:3869`) and emulated HVM RDMSR (`hvm/emulate.c:2419` -> `x86_emulate.c:3869`), the caller passes `&msr_val` where `uint64_t msr_val;` (`x86_emulate.c:1532`) is an uninitialized stack local, leaking 8 bytes of hypervisor stack memory into guest `RDX:RAX`.
- Checked `core2_vpmu_do_rdmsr()` (line 713) and `core2_vpmu_set_msr_bitmap()` (line 229): an HVM/PVH guest under `vpmu=1` without `bts` can read the host's hardware `MSR_IA32_DS_AREA` (either via trapped RDMSR at line 713 or directly after line 229 clears the read intercept).
- Checked `core2_vpmu_alloc_resource()` (line 460) and `core2_vpmu_save()` (line 298): `vpmu->context` is zero-allocated with `_xzalloc`, and `xen_pmu_intel_ctxt` has no struct padding holes between its fields (two `uint32_t` followed by seven `uint64_t` and `uint64_t` arrays), so `memcpy(..., regs_sz)` at line 298 does not leak padding bytes.
- Leads produced: `LEAD X44-0028-01`, `LEAD X44-0028-02`.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- `CONFIG_PV32` is disabled in Qubes (`xen/.config`: `# CONFIG_PV32 is not set`), and `vpmu_intel.c` has no compat translation paths (`CHECK_pmu_*` lives in `vpmu.c`).
- Checked PV vs HVM/PVH differences:
  - PV guests use `xenpmu_data` + `XENPMU_flush` -> `core2_vpmu_load(v, 1)` -> `core2_vpmu_verify()`, whereas HVM/PVH guests use VMX MSR intercepts -> `core2_vpmu_do_wrmsr()`. Because `core2_vpmu_verify()` was not updated alongside `core2_vpmu_do_wrmsr()` in commit `e3cce1799df2`, PV guests (e.g., a PV64 stub domain when `vpmu=ipc` or `vpmu=arch` is set) completely bypass the `XENPMU_FEATURE_IPC_ONLY` and `XENPMU_FEATURE_ARCH_ONLY` event filters (`LEAD X44-0028-04`).
  - PV guests can also trigger `MSR_P6_PERFCTR(4..7)` / `MSR_P6_EVNTSEL(4..7)` RDMSR in `pv/emul-priv-op.c:1012-1013` (which dispatches all 8 indices `0..7` to `vpmu_do_rdmsr()`), hitting `is_core2_vpmu_msr() == 0` when `arch_pmc_cnt < 8` (e.g., `arch_pmc_cnt == 4` on Skylake-through-IceLake with HT, or `arch_pmc_cnt < 8` on older Intel CPUs) and triggering `LEAD X44-0028-01`.
  - HVM/PVH guests defer `core2_vpmu_alloc_resource()` until the first PMU MSR access, whereas PV guests allocate eagerly in `core2_vpmu_initialise()` (line 873); this HVM-only lazy allocation creates the NULL `vpmu->context` dereference window in `core2_vpmu_do_interrupt()` (`LEAD X44-0028-06`).
  - Checked VMX vs non-VMX guards (`is_vmx_vcpu(v)` added in `cddbee85d0`): consistent across `__core2_vpmu_save`, `core2_vpmu_save`, `__core2_vpmu_load`, `core2_vpmu_verify`, `core2_vpmu_alloc_resource`, `core2_vpmu_msr_common_check`, `core2_vpmu_do_wrmsr`, `core2_vpmu_do_rdmsr`, `core2_vpmu_destroy`.
- Leads produced: `LEAD X44-0028-01`, `LEAD X44-0028-04`, `LEAD X44-0028-06`.

## k. XSM checks
- `vpmu_intel.c` contains no `xsm_*` calls; `xsm_pmu_op()` is enforced in `vpmu.c:651` (`xen/include/xsm/dummy.h:694-708`). Under Qubes defaults (`CONFIG_XSM` not set), `XENPMU_mode_set`, `XENPMU_mode_get`, `XENPMU_feature_set`, and `XENPMU_feature_get` require `XSM_PRIV` (dom0 only), while `XENPMU_init`, `XENPMU_finish`, `XENPMU_lvtpc_set`, and `XENPMU_flush` are allowed to any non-vlapic (PV) domain (including a PV64 stub domain) via `XSM_HOOK` when `opt_vpmu_enabled` is set. No privilege escalation beyond `xsm_pmu_op()` in `vpmu_intel.c`.
- Leads produced: none.

## l. Chunk XSA history (`XSA-269` and related vPMU XSAs)
- `xsa-history.tsv` lists `XSA-269` (`2a8a8e99feb9` + `ea0c08bc77fe`) for `vpmu_intel.c` (and `XSA-146`, `XSA-152`, `XSA-163` for `vpmu.c`).
- Checked the `XSA-269` fix (`2a8a8e99feb9`): `MSR_IA32_DEBUGCTLMSR` handling was fully removed from `vpmu_intel.c` and consolidated into `vmx.c:3728-3806`, and the `supported` out-parameter was dropped in `ea0c08bc77fe`. No residual `MSR_IA32_DEBUGCTLMSR` handling remains in `vpmu_intel.c` (only `core2_vpmu_do_interrupt()` reads `GUEST_IA32_DEBUGCTL` from the VMCS at line 794, which has its own missing-VMCS bug `LEAD X44-0028-06`).
- Checked for the *same class* of bug as `XSA-269` (incomplete reserved-bit / feature-gate validation on Intel PMU MSRs and divergent validation across paths): found directly in `vpmu_intel.c` in four places:
  1. `core2_vpmu_verify()` missing architectural counter bitwidth check when `full_width_write` is enabled (`LEAD X44-0028-03`).
  2. `core2_vpmu_verify()` missing `XENPMU_FEATURE_IPC_ONLY` / `XENPMU_FEATURE_ARCH_ONLY` event filtering that `core2_vpmu_do_wrmsr()` enforces (`LEAD X44-0028-04`).
  3. `core2_vpmu_init()` clearing reserved bit 61 in `global_ovf_ctrl_mask` for all PMU `version > 2` CPUs (`LEAD X44-0028-05`).
  4. `core2_vpmu_do_rdmsr()` and `core2_vpmu_set_msr_bitmap()` allowing `MSR_IA32_DS_AREA` / `MSR_IA32_PEBS_ENABLE` reads without checking `VPMU_CPU_HAS_DS` / `XENPMU_FEATURE_INTEL_BTS` (`LEAD X44-0028-02`).
- Checked `XSA-152` class (unratelimited guest-triggerable `printk`): `core2_vpmu_alloc_resource()` line 490 uses unratelimited `printk()` (not `gdprintk()`/`gprintk()`) on allocation failure (OOM or VMX MSR list `-ENOSPC`), and `core2_vpmu_initialise()` lines 858-865 use `printk()` gated by `ds_warned` (once per boot). Minor compared to the main defects, noted here for completeness.
- Leads produced: `LEAD X44-0028-02`, `LEAD X44-0028-03`, `LEAD X44-0028-04`, `LEAD X44-0028-05`, `LEAD X44-0028-06`.
