# Findings for chunk X43-0112 (`xen/arch/x86/spec_ctrl.c:1474-2661`, tree `r43`)

## LEAD X43-0112-01 | xen/arch/x86/spec_ctrl.c:2280 | BSP cpu_info.xen_spec_ctrl omits SPEC_CTRL_BHI_DIS_S because init_shadow_spec_ctrl_state() runs before bhi_calculations()

- **Path:**
  1. Boot: `__start_xen()` (`xen/arch/x86/setup.c:1923`) -> `init_speculation_mitigations()` (`xen/arch/x86/spec_ctrl.c:1998`).
  2. `init_speculation_mitigations()` populates `IBRS`/`STIBP`/`SSBD`/`PSFD` in `default_xen_spec_ctrl` (`spec_ctrl.c:2137-2182`) and calls `init_shadow_spec_ctrl_state()` at `spec_ctrl.c:2280`, copying `default_xen_spec_ctrl` into CPU 0's `info->xen_spec_ctrl` (`xen/arch/x86/include/asm/spec_ctrl.h:102-107`).
  3. 266 lines later, `init_speculation_mitigations()` calls `bhi_calculations()` (`spec_ctrl.c:2546` -> `:1825-1892`), which sets `default_xen_spec_ctrl |= SPEC_CTRL_BHI_DIS_S` (`spec_ctrl.c:1843-1844`), disables software BHB clearing (`opt_bhb_seq = BHB_NONE`, `opt_bhb_entry_pv = 0`, `opt_bhb_entry_hvm = 0`, `spec_ctrl.c:1852-1873`), and allows lines `2576-2607` to patch out the entry safety `lfence` (`X86_SPEC_NO_LFENCE_ENTRY_{PV,INTR,VMX}`).
  4. `init_shadow_spec_ctrl_state()` is the sole write to `cpu_info->xen_spec_ctrl` in the hypervisor and is never called again for CPU 0: `setup.c:2056-2065` only writes `MSR_SPEC_CTRL` and `info->last_spec_ctrl` and copies `*bsp_info = *info` (preserving the stale `xen_spec_ctrl`); `acpi/power.c:296-300` only writes `MSR_SPEC_CTRL` and `ci->last_spec_ctrl` on S3 resume; `smpboot.c:332` runs only on APs (CPUs 1..N).
  5. Runtime on CPU 0: every HVM/PVH VMExit (`xen/arch/x86/hvm/vmx/entry.S:53-59`, `X86_FEATURE_SC_MSR_HVM`) and every PV entry, exception/interrupt, or IST entry (`xen/arch/x86/include/asm/spec_ctrl_asm.h:208,211,427`, `X86_FEATURE_SC_MSR_PV` / `SCF_ist_sc_msr`) loads `CPUINFO_xen_spec_ctrl` and writes it to `MSR_SPEC_CTRL`, clearing bit 10 (`SPEC_CTRL_BHI_DIS_S`) in hardware while Xen runs with no software BHB-clearing sequence.

- **What goes wrong:**
  ```c
  /* xen/arch/x86/spec_ctrl.c:2279-2280 (r43) */
  /* (Re)init BSP state now that default_scf has been calculated. */
  init_shadow_spec_ctrl_state();
  ...
  /* xen/arch/x86/spec_ctrl.c:2546 (r43) */
  bhi_calculations(); /* sets default_xen_spec_ctrl |= SPEC_CTRL_BHI_DIS_S at :1844 */
  ```
  CPU 0 (the BSP) permanently retains a stale `info->xen_spec_ctrl` without `SPEC_CTRL_BHI_DIS_S` (`1ULL << 10`), whereas APs (CPUs 1..N) call `init_shadow_spec_ctrl_state()` later in `smpboot.c:332` and receive `BHI_DIS_S`. Any untrusted HVM/PVH qube or PV stub domain scheduled on CPU 0 causes Xen's VMExit and PV/IST entry paths to write `MSR_SPEC_CTRL.BHI_DIS_S = 0` on every entry, while software BHB clearing is turned off (`BHB_NONE`) and `xl dmesg` prints `BHI_DIS_S+`. On hosts supporting `VMX_VIRT_SPEC_CTRL` (`xen/arch/x86/hvm/vmx/vmx.c:858-860`), forcing `SPEC_CTRL_BHI_DIS_S` via `SPEC_CTRL_MASK` for levelled guests also relies on host `MSR_SPEC_CTRL.BHI_DIS_S == 1` and therefore fails to enforce `BHI_DIS_S` on CPU 0. (As a secondary ordering effect, `spec_ctrl.c:2288-2290` also checks `default_xen_spec_ctrl` before `bhi_calculations()` runs.)

