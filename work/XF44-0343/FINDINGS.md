# Findings for chunk X44-0343 (`xen/arch/x86/spec_ctrl.c:1451-2528`)

## LEAD X44-0343-01 | xen/arch/x86/spec_ctrl.c:2149 | BSP cpu_info.xen_spec_ctrl omits SPEC_CTRL_BHI_DIS_S because init_shadow_spec_ctrl_state() runs before bhi_calculations()

- **Path:**
  1. Boot: `__start_xen()` (`xen/arch/x86/setup.c:2088`) -> `init_speculation_mitigations()` (`xen/arch/x86/spec_ctrl.c:1871`).
  2. `init_speculation_mitigations()` computes `IBRS`/`STIBP`/`SSBD`/`PSFD` into `default_xen_spec_ctrl` (`spec_ctrl.c:2010-2055`) and calls `init_shadow_spec_ctrl_state(get_cpu_info())` at `spec_ctrl.c:2149`, copying `default_xen_spec_ctrl` into CPU 0's `info->xen_spec_ctrl` (`xen/arch/x86/include/asm/spec_ctrl.h:104`).
  3. 264 lines later, `init_speculation_mitigations()` calls `bhi_calculations()` (`spec_ctrl.c:2413` -> `:1694-1761`), which sets `default_xen_spec_ctrl |= SPEC_CTRL_BHI_DIS_S` (`spec_ctrl.c:1713`), disables software BHB clearing (`opt_bhb_seq = BHB_NONE`, `opt_bhb_entry_pv = 0`, `opt_bhb_entry_hvm = 0`, `spec_ctrl.c:1721-1742`), and causes lines `2444-2473` to patch out the entry safety `lfence` (`X86_SPEC_NO_LFENCE_ENTRY_{PV,INTR,VMX}`).
  4. `init_shadow_spec_ctrl_state()` is the only assignment to `cpu_info->xen_spec_ctrl` in Xen and is never called again for CPU 0 (`setup.c:2229-2238` writes `MSR_SPEC_CTRL` and `info->last_spec_ctrl` and copies `*bsp_info = *info`; `acpi/power.c:278` only writes `MSR_SPEC_CTRL` and `ci->last_spec_ctrl`; `smpboot.c:1078` only runs for APs).
  5. Runtime on CPU 0: every HVM/PVH VMExit (`xen/arch/x86/hvm/vmx/entry.S:50-56`, `X86_FEATURE_SC_MSR_HVM`) and every PV entry, interrupt, exception, or IST entry (`xen/arch/x86/include/asm/spec_ctrl_asm.h:208,211,427`, `X86_FEATURE_SC_MSR_PV` / `SCF_ist_sc_msr`) loads `CPUINFO_xen_spec_ctrl` and writes it to `MSR_SPEC_CTRL`, clearing `BHI_DIS_S` in hardware while Xen runs with no software BHB sequence.

- **What goes wrong:**
  ```c
  /* xen/arch/x86/spec_ctrl.c:2149 (r44) */
  init_shadow_spec_ctrl_state(get_cpu_info());
  ...
  /* xen/arch/x86/spec_ctrl.c:2413 (r44) */
  bhi_calculations(); /* sets default_xen_spec_ctrl |= SPEC_CTRL_BHI_DIS_S at :1713 */
  ```
  CPU 0 (BSP) permanently retains a stale `info->xen_spec_ctrl` without `SPEC_CTRL_BHI_DIS_S` (`1ULL << 10`), whereas APs (CPUs 1..N) initialize `info->xen_spec_ctrl` later in `smpboot.c:1078` with `BHI_DIS_S` set. Every untrusted HVM/PVH qube or PV stubdomain scheduled on CPU 0 therefore causes Xen to execute VMExit and PV entry handlers with `MSR_SPEC_CTRL.BHI_DIS_S = 0` and no software BHB clearing (`BHB_NONE`), bypassing the XSA-456 (CVE-2024-2201) Native-BHI mitigation on CPU 0 while `xl dmesg` reports `BHI_DIS_S+`. On hosts with `VMX_VIRT_SPEC_CTRL` (`xen/arch/x86/hvm/vmx/vmx.c:864-878`), `SPEC_CTRL_MASK = SPEC_CTRL_BHI_DIS_S` for levelled guests also depends on host `MSR_SPEC_CTRL.BHI_DIS_S` being 1 and therefore inherits 0 on CPU 0. (Line `2158` also tests `default_xen_spec_ctrl` before `bhi_calculations()` updates it.)

