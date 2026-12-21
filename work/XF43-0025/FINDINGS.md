# X43-0025 Findings

## LEAD X43-0025-01 | xen/arch/x86/include/asm/msr.h:282 | Per-CPU tsc_aux cache is never resynchronized across S3 resume, CPU hotplug, or boot

### Consequences
- (`shown`) Across ACPI S3 suspend/resume (on BSP and every AP), hardware `MSR_TSC_AUX` resets to `0` while `per_cpu(tsc_aux, cpu)` retains its pre-suspend non-zero value because `xen/arch/x86/percpu.c:80` preserves per-CPU areas during `SYS_STATE_suspend` and neither `acpi/power.c:enter_state()` nor `smpboot.c:start_secondary()` resets `this_cpu(tsc_aux)` or writes `MSR_TSC_AUX`. When a vCPU whose `v->arch.msrs->tsc_aux` equals that stale cached value is scheduled onto that pCPU after resume, `wrmsr_tsc_aux()` sees `*this_tsc_aux == val` and skips `wrmsr(MSR_TSC_AUX, val, 0)`, leaving hardware `MSR_TSC_AUX` at `0`.
- (`inferred`) Any dom0, PV64, PVH, or HVM vCPU with a non-zero `v->arch.msrs->tsc_aux` (for example, Linux writes `(node << 12) | cpu` to `MSR_TSC_AUX` on every vCPU >= 1 for vDSO `getcpu()`/`sched_getcpu()` via `RDTSCP`/`RDPID`) observes `0` from `RDTSCP`/`RDPID` instead of its configured value until another vCPU with a different `tsc_aux` executes on that pCPU.
- (`shown`) On AMD/Hygon CPUs where `park_offline_cpus` is false by default (`xen/arch/x86/cpu/common.c:413-414`), physical CPU offline frees the per-CPU area (`xen/arch/x86/percpu.c:80-81`) and re-online allocates a zeroed per-CPU area (`percpu.c:36`, setting `per_cpu(tsc_aux, cpu) = 0`) without writing `MSR_TSC_AUX` in `start_secondary()`. (`inferred`) If hardware `MSR_TSC_AUX` survives INIT/SIPI without power-down, a subsequently scheduled vCPU with `v->arch.msrs->tsc_aux == 0` skips `wrmsr(MSR_TSC_AUX, 0, 0)` and observes the prior vCPU's non-zero `MSR_TSC_AUX` via `RDTSCP`/`RDPID`.
- (`inferred`) On cold boot, `DEFINE_PER_CPU(uint32_t, tsc_aux)` (`xen/arch/x86/msr.c:29`) starts zero-initialized in BSS; if firmware left hardware `MSR_TSC_AUX != 0`, any vCPU with `v->arch.msrs->tsc_aux == 0` skips `wrmsr(MSR_TSC_AUX, 0, 0)` and observes the stale firmware value via `RDTSCP`/`RDPID`.

### Path to the Defect
1. A guest or dom0 vCPU writes a non-zero 32-bit `MSR_TSC_AUX` (e.g., Linux setting per-vCPU ID at boot) or is scheduled onto a pCPU:
   - HVM/PVH `WRMSR(0xc0000103)` -> `xen/arch/x86/hvm/vmx/vmx.c:4542` (`vmx_vmexit_handler`) or `xen/arch/x86/hvm/svm/svm.c:2103` (`svm_do_msr_access`) -> `hvm_msr_write_intercept()` -> `xen/arch/x86/msr.c:552-561` (`guest_wrmsr`, `case MSR_TSC_AUX:`) -> `xen/arch/x86/include/asm/msr.h:282` (`wrmsr_tsc_aux`).
   - PV64 stubdom/dom0 `WRMSR(0xc0000103)` -> `xen/arch/x86/pv/emul-priv-op.c:1052` (`write_msr`) -> `xen/arch/x86/msr.c:552-561` (`guest_wrmsr`) -> `wrmsr_tsc_aux()`.
   - Context-switch-in on any pCPU loads `v->arch.msrs->tsc_aux` into both hardware and `this_cpu(tsc_aux)`:
     - VMX HVM/PVH: `xen/arch/x86/hvm/vmx/vmx.c:733-734` (`vmx_restore_guest_msrs`).
     - SVM HVM/PVH: `xen/arch/x86/hvm/svm/svm.c:951-952` (`svm_ctxt_switch_to`).
     - PV64: `xen/arch/x86/domain.c:1961-1962` (`paravirt_ctxt_switch_to`).