- **Preconditions (with Qubes defaults):**
  - Intel Family 6 CPU with `eIBRS` and `BHI_CTRL` (`CPUID.7.2:EDX[4]`) and without `BHI_NO` (12th-15th Gen Core Alder/Raptor/Meteor/Arrow/Lunar Lake; 4th-6th Gen Xeon Sapphire/Emerald/Granite Rapids).
  - Stock Qubes OS 4.3 defaults: `opt_msr_sc_pv = true`, `opt_msr_sc_hvm = true`, `opt_bhi_dis_s = -1` (auto), `opt_bhb_seq = BHB_DEFAULT` (auto), PVH/HVM AppVMs and PV64 stub domains, `CONFIG_XSM=n`. No non-default boot option is required.

- **Decisive lab observation:**
  - Boot stock Xen 4.19.6-9 on a host or nested VM exposing Intel `IBRSB`, `EIBRS`, and `BHI_CTRL` (without `BHI_NO`). `xl dmesg` reports `SPEC_CTRL: ... BHI_DIS_S+` and no `BHB-Seq`. After guest/dom0 entries occur on CPU 0, comparing `cpu_info->xen_spec_ctrl` (or `rdmsr(MSR_SPEC_CTRL)` inside Xen after VMExit/PV entry) between CPU 0 and CPU 1 shows bit 10 (`0x400`) is `0` on CPU 0 and `1` on CPU 1.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`init_shadow_spec_ctrl_state` at `spec_ctrl.c:2181`, `bhi_calculations()` at `:2449`). Introduced by XSA-456 commit `62a1106415c5` ("x86/spec-ctrl: Support BHI_DIS_S in order to mitigate BHI").
  - `xsa-history.tsv`: `XSA-456` (`d5887c0decbd(+19)`) touched `spec_ctrl.c`; this is an incomplete fix at the XSA-456 site.
  - Tracker (`/srv/qubes-lab/tracker`, `docs/submissions.md`) and `JUDGE-QUEUE`: zero matches.
  - Other tree (`r44`, Xen 4.22.0): identical bug (`spec_ctrl.c:2149` vs `:2413`), also reported in `r44` sibling lane `XF44-0343` as `LEAD X44-0343-01`.

- **Variants checked:**
  - `xenidx.py similar r43:xen/arch/x86/spec_ctrl.c:init_speculation_mitigations` (top 15), `similar r43:xen/arch/x86/spec_ctrl.c:bhi_calculations` (top 10), and `query --tree r43 "copy default_xen_spec_ctrl or default_scf into per-cpu cpu_info during boot"` (top 15): checked `init_shadow_spec_ctrl_state` (`spec_ctrl.h:102-116`), `smpboot.c:332` (runs after `init_speculation_mitigations`, safe for APs), `setup.c:2056-2065` (does not refresh `info->xen_spec_ctrl`), `acpi/power.c:294-300` (does not refresh `ci->xen_spec_ctrl`), and all writes to `default_scf` (last write is `ibpb_calculations` at `spec_ctrl.c:1213`, called at `:2271` before `:2280`, so `default_scf` is not stale).

- **Ratings:**
  - `defect: high` — Silently clears the sole active BHI mitigation (`BHI_DIS_S`, with software BHB clearing disabled) on CPU 0 on every VMExit and PV/IST entry while reporting `BHI_DIS_S+`.
  - `trigger under Qubes defaults: high` — Deterministic on CPU 0 under stock Qubes OS 4.3 defaults on all modern Intel `BHI_CTRL` hardware with no special command-line options.

---

## LEAD X43-0112-02 | xen/arch/x86/spec_ctrl.c:2511 | opt_verw_mmio forces SC_VERW_IDLE and suppresses TAA TSX disable under smt=off, leaving non-IOMMU guests with TSX enabled and no VERW

