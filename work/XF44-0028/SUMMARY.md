# Summary: XF44-0028 (`X44-0028` — `xen/arch/x86/cpu/vpmu_intel.c:1-974`)

## Scope and Reachability Check
- Chunk: `X44-0028` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue; class `G`, 974 lines, 21 functions).
- `scope.tsv` reachability note confirmed: under Qubes OS defaults (`qubes-anaconda/qubesos.conf:56` sets `GRUB_CMDLINE_XEN_DEFAULT="console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"` with no `vpmu=` option), `opt_vpmu_enabled == 0` and `vpmu_mode == XENPMU_MODE_OFF`, so `vpmu_init()` returns early before `core2_vpmu_init()` and every guest entry point exits before calling any function in `vpmu_intel.c`. No guest (HVM, PVH, PV64 stub domain, or driver domain) can enable `vpmu` at runtime. Furthermore, Xen `SUPPORT.md:869-881` classifies x86 vPMU as "Supported, Not security supported" (XSA-163).
- Every defect found therefore requires the non-default Xen boot parameter `vpmu=1` (or `vpmu=ipc` / `vpmu=arch` / `vpmu=bts`) on an Intel Family 6 host, so all 7 leads have `trigger under Qubes defaults: low`.

## Function Counts (`LEDGER.tsv`)
- Total functions: `21` (`ledger_check.py`: `OK X44-0028 rows=21`)
- `clean`: `0`
- `lead`: `8` (`core2_vpmu_set_msr_bitmap`, `__core2_vpmu_load`, `core2_vpmu_verify`, `core2_vpmu_do_wrmsr`, `core2_vpmu_do_rdmsr`, `core2_vpmu_dump`, `core2_vpmu_do_interrupt`, `core2_vpmu_init`)
- `unreachable`: `13` (`handle_pmc_quirk`, `core2_get_arch_pmc_count`, `core2_get_fixed_pmc_count`, `core2_get_bitwidth_fix_count`, `is_core2_vpmu_msr`, `core2_vpmu_unset_msr_bitmap`, `__core2_vpmu_save`, `core2_vpmu_save`, `core2_vpmu_load`, `core2_vpmu_alloc_resource`, `core2_vpmu_msr_common_check`, `core2_vpmu_destroy`, `core2_vpmu_initialise`)
- `not-built`: `0`

## Leads by Confidence (`defect` / `trigger under Qubes defaults`)

### High defect confidence (low trigger under Qubes defaults)
1. `LEAD X44-0028-01` (`xen/arch/x86/cpu/vpmu_intel.c:695`) — `defect: high`, `trigger under Qubes defaults: low`: `core2_vpmu_do_rdmsr()` returns `0` without writing `*msr_content` when `core2_vpmu_msr_common_check()` returns `0` (e.g., PV guest reading `MSR_P6_PERFCTR(4..7)` or `MSR_P6_EVNTSEL(4..7)` on CPUs with `arch_pmc_cnt < 8`, or emulated HVM RDMSR), leaking 8 bytes of uninitialized Xen stack (`msr_val` in `x86_emulate.c:1532`) into guest `RDX:RAX`.
2. `LEAD X44-0028-03` (`xen/arch/x86/cpu/vpmu_intel.c:322`) — `defect: high`, `trigger under Qubes defaults: low`: `core2_vpmu_verify()` never validates `xen_pmu_cntr_pair[i].counter` against the CPU's architectural counter bitwidth (`PMU_GENERAL_WIDTH_MASK` is defined at line 42 and unused), so `__core2_vpmu_load()` writes guest-controlled upper bits to `MSR_IA32_A_PERFCTR0 + i` via unchecked `wrmsrl()` on `full_width_write` Intel CPUs, causing a host `#GP` panic via PV `XENPMU_flush`.
3. `LEAD X44-0028-04` (`xen/arch/x86/cpu/vpmu_intel.c:374`) — `defect: high`, `trigger under Qubes defaults: low`: `core2_vpmu_verify()` omits the `XENPMU_FEATURE_IPC_ONLY` and `XENPMU_FEATURE_ARCH_ONLY` event allowlist enforced in `core2_vpmu_do_wrmsr()`, allowing a PV guest to load arbitrary model-specific `MSR_P6_EVNTSEL(i)` events via `xenpmu_data` + `XENPMU_flush`.
4. `LEAD X44-0028-05` (`xen/arch/x86/cpu/vpmu_intel.c:949`) — `defect: high`, `trigger under Qubes defaults: low`: `core2_vpmu_init()` clears bit 61 (and bits 63:62) in `global_ovf_ctrl_mask` for all PMU `version > 2` CPUs without checking whether those bits are writable on PMU v3/v4/v5 hardware, enabling any guest under `vpmu=1` to write reserved bit 61 to `MSR_CORE_PERF_GLOBAL_OVF_CTRL` via unchecked `wrmsrl()` (`vpmu_intel.c:543, 332`) and trigger a host `#GP` panic.

### Medium defect confidence (low trigger under Qubes defaults)
5. `LEAD X44-0028-02` (`xen/arch/x86/cpu/vpmu_intel.c:229`) — `defect: medium`, `trigger under Qubes defaults: low`: `core2_vpmu_set_msr_bitmap()` unconditionally clears the VMX read intercept for `MSR_IA32_DS_AREA` and `core2_vpmu_do_rdmsr()` executes unchecked `rdmsrl()` on `MSR_IA32_DS_AREA` / `MSR_IA32_PEBS_ENABLE` without checking `VPMU_CPU_HAS_DS` / `XENPMU_FEATURE_INTEL_BTS`, exposing raw host `IA32_DS_AREA` to HVM/PVH guests and risking host `#GP` if those MSRs are absent.
6. `LEAD X44-0028-06` (`xen/arch/x86/cpu/vpmu_intel.c:787`) — `defect: medium`, `trigger under Qubes defaults: low`: `core2_vpmu_do_interrupt()` dereferences `vpmu->context` at line 787 without checking `VPMU_CONTEXT_ALLOCATED` (NULL for HVM vCPUs before first PMU MSR access) and invokes `__vmread(GUEST_IA32_DEBUGCTL)` at line 794 without checking that a VMCS is loaded (`BUG()` panic if a PMU IRQ arrives between `vpmu_switch_to()` and `vmx_do_resume()`).
7. `LEAD X44-0028-07` (`xen/arch/x86/cpu/vpmu_intel.c:733`) — `defect: medium`, `trigger under Qubes defaults: low`: `core2_vpmu_dump()` dereferences `vpmu->context` without holding `vpmu->vpmu_lock`, racing with concurrent PV `XENPMU_finish` -> `core2_vpmu_destroy()` `xfree(vpmu->context)` (use-after-free during dom0 `xl debug-keys q`). Also noted an unguarded NULL dereference + lockless UAF variant in `amd_vpmu_dump()` (`vpmu_amd.c:433-434`).

## Model Record
- Source review, ledger auditing, bug-class checklist, duplicate/upstream checks, variant queries, and findings write-up: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0028--/2026-12-21T00-15-08-456Z_01a295f3-bca8-7f43-83ff-f36ef95d0b57.jsonl`.
- No fix code or user-facing submission prose was written (internal security analysis lane only).
