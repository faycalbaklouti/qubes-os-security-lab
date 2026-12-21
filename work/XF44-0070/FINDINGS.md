# Findings — X44-0070 (`r44`)

## LEAD X44-0070-01 | xen/arch/x86/include/asm/msr.h:149 | Per-CPU tsc_aux cache is never resynchronized across S3 resume, CPU hotplug, or boot

### Consequences
- (`shown`) After ACPI S3 suspend/resume (on BSP and every AP) or physical CPU offline/re-online, hardware `MSR_TSC_AUX` resets to `0` while `per_cpu(tsc_aux, cpu)` retains its pre-suspend/pre-offline non-zero value. When a vCPU whose `v->arch.msrs->tsc_aux` equals that stale cached value is next scheduled on that pCPU, `wrmsr_tsc_aux()` sees `*this_tsc_aux == val` and skips `wrmsrns(MSR_TSC_AUX, val)`, leaving hardware `MSR_TSC_AUX` at `0`.
- (`inferred`) Any PV, PVH, HVM, or dom0 vCPU whose `MSR_TSC_AUX` is non-zero (for example, Linux sets `MSR_TSC_AUX = (node << 12) | vcpu` on every vCPU >= 1 for vDSO `getcpu()`/`sched_getcpu()` via `RDTSCP`/`RDPID`) observes `0` instead of its configured `MSR_TSC_AUX` until another vCPU with a different `tsc_aux` runs on that pCPU.
- (`inferred`) On initial boot or kexec, if firmware or the prior kernel left a non-zero value in hardware `MSR_TSC_AUX`, `this_cpu(tsc_aux)` starts zero-initialized in BSS (`xen/arch/x86/msr.c:31`), so any vCPU with `v->arch.msrs->tsc_aux == 0` skips `wrmsrns(MSR_TSC_AUX, 0)` and observes the stale firmware/prior-kernel `MSR_TSC_AUX` via `RDTSCP` or `RDPID`.

### Entry Point and Call Chain
1. Guest writes a non-zero 32-bit `MSR_TSC_AUX` (or Linux sets `(node << 12) | cpu` during vCPU startup):
   - PV guest `WRMSR(0xc0000103)` -> `xen/arch/x86/pv/emul-priv-op.c:1062` (`write_msr`) -> `xen/arch/x86/msr.c:417` (`guest_wrmsr`) -> `xen/arch/x86/msr.c:624-633` (`case MSR_TSC_AUX:`) -> `xen/arch/x86/include/asm/msr.h:149` (`wrmsr_tsc_aux`).
   - HVM/PVH guest `WRMSR(0xc0000103)` -> `xen/arch/x86/hvm/vmx/vmx.c:3664` (`vmx_msr_write_intercept`) or `xen/arch/x86/hvm/svm/svm.c:1853` (`svm_msr_write_intercept`) -> `xen/arch/x86/hvm/hvm.c` (`hvm_msr_write_intercept`) -> `xen/arch/x86/msr.c:624-633` -> `wrmsr_tsc_aux()`.
   - Context switches also load `v->arch.msrs->tsc_aux` via `wrmsr_tsc_aux()`:
     - PV: `xen/arch/x86/domain.c:2025-2026` (`paravirt_ctxt_switch_to`)
     - VMX HVM/PVH: `xen/arch/x86/hvm/vmx/vmx.c:1163` (`vmx_ctxt_switch_to`) -> `xen/arch/x86/hvm/vmx/vmx.c:749-750` (`vmx_restore_guest_msrs`)
     - SVM HVM/PVH: `xen/arch/x86/hvm/svm/svm.c:915-916` (`svm_ctxt_switch_to`)