- **Path:**
  1. Boot: `__start_xen()` (`xen/arch/x86/setup.c:1923`) -> `init_speculation_mitigations()` (`xen/arch/x86/spec_ctrl.c:1998`).
  2. With Qubes built-in `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`xen/.config:105`), `parse_spec_ctrl()` sets `opt_unpriv_mmio = true` (`spec_ctrl.c:364-365`), so on any CPU enumerating `FB_CLEAR`, `init_speculation_mitigations()` sets `opt_verw_mmio = true` (`spec_ctrl.c:2409-2410`).
  3. On an Intel CPU enumerating `MDS_NO`, `TSX_CTRL`, and `FB_CLEAR` without `TAA_NO` and without `RTM_ALWAYS_ABORT`, `mds_calculations()` returns early on `cpu_has_mds_no` (`spec_ctrl.c:1383-1384`), leaving `cpu_has_useful_md_clear = false`, `opt_verw_pv = 0`, and `opt_verw_hvm = 0` (`spec_ctrl.c:2418-2431`).
  4. When BIOS Hyper-Threading is enabled (`hw_smt_enabled = true` from `check_smt_enabled()`, `spec_ctrl.c:691-729,2004`), lines `2446-2449` force `X86_FEATURE_SC_VERW_IDLE` solely because `opt_verw_mmio && hw_smt_enabled` is true.
  5. With Qubes GRUB default `smt=off` (`opt_smt = 0`) and default `opt_tsx = -1`, lines `2511-2517` evaluate `(hw_smt_enabled && opt_smt) || !boot_cpu_has(X86_FEATURE_SC_VERW_IDLE)` as `(true && 0) || !true` = `false`, skipping `opt_tsx = 0; tsx_init();`.
  6. Runtime: because earlier `tsx_init()` (`xen/arch/x86/tsx.c:254`) computed `rtm_disabled = !(opt_tsx & 1) = !(-1 & 1) = false`, `MSR_TSX_CTRL` keeps `RTM_DISABLE = 0` (TSX enabled for guests), while `spec_ctrl_init_domain()` (`spec_ctrl.c:1982-1983`) sets `SCF_verw = 0` on every non-IOMMU domain (`opt_verw_pv == 0 && opt_verw_hvm == 0 && !is_iommu_enabled(d)`).

- **What goes wrong:**
  ```c
  /* xen/arch/x86/spec_ctrl.c:2446-2449 (r43) */
  if ( ((cpu_has_useful_md_clear && (opt_verw_pv || opt_verw_hvm)) ||
        (cpu_has_verw_clear && !cpu_has_tsa_sq_no) ||
        opt_verw_mmio) && hw_smt_enabled )
      setup_force_cpu_cap(X86_FEATURE_SC_VERW_IDLE);
  ...
  /* xen/arch/x86/spec_ctrl.c:2511-2517 (r43) */
  if ( opt_tsx == -1 && cpu_has_bug_taa && cpu_has_tsx_ctrl &&
       ((hw_smt_enabled && opt_smt) ||
        !boot_cpu_has(X86_FEATURE_SC_VERW_IDLE)) )
  {
      opt_tsx = 0;
      tsx_init();
  }
  ```
  The XSA-305 TAA check uses `X86_FEATURE_SC_VERW_IDLE` as a proxy for global guest `VERW` scrubbing. XSA-404 (`8c24b70fedcb`) added `opt_verw_mmio` to the `X86_FEATURE_SC_VERW_IDLE` condition without updating line `2513`, even though `opt_verw_mmio` only sets `SCF_verw` for domains with `is_iommu_enabled(d)` (`spec_ctrl_init_domain:1983`), not for regular PVH/HVM AppVMs or PV stub domains. Under Qubes OS 4.3 defaults (`smt=off` + built-in `spec-ctrl=unpriv-mmio`), Xen leaves TSX active (`TSX+`) while omitting `VERW` on return to all non-IOMMU guests, leaving them unmitigated against TSX Asynchronous Abort (CVE-2019-11135 / XSA-305) across same-core context switches.

- **Preconditions (with Qubes defaults):**
  - Intel TAA-vulnerable CPU enumerating `MDS_NO`, `TSX_CTRL`, and `FB_CLEAR`, without `TAA_NO` and without `RTM_ALWAYS_ABORT` (e.g., Cascade Lake SP/W/X `06-55-06`/`07`, Cooper Lake `06-55-0b`, server/workstation Coffee Lake-R Xeon SKUs where client Feb 2022 TSX de-feature does not set `RTM_ALWAYS_ABORT`).
  - BIOS HT enabled (`hw_smt_enabled = true`, normal when relying on Qubes `smt=off`).
  - Stock Qubes OS 4.3 defaults: `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`xen/.config:105`), `smt=off` in GRUB/EFI cmdline (`xen.spec.in:769-779`), no explicit `tsx=` (`opt_tsx = -1`), no explicit `spec-ctrl=verw`, regular AppVMs created without `XEN_DOMCTL_CDF_iommu`.