2. Host performs ACPI S3 suspend/resume (dom0 `XENPF_enter_acpi_sleep` -> `acpi_enter_state` -> `xen/arch/x86/acpi/power.c:193` `enter_state`):
   - `power.c:217` calls `disable_nonboot_cpus()`; APs switch to `idle_vcpu` (which never calls `wrmsr_tsc_aux`) and `xen/arch/x86/percpu.c:80` skips `free_percpu_area(cpu)` because `system_state == SYS_STATE_suspend`.
   - `power.c:257` calls `do_suspend_lowlevel()`, powering down all CPUs (hardware `MSR_TSC_AUX` resets to `0`).
   - On BSP resume, `power.c:272-315` resynchronizes `efer` (`:272`), `last_spec_ctrl` (`:298-299`), `pkrs` (`:312`), and `xcr0`/`xss` (via `recheck_cpu_features(0)` -> `identify_cpu` -> `xstate_init` at `xstate.c:881-887`), but never touches `this_cpu(tsc_aux)` or `MSR_TSC_AUX`.
   - `power.c:327` calls `enable_nonboot_cpus()`; each AP runs `xen/arch/x86/smpboot.c:316-390` (`start_secondary`), which resynchronizes `efer` (`:331`), `pkrs` (`:361`), `last_spec_ctrl` (`:383-384`), and `xcr0`/`xss`, but never resets `this_cpu(tsc_aux)` or writes `MSR_TSC_AUX`.
3. Next schedule-in of any vCPU whose `v->arch.msrs->tsc_aux` equals the stale `per_cpu(tsc_aux, cpu)` invokes `wrmsr_tsc_aux(val)` (`xen/arch/x86/include/asm/msr.h:282-291`), which skips `wrmsr(MSR_TSC_AUX, val, 0)`.

### Attacker Control and Faulty Code
Any HVM, PVH, or PV64 guest with `RDTSCP` or `RDPID` in its CPUID policy controls the 32-bit value written to `v->arch.msrs->tsc_aux` and therefore to `this_cpu(tsc_aux)` on whichever pCPU runs it (`xen/arch/x86/msr.c:552-561`).

`xen/arch/x86/include/asm/msr.h:279-291`:
```c
DECLARE_PER_CPU(uint32_t, tsc_aux);

/* Lazy update of MSR_TSC_AUX */
static inline void wrmsr_tsc_aux(uint32_t val)
{
    uint32_t *this_tsc_aux = &this_cpu(tsc_aux);

    if ( *this_tsc_aux != val )
    {
        wrmsr(MSR_TSC_AUX, val, 0);
        *this_tsc_aux = val;
    }
}
```

`xen/arch/x86/msr.c:29` defines `DEFINE_PER_CPU(uint32_t, tsc_aux);`, and no other code in `r43` initializes, clears, or writes `this_cpu(tsc_aux)` or `MSR_TSC_AUX`. Every other lazily cached per-CPU MSR in Xen is explicitly resynchronized on boot, AP startup, and S3 resume:
- `this_cpu(pkrs)`: `wrpkrs_and_cache(0)` in `setup.c:1921`, `smpboot.c:361`, and `acpi/power.c:312`.
- `info->last_spec_ctrl`: set alongside `wrmsrl(MSR_SPEC_CTRL, default_xen_spec_ctrl)` in `setup.c:2060-2061`, `smpboot.c:383-384`, and `acpi/power.c:298-299`.
- `this_cpu(xcr0)` and `this_cpu(xss)`: zapped (`this_cpu(xcr0) = 0`, `this_cpu(xss) = ~0`) before `set_xcr0`/`set_msr_xss` in `xstate_init()` (`xstate.c:881-887`), which runs from `identify_cpu()` on boot, AP startup, and S3 resume.
- `this_cpu(efer)`: read in `setup.c:1004` and `smpboot.c:331` and restored via `write_efer(read_efer())` in `acpi/power.c:272`.

Because `this_cpu(tsc_aux)` has no equivalent resynchronization, the per-CPU cache diverges from hardware `MSR_TSC_AUX` after S3 resume (and on non-parked CPU offline/online or non-zero firmware boot state).