- **Preconditions (with Qubes defaults):**
  - Intel Family 6 CPU with `eIBRS` and `BHI_CTRL` (`CPUID.7.2:EDX[4]`) and without `BHI_NO` (12th–15th Gen Core Alder/Raptor/Meteor/Arrow/Lunar/Panther Lake; 4th–6th Gen Xeon Sapphire/Emerald/Granite Rapids).
  - Stock Qubes OS defaults: `opt_msr_sc_pv = true`, `opt_msr_sc_hvm = true`, `opt_bhi_dis_s = -1` (auto), `opt_bhb_seq = BHB_DEFAULT` (auto), PVH/HVM AppVMs and PV64 stubdomains, `CONFIG_XSM=n`. No non-default cmdline option is required.

- **Decisive lab observation:**
  - Boot stock Xen on a host or VM exposing Intel `IBRSB`, `EIBRS`, and `BHI_CTRL` (without `BHI_NO`). `xl dmesg` reports `SPEC_CTRL: ... BHI_DIS_S+` and no `BHB-Seq`. After dom0/guest entry on CPU 0, comparing `cpu_info->xen_spec_ctrl` (or `rdmsr(MSR_SPEC_CTRL)` inside Xen on entry/VMExit) between CPU 0 and CPU 1 shows bit 10 (`0x400`) is `0` on CPU 0 and `1` on CPU 1.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`init_shadow_spec_ctrl_state` at `spec_ctrl.c:2181`, `bhi_calculations()` at `:2449`). Introduced by XSA-456 commit `62a1106415c5` ("x86/spec-ctrl: Support BHI_DIS_S in order to mitigate BHI").
  - `xsa-history.tsv`: `XSA-456` (`d5887c0decbd(+19)`) touched `spec_ctrl.c`; this is an incomplete fix at the XSA-456 site.
  - Tracker (`/srv/qubes-lab/tracker`, `docs/submissions.md`) and `JUDGE-QUEUE`: zero matches.
  - Other tree (`r43`, Xen 4.19.6): identical bug (`init_shadow_spec_ctrl_state()` at `spec_ctrl.c:2280`, `bhi_calculations()` at `:2546`).

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/spec_ctrl.c:init_speculation_mitigations` and `bhi_calculations` (top 15 each), plus `xenidx.py query --tree r44 "copy default_xen_spec_ctrl or default_scf into per-cpu cpu_info during boot"` (top 15): checked `init_shadow_spec_ctrl_state` (`spec_ctrl.h:101-113`), `smpboot.c:1078` (runs after `init_speculation_mitigations`, safe for APs), `setup.c:2229-2238` (does not refresh `info->xen_spec_ctrl`), `acpi/power.c:274-280` (S3 resume does not refresh `ci->xen_spec_ctrl`), and all writes to `default_scf` (last write is `ibpb_calculations` at `spec_ctrl.c:2143`, before `:2149`, so `default_scf` is not stale).

- **Ratings:**
  - `defect: high` — Silently strips the sole active BHI mitigation (`BHI_DIS_S`, with software BHB clearing disabled) on CPU 0 for every VMExit and PV entry while reporting `BHI_DIS_S+`.
  - `trigger under Qubes defaults: high` — Fires deterministically on CPU 0 under stock Qubes OS 4.3 and 4.4 defaults on all modern Intel `BHI_CTRL` hardware with no special options.

---

## LEAD X44-0343-02 | xen/arch/x86/spec_ctrl.c:2378 | opt_verw_mmio forces SC_VERW_IDLE and suppresses TAA TSX disable under smt=off, leaving non-IOMMU guests with TSX enabled and no VERW

- **Path:**
  1. Boot: `__start_xen()` (`xen/arch/x86/setup.c:2088`) -> `init_speculation_mitigations()` (`xen/arch/x86/spec_ctrl.c:1871`).
  2. With Qubes built-in `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`xen/.config:105`), `opt_unpriv_mmio = true`, so on a CPU with `FB_CLEAR`, `opt_verw_mmio = true` (`spec_ctrl.c:2274-2275`).
  3. On an Intel CPU with `MDS_NO && !TAA_NO && TSX_CTRL && FB_CLEAR` (and without `RTM_ALWAYS_ABORT`), `mds_calculations()` returns early on `MDS_NO` (`spec_ctrl.c:1291`), leaving `cpu_has_useful_md_clear = false` and `opt_verw_pv = 0`, `opt_verw_hvm = 0` (`spec_ctrl.c:2283-2297`).
  4. With BIOS Hyper-Threading enabled (`hw_smt_enabled = true` via `check_smt_enabled()`, `spec_ctrl.c:685-723,1877`), line `2311-2314` forces `X86_FEATURE_SC_VERW_IDLE` solely because of `opt_verw_mmio && hw_smt_enabled`.
  5. With Qubes GRUB default `smt=off` (`opt_smt = 0`) and default `opt_tsx = -1`, line `2378-2384` evaluates `(hw_smt_enabled && opt_smt) || !boot_cpu_has(X86_FEATURE_SC_VERW_IDLE)` as `false || false`, skipping `opt_tsx = 0; tsx_init();`.
  6. Runtime: `MSR_TSX_CTRL` keeps `RTM_DISABLE = 0` (`tsx.c:258-264`, TSX enabled for guests), while `spec_ctrl_init_domain()` (`spec_ctrl.c:1851-1852`) sets `SCF_verw = 0` for every non-IOMMU domain (`opt_verw_pv == 0 && opt_verw_hvm == 0 && !is_iommu_enabled(d)`).