- **Decisive lab observation:**
  - Boot stock Qubes Xen 4.19.6-9 (`smt=off`, built-in `spec-ctrl=unpriv-mmio`, no `tsx=`) on a matching hardware or emulated CPUID profile (`MDS_NO`, `TSX_CTRL`, `FB_CLEAR`, `RTM`, `!TAA_NO`, `!RTM_ALWAYS_ABORT`, 2 hardware threads per core). `xl dmesg` reports `TSX+` while `Support for HVM VMs:` and `Support for PV VMs:` omit `VERW`, and a non-IOMMU domain sees `RTM`/`HLE` active with `d->arch.scf & SCF_verw == 0`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`SC_VERW_IDLE` at `spec_ctrl.c:2350`, TAA check at `:2413-2419`).
  - `xsa-history.tsv`: `XSA-305` (`8c4330818f6e`) added the TAA check; `XSA-404` (`8c24b70fedcb`) added `opt_verw_mmio` to `X86_FEATURE_SC_VERW_IDLE` without updating the TAA check.
  - Tracker (`/srv/qubes-lab/tracker`, `docs/submissions.md`) and `JUDGE-QUEUE`: zero matches.
  - Other tree (`r44`, Xen 4.22.0): identical bug (`spec_ctrl.c:2311-2314`, `:2378-2384`), also reported in `r44` sibling lane `XF44-0343` as `LEAD X44-0343-02`.

- **Variants checked:**
  - `xenidx.py similar r43:xen/arch/x86/spec_ctrl.c:init_speculation_mitigations` (top 15) and `query --tree r43 "disable TSX or check SC_VERW_IDLE for TAA mitigation"` (top 15): checked `tsx_init()` (`xen/arch/x86/tsx.c:39-313`), `spec_ctrl_init_domain()` (`spec_ctrl.c:1978-1996`), and all `X86_FEATURE_SC_VERW_IDLE` consumers (`spec_ctrl.h:118-175`, `domain.c:81-107`, `acpi/cpu_idle.c`, `mwait-idle.c`). No other check misuses `X86_FEATURE_SC_VERW_IDLE` as a proxy for all-guest `VERW`. (Also checked Qubes patches `504`/`505`/`506` on AMD `cpu_has_verw_clear && !cpu_has_tsa_sq_no`: AMD CPUs never enumerate `cpu_has_tsx_ctrl`, so they cannot enter the TAA branch.)

- **Ratings:**
  - `defect: high` — Two security defaults (`smt=off` + `spec-ctrl=unpriv-mmio`) interact to defeat the XSA-305 (TAA) mitigation completely for non-IOMMU guests (`TSX+` and `SCF_verw == 0`).
  - `trigger under Qubes defaults: medium` — Deterministic under the exact Qubes OS 4.3 default command line, scoped to TAA-vulnerable Intel CPUs with `FB_CLEAR` and without `RTM_ALWAYS_ABORT` (primarily Cascade Lake / Cooper Lake / Xeon workstation SKUs) when BIOS HT is enabled.

---

## LEAD X43-0112-03 | xen/arch/x86/spec_ctrl.c:1688 | cpu_has_gds() omits Skylake client models 0x4e and 0x5e, skipping AVX disable and falsely synthesizing GDS_NO