2. Host enters ACPI S3 suspend (`xen/arch/x86/acpi/power.c:172` `enter_state`):
   - `power.c:196` calls `disable_nonboot_cpus()` (APs switch to idle vCPU, which never calls `wrmsr_tsc_aux`, and go offline).
   - `power.c:237` calls `do_suspend_lowlevel()` (`xen/arch/x86/acpi/wakeup_prot.S:10-138`), which does not save/restore `MSR_TSC_AUX`.
   - On S3 resume, BSP runs `power.c:251-295` (resyncing `efer`, `last_spec_ctrl`, `pkrs`, and via `recheck_cpu_features(0)` -> `identify_cpu` -> `xstate_init`, `xcr0` and `xss`, but never `this_cpu(tsc_aux)`), then `power.c:308` calls `enable_nonboot_cpus()`.
   - Each AP resumes through `xen/arch/x86/smpboot.c:330-390` (`start_secondary`), which resyncs `efer` (`:334`), `pkrs` (`:355`), `last_spec_ctrl` (`:378`), and `xcr0`/`xss` (via `recheck_cpu_features`), but never resets `this_cpu(tsc_aux)` or writes `MSR_TSC_AUX`.
3. Next schedule-in of a vCPU whose `v->arch.msrs->tsc_aux == per_cpu(tsc_aux, cpu)` calls `wrmsr_tsc_aux(val)` (`xen/arch/x86/include/asm/msr.h:149-158`), which skips `wrmsrns(MSR_TSC_AUX, val)`.

### What Is Controlled and What Goes Wrong
Any guest with `RDTSCP` or `RDPID` in its CPUID policy (all guests by default on capable CPUs) controls the 32-bit value stored in `v->arch.msrs->tsc_aux` and thereby in `this_cpu(tsc_aux)` on whatever pCPU executes it.

`xen/arch/x86/include/asm/msr.h:146-158`:
```c
DECLARE_PER_CPU(uint32_t, tsc_aux);

/* Lazy update of MSR_TSC_AUX */
static inline void wrmsr_tsc_aux(uint32_t val)
{
    uint32_t *this_tsc_aux = &this_cpu(tsc_aux);

    if ( *this_tsc_aux != val )
    {
        wrmsrns(MSR_TSC_AUX, val);
        *this_tsc_aux = val;
    }
}
```