- **What goes wrong:**
  ```c
  /* xen/arch/x86/spec_ctrl.c:2311-2314 (r44) */
  if ( ((cpu_has_useful_md_clear && (opt_verw_pv || opt_verw_hvm)) ||
        (cpu_has_verw_clear && !cpu_has_tsa_sq_no) ||
        opt_verw_mmio) && hw_smt_enabled )
      setup_force_cpu_cap(X86_FEATURE_SC_VERW_IDLE);
  ...
  /* xen/arch/x86/spec_ctrl.c:2378-2384 (r44) */
  if ( opt_tsx == -1 && cpu_has_bug_taa && cpu_has_tsx_ctrl &&
       ((hw_smt_enabled && opt_smt) ||
        !boot_cpu_has(X86_FEATURE_SC_VERW_IDLE)) )
  {
      opt_tsx = 0;
      tsx_init();
  }
  ```
  The XSA-305 guard uses `X86_FEATURE_SC_VERW_IDLE` to infer that global guest `VERW` mitigation is enabled. When XSA-404 (`8c24b70fedcb`) added `opt_verw_mmio` to `X86_FEATURE_SC_VERW_IDLE`, it broke that assumption because `opt_verw_mmio` only enables `SCF_verw` for IOMMU-enabled domains (`spec_ctrl_init_domain:1852`), not for normal PVH/HVM AppVMs or PV stubdomains. Combining `smt=off` and `spec-ctrl=unpriv-mmio` (both Qubes defaults) causes Xen to leave TSX enabled while omitting `VERW` on return to all non-IOMMU guests, leaving them unmitigated against TSX Asynchronous Abort (CVE-2019-11135 / XSA-305) across same-core context switches.