- **Path:**
  1. Boot: `__start_xen()` (`xen/arch/x86/setup.c:1923`) -> `init_speculation_mitigations()` (`xen/arch/x86/spec_ctrl.c:2544`) -> `gds_calculations()` (`spec_ctrl.c:1712-1804`) -> `cpu_has_gds()` (`spec_ctrl.c:1654-1710`).
  2. On a native 6th Gen Intel Skylake Client CPU (Family 6, Model `0x4e` `INTEL_FAM6_SKYLAKE_L` or `0x5e` `INTEL_FAM6_SKYLAKE`), Intel moved these models to End of Servicing Updates (ESU) without issuing a `GDS_CTRL` microcode update, so `cpu_has_gds_no == false`, `cpu_has_gds_ctrl == false`, and `cpu_has_avx == true`.
  3. `cpu_has_gds()` switches on `boot_cpu_data.x86_model` (`spec_ctrl.c:1688-1709`), omitting `0x4e` and `0x5e`, and falls through to `default: return cpu_has_hypervisor;` -> `false`.
  4. `gds_calculations()` (`spec_ctrl.c:1782-1783`) executes `if ( !cpu_has_bug_gds || mitigated ) return setup_force_cpu_cap(X86_FEATURE_GDS_NO);`, skipping the fallback `setup_clear_cpu_cap(X86_FEATURE_AVX)` mitigation (`spec_ctrl.c:1796-1803`) and synthesizing `X86_FEATURE_GDS_NO` in host and guest CPU policies.
  5. Runtime: untrusted HVM/PVH/PV guests retain AVX2 `VGATHER` instructions on GDS-vulnerable hardware, and dom0/guest kernels observe `ARCH_CAPS_GDS_NO = 1` and report `"Not affected"`.

- **What goes wrong:**
  ```c
  /* xen/arch/x86/spec_ctrl.c:1682-1701 (r43) */
  /*
   * GDS affects the Core line from Skylake up to but not including Golden
   * Cove (Alder Lake, Sapphire Rapids).  Broadwell and older, and the Atom
   * line, and all hybrid parts are unaffected.
   */
  switch ( boot_cpu_data.x86_model )
  {
  case 0x55: /* Skylake/Cascade Lake/Cooper Lake SP */
  case 0x6a: /* Ice Lake SP */
  ...
  ```
  Both `0x4e` (`INTEL_FAM6_SKYLAKE_L`, Skylake M/U/Y) and `0x5e` (`INTEL_FAM6_SKYLAKE`, Skylake D/H/Xeon E3 v5) are omitted from `cpu_has_gds()` even though `retpoline_calculations()`, `l1tf_calculations()`, and `mds_calculations()` in `spec_ctrl.c` include both. Intel confirmed both models are vulnerable to GDS (CVE-2022-40982) in Linux commit `c9f4c45c8ec3` (`x86/speculation: Mark all Skylake CPUs as vulnerable to GDS`, Aug 2023, verified in `/srv/qubes-lab/repos/linux-next`), explaining they were dropped from Intel's consolidated table due to ESU. Because ESU Skylake client CPUs receive no `GDS_CTRL` microcode, omitting them from `cpu_has_gds()` skips Xen's intended AVX-disable fallback and actively advertises `GDS_NO` to dom0 and all guests.

- **Preconditions (with Qubes defaults):**
  - Native 6th Gen Intel Skylake Client CPU (Family 6, Model `0x4e` or `0x5e`) without `GDS_CTRL` microcode (standard for ESU Skylake client systems).
  - Stock Qubes OS 4.3 defaults: `opt_gds_mit = -1` (auto), AVX exposed to HVM/PVH/PV qubes.

- **Decisive lab observation:**
  - Boot stock Xen 4.19.6-9 on a bare-metal or emulated non-hypervisor CPUID profile with Intel Family 6 Model `0x4e` or `0x5e`, `AVX`/`AVX2` present, and `GDS_CTRL = 0`, `GDS_NO = 0`. `xl dmesg` omits `Mitigating GDS by disabling AVX`, leaves `AVX` enabled in host and guest CPUID, and advertises `GDS_NO` in `ARCH_CAPS` to dom0 and guests.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`cpu_has_gds()` at `spec_ctrl.c:1590`, missing `0x4e` and `0x5e`).
  - `xsa-history.tsv`: `XSA-435` (`56d690efd3ca`) introduced `cpu_has_gds()`; Linux fixed the same omission in `c9f4c45c8ec3`, never ported to Xen.
  - Tracker (`/srv/qubes-lab/tracker`, `docs/submissions.md`) and `JUDGE-QUEUE`: zero matches.
  - Other tree (`r44`, Xen 4.22.0): identical bug (`spec_ctrl.c:1559`), also reported in `r44` sibling lane `XF44-0343` as `LEAD X44-0343-03`.