`xen/arch/x86/msr.c:31` defines `DEFINE_PER_CPU(uint32_t, tsc_aux);`, and no other code in `xen/arch/x86/` ever writes `this_cpu(tsc_aux)` or `MSR_TSC_AUX`. By contrast, Xen explicitly resynchronizes its other lazily cached per-CPU MSRs/XCRs on boot, AP startup, and S3 resume:
- `pkrs`: `wrpkrs_and_cache(0)` in `setup.c:2086`, `smpboot.c:355`, `acpi/power.c:292` (explicitly noting the need to make Xen's cache match hardware out of S3).
- `xcr0` / `xss`: `this_cpu(xcr0) = 0; set_xcr0(feature_mask);` and `this_cpu(xss) = ~0; set_msr_xss(0);` in `xstate.c:908-915` (invoked on BSP, APs, and S3 resume via `recheck_cpu_features` -> `identify_cpu` -> `xstate_init`).
- `efer`: `rdmsrl(MSR_EFER, this_cpu(efer))` in `setup.c:1168`, `smpboot.c:334`, and `write_efer(read_efer())` in `acpi/power.c:252`.
- `last_spec_ctrl`: set alongside `wrmsrl(MSR_SPEC_CTRL, default_xen_spec_ctrl)` in `setup.c:2233-2234`, `smpboot.c:377-378`, `acpi/power.c:278-279`.

Because `this_cpu(tsc_aux)` has no corresponding reset/sync on boot, AP startup, or S3 resume, the cache diverges from hardware `MSR_TSC_AUX` whenever CPU reset zeroes `MSR_TSC_AUX` (or firmware/kexec leaves it non-zero).

### Preconditions Under Qubes Defaults
- Host CPU supports `RDTSCP` or `RDPID` (`cpu_has_msr_tsc_aux`, `xen/arch/x86/include/asm/cpufeature.h:309`), which is true on all modern Intel/AMD Qubes hardware.
- Domain type: any PV, PVH, HVM qube, or dom0 (no special XSM or domain config required; XSM is off under Qubes defaults).
- Trigger precondition: host-initiated ACPI S3 suspend/resume or physical CPU offline/online (dom0-initiated; not triggerable by an untrusted guest alone), or firmware/kexec leaving hardware `MSR_TSC_AUX != 0` before Xen boots.
- Could not establish statically: whether any specific BIOS/UEFI firmware leaves `MSR_TSC_AUX != 0` at boot on target Qubes hardware; on S3/AP-reset, x86 architectural CPU reset sets `MSR_TSC_AUX` to `0`.

### Decisive Observation for a Lab Test
On a multi-vCPU Qubes OS / Xen system with `RDTSCP` or `RDPID` supported:
1. Pin or run a domain (dom0 or a PVH/HVM qube) vCPU on pCPU 1 and observe its non-zero `MSR_TSC_AUX` via `RDTSCP` / `RDPID` (e.g., Linux vCPU 1 has `MSR_TSC_AUX == 1`, or a user test sets a known value `V != 0`).
2. Perform an ACPI S3 suspend/resume (or offline and re-online pCPU 1 via `xen-hptool cpu-offline 1` / `cpu-online 1` on a tree where APs go through `start_secondary`).
3. Immediately run that same vCPU (or another vCPU configured with `v->arch.msrs->tsc_aux == V`) on pCPU 1 before any vCPU with a different `tsc_aux` runs on pCPU 1, and read `RDTSCP` (`ECX`) / `RDPID`:
   - Expected: `V`.
   - Observed with the bug: `0` (while `RDMSR(MSR_TSC_AUX)` still returns `V` from Xen's cached `v->arch.msrs->tsc_aux` at `msr.c:291`, directly showing the hardware/software mismatch).

### Duplicate Search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, `dev-qubes` / 4.23-unstable on `aws`):
  - `git log -L 149,158:xen/arch/x86/include/asm/msr.h` shows the last touch to `wrmsr_tsc_aux` was `389347a75f` ("x86/msr: Change wrmsr() to take a single parameter", introducing `wrmsrns`) following its creation in `cc0e45db27` ("x86/pv: Avoid leaking other guests' MSR_TSC_AUX values into PV context").
  - `git grep -n "tsc_aux" xen/arch/x86/` in newest upstream confirms `this_cpu(tsc_aux)` is still referenced only in `xen/arch/x86/msr.c:32` and `xen/arch/x86/include/asm/msr.h:146-158` with no reset on boot, AP startup, or S3 resume (note commit `b0597289eb` changed CPU hot-unplug to park offline CPUs instead of halting/resetting them, so S3 resume remains the primary reset trigger in 4.23-unstable).
- `xsa-history.tsv`: lists `XSA-67` and `XSA-293` for `msr.h` (both FS/GS base related), neither covering `wrmsr_tsc_aux`.
- Tracker grep (`/srv/qubes-lab/tracker/` on `aws`): `grep -rn "wrmsr_tsc_aux\|tsc_aux\|MSR_TSC_AUX"` returned only reference notes and earlier chunk ledgers (`XF44-0003`, `XF44-0035`, `advisory-471.txt` for CVE-2024-36349) — no report or advisory for stale `this_cpu(tsc_aux)` across S3/AP-reset/boot.

### Comparison with `r43`
- `r43` has the exact same bug: `/srv/lanes/xenwave/trees/r43/xen/arch/x86/include/asm/msr.h:279-291` defines `DECLARE_PER_CPU(uint32_t, tsc_aux);` and identical lazy `wrmsr_tsc_aux(uint32_t val)` (using `wrmsr(MSR_TSC_AUX, val, 0)` instead of `wrmsrns(MSR_TSC_AUX, val)`), and `grep -rn 'tsc_aux' /srv/lanes/xenwave/trees/r43/xen/arch/x86/` confirms no reset of `this_cpu(tsc_aux)` in `setup.c`, `smpboot.c`, or `acpi/power.c`.

### Variants Checked
- `xenidx.py similar r44:xen/arch/x86/include/asm/msr.h:wrmsr_tsc_aux -k 15`: top hits were `viridian_time_wrmsr`, `hvm_set_guest_tsc_msr`, `wrmsr`, `wrmsr_amd`, `viridian_time_rdmsr`, `wrmsrns`, `rdtsc`, `cstate_restore_tsc`, `wrmsr_safe`, `hvm_set_guest_tsc_adjust`, `vlapic_tdt_msr_set`, `resource_access`, `hvm_save_tsc_adjust`, `tsc_check_writability` — none maintain a lazy per-CPU hardware MSR cache like `wrmsr_tsc_aux`.
- `xenidx.py query --tree r44 "lazy per-CPU cached MSR write skipping wrmsr when cached value matches" -k 15`: returned MSR write handlers (`mtrr_wrmsr`, `vpmu_do_wrmsr`, `wrmsr`, `guest_wrmsr`, `svm_msr_write_intercept`, `write_msr`, `wrmsr_safe`, `vmce_*`, `l3_cdp_write_msr`, `vmx_msr_write_intercept`, `wrmsrns`, `viridian_synic_wrmsr`, `hvmemul_write_msr`).
- Direct code audit of all other lazy per-CPU MSR/XCR caches in `xen/arch/x86/`:
  - `this_cpu(pkrs)` (`include/asm/prot-key.h:63-79`): fixed via `wrpkrs_and_cache(0)` in `setup.c:2086`, `smpboot.c:355`, `acpi/power.c:292`.
  - `this_cpu(xcr0)` and `this_cpu(xss)` (`xstate.c:62-94`): fixed via explicit cache zap in `xstate.c:908-915` called during BSP, AP, and S3 resume `identify_cpu()`.
  - `this_cpu(efer)` (`include/asm/msr.h:135-144`): synced in `setup.c:1168`, `smpboot.c:334`, `acpi/power.c:252`.
  - `info->last_spec_ctrl` (`spec_ctrl.c:2507`): synced in `setup.c:2234`, `smpboot.c:378`, `acpi/power.c:279`.
  - `this_cpu(msr_misc_features)` (`cpu/common.c:112-150`, CPUID faulting): `init_intel()` (`cpu/intel.c:361`) calls `ctxt_switch_levelling(NULL)` -> `set_cpuid_faulting(false)` during `identify_cpu()` on AP/S3 resume, resyncing the CPUID-faulting bit (though `probe_cpuid_faulting()` is `__init`, so any other non-zero bits in `MSR_INTEL_MISC_FEATURES_ENABLES` would not be re-read after S3).

### Optional Features / Modes / Parameters and Qubes Defaults
- `RDTSCP` (`xen/include/public/arch-x86/cpufeatureset.h:151`, `/*A */`) and `RDPID` (`cpufeatureset.h:237`, `/*A */`): exposed by default to all PV, PVH, and HVM domains whenever supported by host hardware (plus `cpu_has_vmx_rdtscp` on VMX, `xen/arch/x86/cpu-policy.c:814`). Guest cannot enable them if absent from host policy, and cannot disable host `cpu_has_msr_tsc_aux`.
- ACPI S3 suspend/resume: enabled by default on Qubes OS laptops/desktops when hardware supports S3; initiated by dom0, not changeable by an unprivileged guest.

### Ratings
- `defect: medium` — Clear correctness bug in Xen's lazy per-CPU `MSR_TSC_AUX` cache: the exact cache-vs-hardware desync across S3/AP-reset/boot that Xen explicitly fixes for `MSR_PKRS`, `XCR0`, `MSR_IA32_XSS`, `MSR_EFER`, and `MSR_SPEC_CTRL` was missed for `this_cpu(tsc_aux)`, causing silent corruption of `RDTSCP`/`RDPID` values (returning `0` instead of the vCPU's `MSR_TSC_AUX`) in dom0 and guests after S3 resume.
- `trigger under Qubes defaults: low` — Under the Qubes threat model, an untrusted guest/stubdom/driver domain cannot trigger S3 suspend/resume or CPU hotplug on its own (those require dom0), and the post-S3 failure exposes hardware reset value `0` (not another domain's secret data). An attacker qube could only influence `per_cpu(tsc_aux)` passively before a user-initiated S3 suspend or read a stale firmware value on boot if BIOS left `MSR_TSC_AUX != 0`, so this is primarily a non-security functional bug rather than an attacker-driven breakout.