- **Preconditions (with Qubes defaults):**
  - Intel TAA-vulnerable CPU enumerating `MDS_NO`, `TSX_CTRL`, `FB_CLEAR`, without `TAA_NO` and without `RTM_ALWAYS_ABORT` (e.g., Cascade Lake SP/W/X `06-55-06`/`07`, Cooper Lake `06-55-0b`, server/workstation Coffee Lake-R Xeon SKUs where Intel's client Feb 2022 TSX de-feature does not set `RTM_ALWAYS_ABORT`).
  - BIOS HT enabled (`hw_smt_enabled = true`, normal when relying on Qubes `smt=off`).
  - Qubes OS defaults: `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`xen/.config:105`), `smt=off` in GRUB cmdline, no explicit `tsx=` (`opt_tsx = -1`), no explicit `spec-ctrl=verw`, regular AppVMs created without `XEN_DOMCTL_CDF_iommu`.

- **Decisive lab observation:**
  - Boot stock Qubes Xen (`smt=off spec-ctrl=unpriv-mmio`, no `tsx=`) on a matching hardware/emulated CPU profile (`MDS_NO`, `TSX_CTRL`, `FB_CLEAR`, `RTM`, `!TAA_NO`, `!RTM_ALWAYS_ABORT`, 2 hardware threads per core). `xl dmesg` reports `TSX+` while `Support for HVM VMs:` and `Support for PV VMs:` omit `VERW`, and a non-IOMMU guest sees `RTM`/`HLE` active with `d->arch.scf & SCF_verw == 0`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`SC_VERW_IDLE` at `spec_ctrl.c:2348-2350`, TAA TSX check at `:2413-2419`).
  - `xsa-history.tsv`: `XSA-305` (`8c4330818f6e`) introduced the TAA check; `XSA-404` (`8c24b70fedcb`) added `opt_verw_mmio` to `SC_VERW_IDLE` without updating the TAA check.
  - Tracker (`/srv/qubes-lab/tracker`, `docs/submissions.md`) and `JUDGE-QUEUE`: zero matches.
  - Other tree (`r43`, Xen 4.19.6): identical bug (`spec_ctrl.c:2447-2449`, `:2511-2517`).

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/spec_ctrl.c:init_speculation_mitigations` and `xenidx.py query --tree r44 "disable TSX or check SC_VERW_IDLE for TAA mitigation"` (top 15 each): checked `tsx_init()` (`tsx.c:41-310`), `spec_ctrl_init_domain()` (`spec_ctrl.c:1847-1869`), and all `SC_VERW_IDLE` consumers (`spec_ctrl.h:115-172`, `domain.c:86-112`, `acpi/cpu_idle.c`, `mwait-idle.c`). No other check misuses `X86_FEATURE_SC_VERW_IDLE` as a proxy for all-guest `VERW`.

- **Ratings:**
  - `defect: high` — Two security options (`smt=off` + `spec-ctrl=unpriv-mmio`) interact to disable the XSA-305 (TAA) mitigation completely for non-IOMMU guests (`TSX+` and `SCF_verw == 0`).
  - `trigger under Qubes defaults: medium` — Exact Qubes default cmdline triggers it deterministically, scoped to TAA-vulnerable Intel CPUs that have `FB_CLEAR` without `RTM_ALWAYS_ABORT` (primarily Xeon/workstation SKUs such as Cascade Lake/Cooper Lake) and BIOS HT left on.

---

## LEAD X44-0343-03 | xen/arch/x86/spec_ctrl.c:1559 | cpu_has_gds() omits Skylake client models 0x4e and 0x5e, skipping AVX disable and falsely synthesizing GDS_NO

- **Path:**
  1. Boot: `__start_xen()` (`xen/arch/x86/setup.c:2088`) -> `init_speculation_mitigations()` (`xen/arch/x86/spec_ctrl.c:2411`) -> `gds_calculations()` (`spec_ctrl.c:1581-1673`) -> `cpu_has_gds()` (`spec_ctrl.c:1523-1579`).
  2. On a native 6th Gen Intel Skylake Client CPU (Family 6, Model `0x4e` `INTEL_SKYLAKE_L` or `0x5e` `INTEL_SKYLAKE`), Intel placed these models in End of Servicing Updates and does not provide a `GDS_CTRL` microcode update, so `cpu_has_gds_no == false`, `cpu_has_gds_ctrl == false`, and `cpu_has_avx == true`.
  3. `cpu_has_gds()` switches on `boot_cpu_data.model` (`spec_ctrl.c:1559-1578`), which omits `0x4e` and `0x5e`, falling through to `default: return cpu_has_hypervisor;` -> `false`.
  4. `gds_calculations()` (`spec_ctrl.c:1651-1652`) executes `if ( !cpu_has_bug_gds || mitigated ) return setup_force_cpu_cap(X86_FEATURE_GDS_NO);`, skipping the fallback `setup_clear_cpu_cap(X86_FEATURE_AVX)` mitigation (`spec_ctrl.c:1667-1672`) and synthesizing `GDS_NO` in the host and guest CPU policies.
  5. Runtime: untrusted HVM/PVH/PV guests retain AVX2 `VGATHER` instructions on GDS-vulnerable hardware, and guest/dom0 kernels see `ARCH_CAPS_GDS_NO = 1` and report `"Not affected"`.

- **What goes wrong:**
  ```c
  /* xen/arch/x86/spec_ctrl.c:1554-1571 (r44) */
  /*
   * GDS affects the Core line from Skylake up to but not including Golden
   * Cove (Alder Lake, Sapphire Rapids).  Broadwell and older, and the Atom
   * line, and all hybrid parts are unaffected.
   */
  switch ( boot_cpu_data.model )
  {
  case 0x55: /* Skylake/Cascade Lake/Cooper Lake SP */
  case 0x6a: /* Ice Lake SP */
  ...
  ```
  Both `0x4e` (Skylake M/U/Y) and `0x5e` (Skylake D/H/Xeon E3 v5) are missing from `cpu_has_gds()` (even though `retpoline_calculations()`, `l1tf_calculations()`, and `mds_calculations()` in the same file include both). Intel confirmed both models are vulnerable to GDS (CVE-2022-40982) in Linux commit `c9f4c45c8ec3` (`x86/speculation: Mark all Skylake CPUs as vulnerable to GDS`, Aug 2023), noting they were missed in initial GDS lists because Intel stopped listing ESU parts in its consolidated security table. Because ESU Skylake client CPUs also lack `GDS_CTRL` microcode, omitting them from `cpu_has_gds()` leaves them unmitigated (AVX2 `VGATHER` enabled) and actively hides the vulnerability by synthesizing `X86_FEATURE_GDS_NO` to dom0 and all guests.

- **Preconditions (with Qubes defaults):**
  - Native 6th Gen Intel Skylake Client CPU (Family 6, Model `0x4e` or `0x5e`) without `GDS_CTRL` microcode (standard for ESU Skylake client hardware).
  - Stock Qubes OS defaults: `opt_gds_mit = -1` (auto), AVX exposed to HVM/PVH/PV qubes.

- **Decisive lab observation:**
  - Boot stock Xen on a bare-metal or emulated non-hypervisor CPUID profile with Intel Family 6 Model `0x4e` or `0x5e`, `AVX`/`AVX2` present, and `GDS_CTRL = 0`, `GDS_NO = 0`. `xl dmesg` does not log `Mitigating GDS by disabling AVX`, leaves `AVX` enabled in host/guest CPUID, and advertises `GDS_NO` in `ARCH_CAPS` to dom0 and guests.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`cpu_has_gds()` at `spec_ctrl.c:1590`, missing `0x4e` and `0x5e`).
  - `xsa-history.tsv`: `XSA-435` (`56d690efd3ca`) introduced `cpu_has_gds()`; Linux fixed the same omission in `c9f4c45c8ec3` (Aug 2023), which was never ported to Xen.
  - Tracker (`/srv/qubes-lab/tracker`, `docs/submissions.md`) and `JUDGE-QUEUE`: zero matches.
  - Other tree (`r43`, Xen 4.19.6): identical bug (`spec_ctrl.c:1689`).

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/spec_ctrl.c:cpu_has_gds` (top 10) and comparison of all model tables in chunk `X44-0343` against `linux-next` `arch/x86/kernel/cpu/common.c` and `amd.c`:
    - `its_calculations()` (`spec_ctrl.c:1819-1837`): matches all 11 models in Linux `ITS` table.
    - `tsa_calculations()` (`spec_ctrl.c:1495-1511`): all 16 AMD Fam19 microcode entries match Linux `amd_tsa_microcode[]`; Zen5 Fam1A gap in `r44` is upstream-fixed XSA-525 (`85b6ec84e7`/`c8cb3beaa7`/`d44b131ce9`), already in `r43` and tracked in `EXP-U16-ver`.

- **Ratings:**
  - `defect: medium` — Leaves unpatched Skylake client CPUs without the intended AVX-disable fallback mitigation for GDS (CVE-2022-40982 / XSA-435) and falsely advertises `GDS_NO` to guests.
  - `trigger under Qubes defaults: medium` — Deterministic under stock Qubes OS 4.3 and 4.4 defaults on 6th Gen Intel Skylake client systems (`0x4e`/`0x5e`, common older laptops/desktops) without `GDS_CTRL` microcode.