### Preconditions Under Qubes Defaults
- Host CPU supports `RDTSCP` or `RDPID` (`cpu_has_msr_tsc_aux`, `xen/arch/x86/include/asm/cpufeature.h:242`), true on all modern Intel and AMD Qubes hardware.
- Applies to dom0, PVH/HVM qubes, and PV64 stub domains; XSM is off (dummy policy).
- Trigger precondition: host/dom0 performs ACPI S3 suspend/resume (common on Qubes laptops), or dom0 offlines and re-onlines a pCPU on AMD/Hygon (`park_offline_cpus == false`), or firmware leaves `MSR_TSC_AUX != 0` before Xen boots. An untrusted guest cannot trigger S3 suspend/resume or CPU hotplug by itself.
- Could not establish statically: whether specific AMD/Intel hardware preserves `MSR_TSC_AUX` across non-S3 INIT/SIPI on offline/online, or whether any target firmware leaves `MSR_TSC_AUX != 0` at cold boot. On S3 resume, full CPU power-down resets hardware `MSR_TSC_AUX` to `0`.

### Decisive Observation for a Lab Test
- Before S3 suspend, run a vCPU (dom0 or a PVH/HVM qube) on a specific pCPU (e.g., pCPU 1) with a known non-zero `MSR_TSC_AUX` value `V` (for instance Linux's default `V = 1` on vCPU 1) and verify that `RDTSCP` (`ECX`) / `RDPID` and `RDMSR(MSR_TSC_AUX)` both return `V`.
- Perform a host ACPI S3 suspend/resume cycle.
- Immediately schedule a vCPU whose `v->arch.msrs->tsc_aux == V` onto pCPU 1 before any vCPU with a different `tsc_aux` runs on pCPU 1, and compare `RDTSCP` (`ECX`) / `RDPID` against `RDMSR(MSR_TSC_AUX)`:
  - Expected: both return `V`.
  - Observed with the defect: `RDTSCP`/`RDPID` returns `0` (reset hardware value) while `RDMSR(MSR_TSC_AUX)` returns `V` (from Xen's cached `v->arch.msrs->tsc_aux` at `msr.c:219`).

### Duplicate Search
- Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `dev-qubes`):
  - `git log -L 148,158:xen/arch/x86/include/asm/msr.h` shows `wrmsr_tsc_aux` was introduced in `cc0e45db2779` ("x86/pv: Avoid leaking other guests' MSR_TSC_AUX values into PV context") and only modified in `389347a75fbd` ("x86/msr: Change wrmsr() to take a single parameter", switching `wrmsr` to `wrmsrns`).
  - `git grep -n "tsc_aux\|TSC_AUX" xen/arch/x86/` confirms `this_cpu(tsc_aux)` is still referenced only in `xen/arch/x86/msr.c:32` and `xen/arch/x86/include/asm/msr.h:146-158` with no reset on S3 resume, AP bringup, or boot. Still unfixed upstream.
- `xsa-history.tsv`: lists `XSA-67` (`4b46e7be783d`) and `XSA-293` (`eccc170053e4`) for `xen/arch/x86/include/asm/msr.h`; neither covers `wrmsr_tsc_aux`.
- Tracker (`/srv/qubes-lab/tracker`): **duplicate of existing r44 wave lead `X44-0070-01`** (`/srv/qubes-lab/tracker/work/XF44-0070/FINDINGS.md`, verified in `/srv/qubes-lab/tracker/work/XV-008/VERIFY.md`), which independently reported this same `wrmsr_tsc_aux` cache-desync defect on `r44`.

### Other Tree (`r44`) Comparison
- `r44` (`/srv/lanes/xenwave/trees/r44/xen/arch/x86/include/asm/msr.h:146-158`) has the identical `wrmsr_tsc_aux()` logic (only substituting `wrmsrns(MSR_TSC_AUX, val)` for `wrmsr(MSR_TSC_AUX, val, 0)`) and the same missing resynchronization in `acpi/power.c`, `smpboot.c`, and `setup.c`.

### Variants Checked
- Ran `xenidx.py similar r43:xen/arch/x86/include/asm/msr.h:wrmsr_tsc_aux -k 15`:
  - `viridian_time_wrmsr` (`hvm/viridian/time.c`), `hvm_set_guest_tsc_msr` (`hvm.c`), `rdtsc` (`msr.h`), `wrmsr_amd` (`cpu/amd.c`), `viridian_time_rdmsr`, `wrmsrl`, `wrmsr_safe`, `vlapic_tdt_msr_set`, `cstate_restore_tsc` (`time.c:1169`), `hvm_set_guest_tsc_adjust`, `hvm_save_tsc_adjust`, `resource_access`, `hvm_rdtsc_intercept`, `viridian_synic_wrmsr`: none use a lazy per-CPU hardware MSR cache.
- Ran `xenidx.py query --tree r43 "lazy per-CPU MSR cache write skipped when cached value matches" -k 15` and manually grepped all `DEFINE_PER_CPU` cached MSRs in `r43`:
  - `wrpkrs` / `this_cpu(pkrs)` (`asm/prot-key.h:67-83`): properly resynced via `wrpkrs_and_cache(0)` in `setup.c:1921`, `smpboot.c:361`, and `acpi/power.c:312`.
  - `set_msr_xss` / `this_cpu(xss)` (`xstate.c:80-90`): properly zapped in `xstate_init()` (`xstate.c:886-887`), which runs on BSP boot, AP startup, and BSP S3 resume (`recheck_cpu_features(0)`).
  - `info->last_spec_ctrl`: properly resynced in `setup.c:2061`, `smpboot.c:384`, and `acpi/power.c:299`.
  - `this_cpu(efer)` (`msr.h:265-275`): properly resynced in `setup.c:1004`, `smpboot.c:331`, and `acpi/power.c:272`.
  - `psr_ctxt_switch_to` / `this_cpu(psr_assoc)` (`psr.c:183,730-794`): `psr_assoc_init()` re-reads `MSR_IA32_PSR_ASSOC` on `CPU_STARTING` (APs), though PSR features (`psr=cmt`/`cat`/`mba`) are disabled by default under Qubes (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`).

### Optional Features / Modes / Parameters and Qubes Defaults
- **`RDTSCP` and `RDPID` CPUID features**: enabled by default for both PV and HVM (`/*A` in `xen/include/public/arch-x86/cpufeatureset.h:149,231`, subject to `cpu_has_vmx_rdtscp` on VMX at `xen/arch/x86/cpu-policy.c:820-821`) and passed through by `qubes-core-admin/templates/libvirt/xen.xml:24` (`<cpu mode='host-passthrough'>`). Guest cannot enable them if hidden, but can write `MSR_TSC_AUX` whenever exposed.
- **TSC timer mode**: `qubes-core-admin/templates/libvirt/xen.xml:107` sets `<timer name="tsc" mode="native"/>`, so HVM/PVH guests execute `RDTSCP` natively against hardware `MSR_TSC_AUX` without VM exit (PV guests always execute `RDTSCP`/`RDPID` natively). Guest cannot change this.
- **`park_offline_cpus`**: set to `opt_mce` (`true` by default) on Intel and non-AMD/Hygon CPUs (`xen/arch/x86/cpu/common.c:413-414`), and `false` by default on AMD/Hygon CPUs (`xen/arch/x86/smpboot.c:61`). Guest cannot change this.
- **ACPI S3 suspend/resume**: enabled by default on Qubes OS laptops and initiated only by dom0 (`XENPF_enter_acpi_sleep`). Guest cannot trigger it.

### Ratings
- `defect: medium` — Clear bug violating Xen's per-CPU MSR cache invariant (every other lazy per-CPU MSR cache in Xen is explicitly resynchronized on S3 resume, AP bringup, and boot), causing hardware `MSR_TSC_AUX` to silently stay at `0` after S3 resume whenever the next vCPU's `tsc_aux` matches the stale pre-suspend cache.
- `trigger under Qubes defaults: low` — An untrusted qube cannot trigger S3 suspend/resume or physical CPU hotplug on its own (both are dom0-only). After routine dom0 S3 resume, hardware resets `MSR_TSC_AUX` to `0` (functional corruption of guest/dom0 `RDTSCP`/`RDPID` CPU ID rather than a hypervisor memory corruption or cross-domain secret leak); the AMD non-parked CPU offline/online stale-leak case additionally requires dom0 CPU hotplug and hardware preserving `MSR_TSC_AUX` across INIT/SIPI.