- **Variants checked:**
  - `xenidx.py similar r43:xen/arch/x86/spec_ctrl.c:cpu_has_gds` (top 10) and cross-check of all 4 CPU model / microcode tables in chunk `X43-0112` against `linux-next` (`arch/x86/kernel/cpu/common.c:1297-1335` and `arch/x86/kernel/cpu/amd.c:386-426`):
    - `rfds_calculations()` (`spec_ctrl.c:1517-1540`): matches all 12 RFDS models in `linux-next`.
    - `tsa_sq_l1_calculations()` (`spec_ctrl.c:1597-1613`, Qubes patches `504`/`505`) and `tsa_fill_calculations()` (`spec_ctrl.c:1632-1652`, Qubes patch `506`): all 16 AMD Fam19 microcode entries and Zen5/Fam1A handling match `linux-next` and upstream Xen `85b6ec84e7`/`c8cb3beaa7`/`d44b131ce9`.
    - `its_calculations()` (`spec_ctrl.c:1951-1968`): matches all 11 ITS models in `linux-next`.

- **Ratings:**
  - `defect: medium` — Leaves unpatched Skylake client CPUs without the intended AVX-disable fallback mitigation for GDS (CVE-2022-40982 / XSA-435) and falsely advertises `GDS_NO` to guests.
  - `trigger under Qubes defaults: medium` — Deterministic under stock Qubes OS 4.3 defaults on 6th Gen Intel Skylake client systems (`0x4e`/`0x5e`) without `GDS_CTRL` microcode.

---

## Non-lead items checked (already tracked or non-defects in `r43`)

- **Qubes patches `0504`/`0505`/`0506` (XSA-525 TSA-SQ/L1/Fill):** `tsa_sq_l1_calculations()` (`spec_ctrl.c:1557-1625`), `tsa_fill_calculations()` (`:1632-1652`), and `init_speculation_mitigations()` (`:2394-2395`) are correctly backported in `r43` and match upstream Xen `85b6ec84e7`/`c8cb3beaa7`/`d44b131ce9` and `linux-next`.
- **`bhi_calculations()` default `BHB_SHORT` vs `BHB_LONG` (`spec_ctrl.c:1852-1855`):** Already tracked in tracker `UARCH-02`, `WORKAROUNDS` 15.2, and `XEN-CPU-SIDECHAN-EVAL-20261217-ver`.
- **`opt_eager_fpu` default on AMD/non-Fam6 Intel (`spec_ctrl.c:2276-2277`, `r43`-only):** Already tracked and verified in `QubesOS/qubes-issues#11369` and `XEN-CPU-SIDECHAN-EVAL-20261217-ver`.
- **`spec_ctrl_init_domain()` dom0 `SCF_entry_ibpb` exemption (`spec_ctrl.c:1985-1986`):** Already tracked in `UARCH-05`, `WORKAROUNDS` 15.1, and `XEN-CPU-SIDECHAN-EVAL-20261217-ver`.
- **Minor non-security admin-option quirks (not attacker-reachable, no memory-safety defect):**
  - `init_speculation_mitigations()` (`spec_ctrl.c:2026-2040`): on a CET-active host, an explicit admin `spec-ctrl=bti-thunk=retpoline` overrides line `:2027` (`thunk = THUNK_JMP`) at line `:2039` (`thunk = opt_thunk`). Under default `opt_thunk == THUNK_DEFAULT`, line `:2076` restores `THUNK_JMP`.
  - `init_speculation_mitigations()` (`spec_ctrl.c:2447`): `(cpu_has_verw_clear && !cpu_has_tsa_sq_no)` omits `&& (opt_verw_pv || opt_verw_hvm)`, so `spec-ctrl=no-verw` still sets `X86_FEATURE_SC_VERW_IDLE` on AMD SMT hosts (fails safe).
  - `init_speculation_mitigations()` (`spec_ctrl.c:2457-2459`): `opt_l1d_flush` clears `opt_verw_hvm` unconditionally; safe under Qubes (`CONFIG_SHADOW_PAGING=n`, so all HVM/PVH domains use HAP and `vmx_add_msr(MSR_FLUSH_CMD)` at `vmx/vmcs.c:1382-1384`).
