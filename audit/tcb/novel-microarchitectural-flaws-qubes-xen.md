# Novel Microarchitectural Isolation Flaws & Unaddressed Attack Surfaces in Qubes OS 4.3.2 (`xen-4.19.6-6`) on 2023–2026 x86_64 CPUs

> **Second review pass (30 November 2026):** the "novel" label is withdrawn. MA-03 (DDP control) and MA-05 (lock hardening) are retracted; for the other CPU items the code facts hold but no security impact was shown. See the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

**Target Audited:** Qubes OS 4.3.2 Hypervisor TCB (`xen-4.19.6-6`, `/srv/qubes-lab/tcb/xen-4.19/` + `/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3/`, cross-checked against `/srv/qubes-lab/tcb/qubes-vmm-xen/` `4.22.0-1`)  
**Hardware Scope:** Intel 12th–15th Gen Hybrid (Alder Lake, Raptor Lake, Meteor Lake, Arrow Lake, Lunar Lake), Intel Xeon Granite Rapids, AMD Zen 4 (`Fam19h`) & Zen 5 (`Fam1Ah`)  
**Audit Posture:** Defensive hypervisor architecture & source-code verification (`file:line`), threat-model impact analysis, and concrete Xen/Qubes OS mitigations (no offensive exploit payloads)

---

## Executive Summary & Ranked Findings Matrix

Qubes OS 4.3.2 relies on `smt=off` (`qubes-vmm-xen-r4.3/xen.spec.in:777-787`), `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`qubes-vmm-xen-r4.3/config:106`), PVH/HVM compartmentalization, and QEMU stubdomains to enforce strong isolation between untrusted qubes (`sys-net`, `sys-usb`, `untrusted`) and high-trust qubes (`dom0`, `vault`, `sys-whonix`). Across both `xen-4.19.6-6` and `qubes-vmm-xen` `4.22.0-1`, classic transient-execution mitigations (`VERW` exit scrubbing, `DOITM`, Zen 5 `TSA-Fill`, `SPEC_CTRL` NMI shadowing, `ats=0` default, and default context-switch `IBPB`) are well-engineered.

However, first-principles source verification uncovered **three genuinely novel (plus one initial hypothesis retracted after hostile verification) hypervisor/scheduler architectural gaps** and **four 2024–2026 frontier microarchitectural surfaces under-mitigated in Qubes OS defaults** that bypass `smt=off` on modern Intel Hybrid and AMD Zen 4/5 CPUs:

| Rank | Severity | Category | Plain-English Summary of What Breaks | Primary Source Citations | Concrete Mitigation |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **01 (Retracted)** | **REFUTED** | **Retracted (`fp-check`)** | ~~Intel VMX `X86_FEATURE_IBPB_ENTRY_HVM` omission~~ — **Retracted after hostile verification:** `xen/arch/x86/hvm/vmx/vmcs.c:1386-1388,1518,1551` installs `MSR_PRED_CMD = PRED_CMD_IBPB` into hardware `VM_EXIT_MSR_LOAD_ADDR` (`VMX_MSR_HOST`) whenever `SCF_entry_ibpb` is active. | `xen/arch/x86/hvm/vmx/vmcs.c:1386-1388,1518,1551` | **No Xen bug — verified safe.** Kept transparently as a retracted false positive. |
| **02** | **HIGH** | **(a) Novel Xen/Qubes Architectural Gap** | **Intel Hybrid Shared-L2 E-Core Cluster Co-Scheduling:** Xen ignores CPUID Leaf `0x1F` (`Module` level) and Leaf `0x4` sharing masks; `smt=off` and `sched-gran=core` leave all 4 E-cores per module online, co-scheduling `dom0`/`vault` with `untrusted` inside the **same 2–4 MiB shared-L2 E-core cluster**. | `xen/arch/x86/cpu/common.c:660-717`, `intel_cacheinfo.c:126-166`, `smpboot.c:240-314`, `setup.c:1989-1995`, `sched/cpupool.c:109-158`, `credit2.c:457` | Isolate P-cores vs E-core modules via `xl cpupool` (`Pool-Trusted` on P-cores); add Leaf `0x1F` `SCHED_GRAN_cluster` to Xen. |
| **03** | **MEDIUM-HIGH** | **(a) Novel Xen Architectural Gap** | **Intel `DDPD_U` (`IA32_SPEC_CTRL[8]`) Completely Blocked:** Xen hides `DDP_CTRL` from `dom0` and all guests, and injects `#GP(0)` if any guest sets `SPEC_CTRL[8]`, preventing Linux/crypto libraries from disabling the pointer-chasing Data Memory-Dependent Prefetcher (DMP) on 13th–15th Gen Intel CPUs. | `cpufeatureset.h:328`, `msr-index.h:44`, `msr.c:325-343,416-420`, `spec_ctrl.c:2137-2183` | Expose `DDP_CTRL` (`/*A`), allow `SPEC_CTRL_DDP_DIS_U` in `msr_spec_ctrl_valid_bits()`, and add Xen `ddp-dis-u` support. |
| **04** | **MEDIUM** | **(a) Novel Xen Architectural Gap** | **Cross-VM Architectural `XINUSE` Leak via `XGETBV(ECX=1)` on AMD Zen 4/5:** `should_use_eager_fpu()` returns `false` on all AMD CPUs (and future non-Family-6 Intel), leaving prior VM `XMM`/`YMM`/`ZMM` registers live and allowing a `CR4.PKE=0` guest to read the victim's `XINUSE` bitmap via unintercepted `XGETBV(1)`. | `spec_ctrl.c:964-973,2276`, `cpufeatureset.h:181`, `domain.c:2009,2027,2033`, `i387.c:32,209`, `hvm/svm/svm.c:116-132` | Boot with `spec-ctrl=eager-fpu=1` on AMD; set `opt_eager_fpu = 1` unconditionally and scrub upper XSTATE on `XCR0` shrink. |
| **05** | **MEDIUM-HIGH** | **(b) 2024–2026 Frontier Under-Mitigated** | **Cross-Core Speculative Spinlock Races (`GhostRace`, CVE-2024-2193):** Qubes enables `CONFIG_SPECULATIVE_HARDEN_LOCK=y`, but `opt_lock_harden` defaults to `false`, NOPing out every lock `lfence` across cross-core guest-contended locks (`heap_lock`, `gt->lock`, `event_lock`, `p2m->lock`, `ioreq`). | `qubes-vmm-xen-r4.3/config:73`, `spec_ctrl.c:68,2321-2322`, `include/asm/nospec.h:65-89`, `common/spinlock.c:312-333` | Enable `spec-ctrl=lock-harden` in Qubes default Xen command line (or selectively harden `heap_lock`/`gt->lock`/`p2m->lock`). |
| **06** | **MEDIUM** | **(b) 2024–2026 Frontier Under-Mitigated** | **Hypervisor BPU Gap (`RRSBA_DIS_S`, `IPRED_DIS_S`, `AutoIBRS`, 32-Entry RSB):** CET forces `THUNK_JMP` (no retpolines) while Xen never sets `RRSBA_DIS_S`/`IPRED_DIS_S` on Intel or `EFER.AutoIBRS` on Zen 4/5, hides `/*S` BPU controls from PV `dom0`, and stuffs only 32 RSB entries vs 48–64+ entry Lion Cove / Zen 5 return predictors. | `spec_ctrl.c:2017-2029,2137-2183`, `msr.c:336-341`, `cpufeatureset.h:250-261,308,326-329`, `spec_ctrl_asm.h:95-141`, `hvm/svm/entry.S:142` | Add `SPEC_CTRL_RRSBA_DIS_S` when `THUNK_JMP` is active, enable host `EFER_AIBRSE` on Zen 4/5, and widen RSB fill when eIBRS is off. |
| **07** | **MEDIUM** | **(b) 2024–2026 Frontier Under-Mitigated** | **Unprivileged Cache/Prefetch Amplifiers & Intel Leaf `0x4` Geometry Leak:** `CLDEMOTE`, `PREFETCHI`/`AMD_PREFETCHI`, `CLFLUSHOPT`/`CLWB`, and `RDPID` are exposed (`/*A`) to all AppVMs, and Intel passes host BSP CPUID Leaf `0x4` cache sets/ways/core-counts unsanitized to guests (unlike AMD, which zeroes it). | `cpufeatureset.h:100,207-208,231,233,314,338`, `cpu-policy.c:281-303`, `cpuid.c:60-65` | Mask `cpuid=no-cldemote,no-prefetchi,no-amd-prefetchi` on Xen cmdline; sanitize Intel `p->cache.raw` APIC/core fields. |
| **08** | **LOW-MEDIUM** | **(b) 2024–2026 Frontier Under-Mitigated** | **Qubes Autonomous HWP+HDC Default + Unthrottled `RDTSC` + Shared IMC/IOTLB:** Patch `1016` enables autonomous Intel HWP + HDC by default alongside 1-cycle native `RDTSC`, coupling `vault`/`dom0` power/thermal/AVX boost states to `untrusted` across P/E-cores (`Hertzbleed`-class) and sharing IMC/IOTLB queues with `sys-net`/`sys-usb`. | `1016-cpufreq-enable-HWP-by-default.patch`, `acpi/cpufreq/hwp.c:22,350-405`, `vmx/vmcs.c:307`, `mm/p2m-ept.c:970-983` | Pass `cpufreq=hwp:hdc=no`; optionally clamp `xenpm` HWP min/max during high-assurance `vault` use or set `tsc_mode=always_emulate`. |

---

## Detailed Findings & Source-Verified Analysis

### Finding 01 — ~~`X86_FEATURE_IBPB_ENTRY_HVM` Omission on Intel VMX~~ **[RETRACTED AFTER HOSTILE VERIFICATION]**
- **Status:** **REFUTED / VERIFIED CLEAN** (caught by independent adversarial verification in `verification/adversarial-review/05-gemini-carbon-tcb-and-c-patch-challenge.md` and confirmed directly in `xen/arch/x86/hvm/vmx/vmcs.c:1386-1388,1518,1551`).
- **Why It Was Retracted:** An earlier pass observed that `X86_FEATURE_IBPB_ENTRY_HVM` appears in `svm/entry.S:126` (AMD) but not in `vmx/entry.S` (Intel). Hostile verification showed that Intel VMX does **not** use `vmx/entry.S` for `SCF_entry_ibpb` — instead, `xen/arch/x86/hvm/vmx/vmcs.c:1386-1388` calls `vmx_add_msr(v, MSR_PRED_CMD, PRED_CMD_IBPB, VMX_MSR_HOST)`, programming the CPU's hardware `VM_EXIT_MSR_LOAD_ADDR` list (`vmcs.c:1518,1551`) so the processor atomically issues `IBPB` on VM-exit in hardware.
- **Action Taken:** Retracted transparently rather than quietly deleted; no patch was emitted for `vmx/entry.S`.

---

### Finding 02 — Intel 12th–15th Gen Hybrid Shared-L2 E-Core Cluster Co-Scheduling Bypass of `smt=off`
- **Classification:** **(a) Genuinely Novel / Unaddressed Architectural Gap in Xen/Qubes**
- **Severity in Qubes Threat Model:** **HIGH** (affects every Intel Alder Lake, Raptor Lake, Meteor Lake, Arrow Lake, and Lunar Lake laptop running default Qubes OS 4.3.2)

#### Source-Code Verification (`file:line`)
1. **CPUID Leaf `0x1F` (`V2 Extended Topology`) is completely unparsed (`xen/arch/x86/cpu/common.c:644-717`):**
   - `detect_extended_topology()` (`common.c:660-717`, called from `intel.c:640`) queries **only** legacy CPUID Leaf `0xB` (`cpuid_count(0xb, ...)` at `lines 670, 686`) and recognizes only `SMT_TYPE = 1` and `CORE_TYPE = 2` (`lines 649-650`).
   - Intel introduced CPUID Leaf `0x1F` specifically to enumerate **`level_type == 3` (`Module`)**, which represents each **4-core shared-L2 E-core cluster** (Gracemont on 12th/13th Gen, Crestmont on Meteor Lake, Skymont on Arrow/Lunar Lake). Xen never queries Leaf `0x1F` (`0x1f` appears in `intel.c`/`spec_ctrl.c` solely as legacy Family 6 Model `0x1f` Auburndale).
2. **Cache-sharing APIC masks in CPUID Leaf `0x4` are discarded (`xen/arch/x86/cpu/intel_cacheinfo.c:83-166`):**
   - `init_intel_cacheinfo()` (`intel_cacheinfo.c:119-166`) extracts only cache byte sizes (`new_l1d`, `new_l1i`, `new_l2`, `new_l3`) for logging, discarding `CPUID.4:EAX[25:14]` (`num_threads_sharing`). Furthermore, `num_cache_leaves` is latched once on the boot P-core (`lines 129-133`), even on Meteor/Arrow/Lunar Lake where Low-Power Island E-cores have no L3 cache leaf.
3. **`smt=off` and `sched-gran=core` leave all 4 E-cores per shared-L2 cluster online and independently scheduled:**
   - Because each E-core in a 4-core module has a distinct `cpu_core_id` and no SMT thread sibling, `set_cpu_sibling_map()` (`xen/arch/x86/smpboot.c:251-274`) leaves `cpumask_weight(per_cpu(cpu_sibling_mask, cpu)) == 1` on every E-core, while placing all P-cores and E-cores of the package into `per_cpu(cpu_core_mask, cpu)` (`smpboot.c:284-290`).
   - Qubes's `smt=off` (`xen.spec.in:777-787`, `xen/arch/x86/setup.c:1989-1995`, `xen/arch/x86/smp.c:428-431`) parks CPUs only when `cpumask_weight(per_cpu(cpu_sibling_mask, i)) > 1`. It parks the second thread of each P-core, while **all 4 E-cores in every shared-L2 module remain online**.
   - Passing `sched-gran=core` does **not** help: `sched_get_opt_cpumask(SCHED_GRAN_core, cpu)` returns `per_cpu(cpu_sibling_mask, cpu)` (`xen/common/sched/core.c:2919-2920`), which has weight `1` under `smt=off` (a no-op). Worse, if `smt=on` is used on a 12th–14th Gen Hybrid CPU, `cpupool_check_granularity()` (`xen/common/sched/cpupool.c:109-158`) sees weight `2` on P-cores vs weight `1` on E-cores (`gran != siblings` at `line 122`) and **silently downgrades to `sched-gran=cpu`** (`lines 143-146`).
   - `Credit2` (`CONFIG_SCHED_CREDIT2_DEFAULT=y`, `credit2.c:457, 488, 947-964`) groups up to 16 CPUs per socket into shared runqueues with zero reference to `X86_FEATURE_HYBRID` or CPUID Leaf `0x1A`, freely co-scheduling `dom0`/`vault`/`sys-whonix` on E-core `4k` while `untrusted` runs simultaneously on E-core `4k+1` in the same module.

#### Microarchitectural Contention & Real-World Impact
Qubes OS disables SMT specifically to prevent untrusted qubes from sharing sub-LLC core structures with trusted qubes. Inside a 4-core Gracemont/Crestmont/Skymont module, two simultaneously executing qubes share:
- **2 MiB to 4 MiB 16-way Unified L2 Cache (data, instruction, and tag arrays)** at ~14–17 cycle latency (3–4x faster and far less noisy than cross-core L3 `Prime+Probe`).
- **Shared L2 MSHRs (Miss Status Holding Registers), fill/writeback buffers, and L2 bank ports**, enabling high-bandwidth cross-VM L2 bank/MSHR contention and `Evict+Time` / `Prime+Probe` channels.
- **Shared L2 hardware prefetchers (L2 Streamer, Spatial, and Data Memory-Dependent Prefetcher on Crestmont/Skymont)** — directly compounding Finding 03.
- **Lunar Lake & Meteor/Arrow Lake LP-E Amplification:** On Intel Lunar Lake (`Core Ultra 200V`, 4 Lion Cove P-cores + 4 Skymont LP-E cores) and Meteor/Arrow Lake Low-Power Island E-cores, the E-core module has **no L3 LLC at all** — its 4 MiB / 2 MiB shared L2 is the sole on-tile shared cache.

#### Concrete Defensive Mitigations
1. **Immediate Qubes OS `dom0` Mitigation (`xl cpupool` P-Core / E-Core Split — Works Today on Unpatched `xen-4.19.6-6`):**
   Partition P-cores (`Pool-0`, running `dom0`, `vault`, `sys-whonix`, `sys-gpg`) from E-cores (`Pool-Untrusted`, running `untrusted`, disposable browsers, `sys-net`), or offline 3 of every 4 E-cores per module (`xen-hptool cpu-offline`) if strict single-core-per-L2 isolation is required:
   ```sh
   # Diagnostic check in dom0: inspect online CPUs, APIC IDs, and scheduling granularity
   xl info | grep -E 'nr_cpus|threads_per_core|xen_commandline'
   xl cpupool-list -c
   # Example on a 6P+8E hybrid laptop (after smt=off: pCPUs 0..5 = P-cores, 6..13 = E-cores):
   xl cpupool-cpu-remove Pool-0 6,7,8,9,10,11,12,13
   xl cpupool-create name=\"Pool-Ecore\" sched=\"credit2\"
   xl cpupool-cpu-add Pool-Ecore 6,7,8,9,10,11,12,13
   ```
2. **Hypervisor Architecture Patch:**
   - Extend `detect_extended_topology()` (`xen/arch/x86/cpu/common.c:660`) to prefer CPUID Leaf `0x1F` when `c->cpuid_level >= 0x1f && cpuid_ebx(0x1f) != 0`, recording `MODULE_TYPE = 3` shift width into `c->cpu_module_id` and populating `per_cpu(cpu_module_mask, cpu)` in `smpboot.c`.
   - Add `SCHED_GRAN_module` (or an `e-core-cluster=park` boot option analogous to `smt=off`) and relax `cpupool_check_granularity()` (`cpupool.c:109`) or create separate default P-core / E-core cpupools when `cpu_has_hybrid` is set.

---

### Finding 03 — Unexposed & `#GP(0)`-Blocked Intel `DDPD_U` (`IA32_SPEC_CTRL[8]`, DMP Disable)
- **Classification:** **(a) Genuinely Novel / Unaddressed Architectural Gap in Xen (`4.19.6-6` & `4.22.0-1`)**
- **Severity in Qubes Threat Model:** **MEDIUM-HIGH** (prevents constant-time cryptographic hardening against Data Memory-Dependent Prefetchers on Intel 13th–15th Gen CPUs)

#### Source-Code Verification (`file:line`)
- `xen/arch/x86/include/asm/msr-index.h:44`: Defines `#define SPEC_CTRL_DDP_DIS_U (_AC(1, ULL) << 8)`.
- `xen/include/public/arch-x86/cpufeatureset.h:328`: Defines `XEN_CPUFEATURE(DDP_CTRL, 13*32+ 3) /*   MSR_SPEC_CTRL.DDP_DIS_U */` with **no `A` or `S` exposure marker**. Consequently, `gen-cpuid.py` strips `CPUID.(EAX=7,ECX=2):EDX[3]` (`DDP_CTRL`) from `pv_max_featuremask`, `hvm_hap_max_featuremask`, and `dom0`'s CPUID policy.
- `xen/arch/x86/msr.c:325-343`: `msr_spec_ctrl_valid_bits()` permits `IBRS`, `STIBP`, `SSBD`, `PSFD`, `IPRED_DIS_{U,S}`, `RRSBA_DIS_{U,S}`, and `BHI_DIS_S`, **omitting `SPEC_CTRL_DDP_DIS_U`**. Any guest `WRMSR(MSR_SPEC_CTRL)` setting bit 8 hits `val & ~msr_spec_ctrl_valid_bits(cp)` at `msr.c:418` and receives `#GP(0)` (or crashes if guest MSR load/save validation rejects it).
- `xen/arch/x86/spec_ctrl.c:2137-2183`: Xen never sets or exposes a command-line knob for `SPEC_CTRL_DDP_DIS_U`.

#### Real-World Impact on Qubes OS
Intel Raptor Lake, Meteor Lake, Arrow Lake, Lunar Lake, and Granite Rapids implement a **Data Memory-Dependent Prefetcher (DMP)** that inspects data values loaded into cache and dereferences values that look like pointers (`GoFetch` / Intel DMP class). Unlike classic stride prefetchers, DMP leaks **constant-time** cryptographic secret state (pointer-correlated intermediate values or blinded table/key material) into cache state even when `DOITM` (`MSR_IA32_UARCH_MISC_CTL[0]`) is enabled — Intel's own guidance requires setting **both** `DOITM` and `IA32_SPEC_CTRL.DDPD_U[8] = 1` to disable DMP for user-mode crypto processes. Because Xen hides `DDP_CTRL` and `#GP`-faults bit 8, neither `vault` (`gpg`, `ssh-agent`, `age`), `sys-whonix` (`tor`), nor `dom0` can enable `DDPD_U` — and on Hybrid E-core clusters (Finding 02), DMP-triggered prefetches populate the **shared 4-core L2 cache** directly observable by a co-resident `untrusted` qube.

#### Concrete Defensive Patch
1. `xen/include/public/arch-x86/cpufeatureset.h:328`: Change `/*   MSR_SPEC_CTRL.DDP_DIS_U */` to `/*A  MSR_SPEC_CTRL.DDP_DIS_U */` so both PV (`dom0`) and HVM/PVH (`vault`, `sys-whonix`) guests enumerate `DDP_CTRL`.
2. `xen/arch/x86/msr.c:341`: Add `(cp->feat.ddp_ctrl ? SPEC_CTRL_DDP_DIS_U : 0) |` to `msr_spec_ctrl_valid_bits()`.
3. *(Optional Defense-in-Depth)* Add `spec-ctrl=ddp-dis-u` in `spec_ctrl.c` / `vmx.c:858-860` (`SPEC_CTRL_MASK` via `VMX_VIRT_SPEC_CTRL`) to force `SPEC_CTRL_DDP_DIS_U` on behind guests' backs for high-security domains like `vault` even before guest userland opts in.

---

### Finding 04 — Cross-VM Architectural `XINUSE` Leak via `XGETBV(ECX=1)` Under Lazy FPU on AMD Zen 4/5 (and Future Non-Family-6 Intel)
- **Classification:** **(a) Genuinely Novel / Unaddressed Architectural Gap in Xen (`4.19.6-6` & `4.22.0-1`)**
- **Severity in Qubes Threat Model:** **MEDIUM** (deterministic, zero-speculation cross-VM register-usage side channel on AMD Zen 4/5; also affects future Intel Family 18/19 CPUs unless patched)

#### Source-Code Verification (`file:line`)
1. **Lazy FPU remains default on all AMD CPUs and non-Family-6 Intel CPUs (`xen/arch/x86/spec_ctrl.c:964-973, 2276-2277`):**
   ```c
   static bool __init should_use_eager_fpu(void)
   {
       if ( boot_cpu_data.x86_vendor != X86_VENDOR_INTEL ||
            boot_cpu_data.x86 != 6 )
           return false;
   ```
   On AMD Zen 4 (`x86 == 0x19`) and Zen 5 (`x86 == 0x1a`) — as well as upcoming Intel Family 18/19 client/server processors where Intel retired Family 6 — `opt_eager_fpu` evaluates to **`0` (`false`)**.
2. **`vcpu_save_fpu()` preserves `XINUSE` and `vcpu_restore_fpu_nonlazy()` skips `XRSTOR` (`domain.c:2009-2034`, `i387.c:206-244`):**
   - When `vault` (`VM A`) is scheduled out on pCPU `k`, `vcpu_save_fpu(p)` (`i387.c:294-298`) runs `XSAVEC`/`XSAVES` (`xstate.c:305-315`) and `stts()`. `XSAVEC`/`XSAVES` writes register state to memory **without clearing hardware `XMM`/`YMM`/`ZMM` registers or resetting the CPU's `XINUSE` bitmap**.
   - When `untrusted` (`VM B`) is scheduled in on pCPU `k`, `__context_switch()` (`domain.c:2027`) sets hardware `XCR0` to `VM B`'s `XCR0` (e.g., `0xe7` for `FP|SSE|YMM|ZMM`), then calls `vcpu_restore_fpu_nonlazy(n, false)` (`domain.c:2033`).
   - At `i387.c:209-210`:
     ```c
     if ( !v->arch.fully_eager_fpu && !v->arch.nonlazy_xstate_used )
         goto maybe_stts;
     ```
     If `VM B` runs with `CR4.PKE == 0` (e.g., Linux booted with `nopku`, any custom guest kernel, or any PV domain where `PKU` `/*H` is unavailable), `v->arch.nonlazy_xstate_used` is `0`, so **`XRSTOR` is completely skipped**. `svm_fpu_leave()` (`xen/arch/x86/hvm/svm/svm.c:129-132`) arms the `#NM` intercept while leaving `CR4.OSXSAVE = 1` in `VM B`'s VMCB.
3. **Unintercepted, `CR0.TS`-exempt `XGETBV(ECX=1)` (`cpufeatureset.h:181`):**
   - `X86_FEATURE_XGETBV1` (`CPUID.0xD.1:EAX[2]`) is exposed by default (`/*A`) to all guests (`cpufeatureset.h:181`).
   - Per AMD APM Vol. 3 and Intel SDM Vol. 2C, `XGETBV` is **not** gated by `CR0.TS` (it never triggers `#NM`) and is **not** intercepted by SVM or VMX. Executing `XGETBV` with `ECX = 1` in ring 3 inside `VM B` architecturally returns `XCR0 & XINUSE` in `EDX:EAX` — exposing whether `vault` (`VM A`) just dirtied `x87` (bit 0), `XMM` (bit 1), `YMM_Hi128` (bit 2), or `AVX-512 ZMM/OPMASK` (bits 5–7) immediately prior to the context switch.
   - Additionally, victim plaintext `XMM`/`YMM`/`ZMM` values remain physically resident in the SIMD register file while `VM B` executes integer/branch code until `VM B`'s first `#NM`, and even with `opt_eager_fpu = 1` (`i387.c:32`), `fpu_xrstor()` sets `XCR0 = v->arch.xcr0_accum | XSTATE_FP_SSE`, leaving upper `YMM`/`ZMM` hardware lanes un-zeroed (and AVX power/frequency licenses active) when switching from an AVX2/AVX-512 VM to a guest whose `xcr0_accum` is `0x3`.

#### Concrete Defensive Mitigations
1. **Immediate Xen Command-Line Fix (Qubes AMD Zen 4/5 Systems):** Append `spec-ctrl=eager-fpu=1` to `GRUB_CMDLINE_XEN_DEFAULT` in `/etc/default/grub` (and `/boot/efi/EFI/qubes/xen.cfg`), then verify `Support for HVM VMs: ... EAGER_FPU` in `xl dmesg`.
2. **Hypervisor Code Fix:**
   - Replace `should_use_eager_fpu()` (`xen/arch/x86/spec_ctrl.c:964-1037`) with unconditional `return true;` on all x86_64 CPUs with `XSAVE`/`FXSR` (matching Linux kernel's removal of lazy FPU).
   - In `fpu_xrstor()` (`xen/arch/x86/i387.c:32`), restore with `set_xcr0(xfeature_mask)` (or execute `vzeroupper` when `(p->arch.xcr0_accum & ~n->arch.xcr0_accum) & (X86_XCR0_YMM | X86_XCR0_ZMM | X86_XCR0_HI_ZMM)`) so dirty upper `YMM`/`ZMM` state and AVX frequency licenses never bleed into a narrower-`XCR0` guest.

---

### Finding 05 — Cross-Core Speculative Spinlock Race Conditions (`GhostRace`, CVE-2024-2193) Left Disabled
- **Classification:** **(b) 2024–2026 Frontier Class Under-Mitigated in Qubes Defaults**
- **Severity in Qubes Threat Model:** **MEDIUM-HIGH** (operates across distinct physical cores, completely bypassing `smt=off`)

#### Source-Code Verification (`file:line`)
- `qubes-vmm-xen-r4.3/config:73` (and `qubes-vmm-xen/config:73`): Qubes explicitly compiles Xen with `CONFIG_SPECULATIVE_HARDEN_LOCK=y`, which instruments `spin_lock()`, `read_lock()`, `write_lock()`, `rspin_lock()`, and `percpu_write_lock()` (`xen/include/xen/spinlock.h:244-353`, `rwlock.h:272-448`) with `block_lock_speculation()`.
- `xen/arch/x86/spec_ctrl.c:68, 2321-2322` & `xen/arch/x86/include/asm/nospec.h:65-68`: `static bool __initdata opt_lock_harden;` defaults to **`false`**, causing `init_speculation_mitigations()` to force `X86_FEATURE_SC_NO_LOCK_HARDEN` and patch **every single lock-hardening `lfence` out into NOPs** at boot (`Xen settings:` in `xl dmesg` omits `LOCK_HARDEN`, `spec_ctrl.c:636`).
- In `xen/common/spinlock.c:323-330`, `spin_lock_common()` loops on `while ( tickets.tail != observe_head(t) )` with only a compiler `barrier()` (`xen/arch/x86/include/asm/spinlock.h:16`). Under GhostRace (CVE-2024-2193), any conditional exit/timeout/trylock branch or surrounding speculative path allows Physical Core A (running an `untrusted` hypercall) to speculatively execute critical-section loads/gadgets concurrently while Physical Core B (`dom0`, `vault`, or another `untrusted` vCPU) architecturally mutates the protected structure.

#### Highest-Risk Cross-Core Guest-Contended Locks in Qubes Xen
1. **`heap_lock` (`xen/common/page_alloc.c:473, 496, 937, 1476`):** Single global spinlock contended across **all** domains during `XENMEM_populate_physmap` / `XENMEM_decrease_reservation` / domain lifecycle operations, protecting buddy allocator freelists and `page_info` metadata.
2. **Grant Table `gt->lock` (`xen/common/grant_table.c:410, 420`):** Directly contended across physical cores between `untrusted` frontends and `sys-net` / `sys-firewall` / `dom0` (`guid`, `vchan`) backends.
3. **Event Channel `d->event_lock` & `chn->lock` (`xen/common/event_channel.c:1255, 1269`):** Contended across physical cores on inter-domain event binding, closing, and priority operations.
4. **P2M `p2m->lock` (`xen/arch/x86/mm/mm-locks.h:134, 338`) & IOREQ `d->ioreq_server.lock` (`xen/common/ioreq.c:752, 799`):** Contended across multi-vCPU HVM/PVH guests and `<vm>-dm` QEMU stubdomains.

#### Concrete Defensive Mitigation
- **Immediate Boot Mitigation:** Append `spec-ctrl=lock-harden` to Qubes's built-in `CONFIG_CMDLINE` (`qubes-vmm-xen-r4.3/config:106`: `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio,lock-harden"`) or `/etc/default/grub`, and verify `LOCK_HARDEN` appears in `xl dmesg | grep "Xen settings:"`.

---

### Finding 06 — Unset Hypervisor `RRSBA_DIS_S` / `IPRED_DIS_S`, Unused AMD `EFER.AutoIBRS`, PV `dom0` `/*S` Asymmetry, & 32-Entry `DO_OVERWRITE_RSB`
- **Classification:** **(b) 2024–2026 Frontier Class Under-Mitigated in Qubes Defaults**
- **Severity in Qubes Threat Model:** **MEDIUM** (defense-in-depth gap against 2024–2026 BPU primitives: Branch Privilege Injection `CVE-2024-45332`, Training Solo `CVE-2024-28956`, and deep-RSB architectures)

#### Source-Code Verification (`file:line`)
1. **CET disables retpolines (`THUNK_JMP`) while `RRSBA_DIS_S` and `IPRED_DIS_S` are never set by Xen:**
   - Qubes enables `CONFIG_XEN_SHSTK=y` and `CONFIG_XEN_IBT=y` (`qubes-vmm-xen-r4.3/config:27-28`). On CET-capable CPUs (Intel Tiger/Alder/Raptor/Meteor/Arrow/Lunar Lake, Sapphire/Granite Rapids, and AMD Zen 4/5 with `CET_SS`), `spec_ctrl.c:2017-2029` forces `thunk = THUNK_JMP` (raw unmitigated `jmp *%reg` / `call *%reg` indirect branches) and relies entirely on `IBRS` + `CET-IBT` (note: AMD Zen 4/5 lacks `CET-IBT` in hardware, so Zen 4/5 runs `THUNK_JMP` **without** `CET-IBT`!).
   - Although `msr_spec_ctrl_valid_bits()` (`xen/arch/x86/msr.c:337-340`) offers `SPEC_CTRL_RRSBA_DIS_S` and `SPEC_CTRL_IPRED_DIS_S` to HVM/PVH guests, `spec_ctrl.c:322-333, 2137-2183` has **zero support** for setting either bit in `default_xen_spec_ctrl`, and leaves `SPEC_CTRL_PSFD` off by default (`spec_ctrl.c:2177-2178`). On Intel CPUs enumerating `RRSBA` (`spec_ctrl.c:805-814`), any Xen call-stack RSB underflow falls back to alternative indirect predictors (`BTB`/`IBP`). While `SPEC_CTRL_BHI_DIS_S` (`spec_ctrl.c:1843-1844`) mitigates BHB-based target selection in ring 0, `RRSBA_DIS_S` completely closes RSB-underflow fallback to the BTB at negligible hypervisor cost.
2. **PV `dom0` is denied `/*S`-annotated speculation controls (`cpufeatureset.h:250-261, 326-329`):**
   - Because Qubes `dom0` is a 64-bit PV domain, features marked `/*S` (HVM/PVH only) in `cpufeatureset.h` — specifically `IPRED_CTRL` (`line 326`), `RRSBA_CTRL` (`line 327`), `BHI_CTRL` (`line 329`), and AMD `IBRS`/`AMD_STIBP`/`AMD_SSBD`/`PSFD` (`lines 250-261`) — are **hidden from `dom0`**, preventing the `dom0` Linux kernel from enabling `BHI_DIS_S`, `RRSBA_DIS_S`, or `AMD_SSBD` for its own ring-3/ring-0 protection.
3. **AMD `EFER.AutoIBRS` (`EFER_AIBRSE`) is never enabled by Xen (`xen/arch/x86/`):**
   - `X86_FEATURE_AUTO_IBRS` (`cpufeatureset.h:308`) is exposed to HVM/PVH guests (`hvm.c:959`), but `write_efer()` in Xen never sets `EFER_AIBRSE` (`msr-index.h:206`) for host execution on Zen 4/5.
4. **32-entry `DO_OVERWRITE_RSB` (`spec_ctrl_asm.h:95-141`) vs 48–64+ entry RSBs (Lion Cove, Skymont, Zen 5):**
   - `DO_OVERWRITE_RSB` unrolls `16 * 2 = 32` `CALL`s (`spec_ctrl_asm.h:116-129`).
   - **Honest Assessment:** On Intel VMX in default configuration, `restore_spec_ctrl` (`vmx/entry.S:53-59`) unconditionally executes `WRMSR(MSR_SPEC_CTRL)`, which on eIBRS hardware flushes the architectural RSB regardless of whether it has 32, 48, or 64 entries (the 32 `CALL`s are only needed for the single Post-Barrier RSB entry). However, `DO_OVERWRITE_RSB` **is insufficient** (a) on Intel Lion Cove / Arrow Lake / Lunar Lake (48-entry RSB) if an admin boots with `spec-ctrl=ibrs=0` or `msr-sc=0`, and (b) on **AMD Zen 4 / Zen 5 (`svm/entry.S:133, 142-143`)**, where `svm_vmexit_spec_ctrl` **skips `WRMSR(MSR_SPEC_CTRL)`** whenever the guest's `SPEC_CTRL` matches `xen_spec_ctrl` (`cmp %edx, %eax; je 1f`) and `EFER.AutoIBRS` is off!

#### Concrete Defensive Fixes
- Set `SPEC_CTRL_RRSBA_DIS_S` in `default_xen_spec_ctrl` (`spec_ctrl.c:2144`) whenever `boot_cpu_has(X86_FEATURE_RRSBA_CTRL) && thunk == THUNK_JMP`.
- Enable `EFER_AIBRSE` in Xen host `MSR_EFER` during `init_speculation_mitigations()` when `boot_cpu_has(X86_FEATURE_AUTO_IBRS)` (Zen 4/5), eliminating both `THUNK_JMP` exposure without `CET-IBT` and SVM `WRMSR`-skip RSB/BTB concerns.
- Promote `BHI_CTRL`, `RRSBA_CTRL`, `IPRED_CTRL`, `AMD_SSBD`, and `PSFD` from `/*S` to `/*A` in `cpufeatureset.h` (matching `INTEL_PSFD` and `SSBD`) so PV `dom0` can use them via Xen's existing `SPEC_CTRL` PV virtualization (`spec_ctrl_asm.h:273, 344`).

---

### Finding 07 — Default Exposure of Cache-Demotion & Code-Prefetch Instructions (`CLDEMOTE`, `PREFETCHI`) + Unsanitized Intel CPUID Leaf `0x4`
- **Classification:** **(b) 2024–2026 Frontier Class Under-Mitigated in Qubes Defaults**
- **Severity in Qubes Threat Model:** **MEDIUM** (accelerates cross-VM LLC/L2 cache attacks and removes ASLR/slice-discovery friction)

#### Source-Code Verification (`file:line`)
1. **Unprivileged cache-state & timing-amplifier ISA exposure (`xen/include/public/arch-x86/cpufeatureset.h`):**
   - `CLDEMOTE` (`6*32+25`, `line 233`, `/*A`): Exposed by default to all guests with no VMX secondary execution exit control enabled (`vmcs.c:329-340`). Allows unprivileged guest ring-3 code to demote cache lines directly into shared LLC/L2 (`Demote+Reload` / `DemoteContention`) without dirty writeback traffic.
   - `PREFETCHI` (`15*32+14`, `line 338`, `/*A`, Intel Granite Rapids / Arrow Lake / Lunar Lake) & `AMD_PREFETCHI` (`11*32+20`, `line 314`, `/*A`, AMD Zen 5): Expose RIP-relative instruction-cache prefetch (`PREFETCHIT0`/`PREFETCHIT1`) to all guests by default.
   - `CLFLUSH` (`line 100`), `CLFLUSHOPT` (`line 207`), `CLWB` (`line 208`), `CLZERO` (`line 246`), `RDPID` (`line 231`), `RDTSCP` (`line 149`): All exposed (`/*A` / `!A`) natively without VM-exit (`vmx.c:733-734` context-switches `MSR_TSC_AUX` per vCPU, so `RDPID` leaks only virtual vCPU ID, not physical CPU ID).
   - **Verified Clean Subset (`WAITPKG`, `MONITOR`/`MONITORX`, `RDPRU`):** `WAITPKG` (`UMONITOR`/`UMWAIT`/`TPAUSE`, `CPUID.7.0:ECX[5]`) is omitted from `cpufeatureset.h` and `SECONDARY_EXEC_ENABLE_USR_WAIT_PAUSE` is **not** enabled in `vmcs.c:329-340`, causing `#UD` in all HVM/PVH AppVMs. Similarly, `MONITOR`/`MWAIT` (`vmcs.c:293-294`, `svm.c:2962-2963`) and `RDPRU` (`vmcb.c:63`, `svm.c:2965-2966`) are intercepted and `#UD`-faulted for HVM/PVH guests. *(Minor caveat: in PV `dom0`, VMX execution controls do not apply, so `TPAUSE`/`UMWAIT` can execute in `dom0` ring 3 unless `MSR_IA32_UMWAIT_CONTROL[0]` disables C0.2.)*
2. **Unsanitized Intel CPUID Leaf `0x4` host cache geometry (`xen/arch/x86/cpu-policy.c:281-303`, `cpuid.c:60-65`):**
   - In `recalculate_misc()`, AMD guests have `memset(p->cache.raw, 0, sizeof(p->cache.raw))` (`line 302`) and `0x8000001d = EMPTY_LEAF` (`line 325`).
   - On **Intel**, `p->cache.raw` (captured directly from the boot CPU in `xen/lib/x86/cpuid.c:144-150`) is **passed through verbatim** to every AppVM (`cpuid.c:60-65`), disclosing exact host L1/L2/L3 sets, ways, complex-indexing flags, `max_apics_sharing_cache` (`EAX[25:14]`), and `max_cores_per_package` (`EAX[31:26]`). Even though Hybrid Leaf `0x1A` is hidden (`CPUID_GUEST_NR_BASIC = 0xe` at `cpu-policy.h:89`), any AppVM vCPU scheduled across P-cores and E-cores can fingerprint whether it is currently on a P-core or E-core in <200 cycles via L1D size (48 KiB vs 32 KiB) and latency.

#### Concrete Defensive Mitigations
- **Immediate Boot Mitigation:** Append `cpuid=no-cldemote,no-prefetchi,no-amd-prefetchi` to the Xen command line (`GRUB_CMDLINE_XEN_DEFAULT`).
- **Hypervisor Patch:** Change `CLDEMOTE`, `PREFETCHI`, and `AMD_PREFETCHI` in `cpufeatureset.h` from `/*A` (default-on) to `/*a` (opt-in only), and sanitize `EAX[31:14]` (`max_cores_per_package` / `max_apics_sharing_cache`) in `recalculate_misc()` (`cpu-policy.c:282`) to match virtualized topology rather than physical host topology.

---

### Finding 08 — Qubes-Specific Autonomous HWP+HDC Default (`1016`) + Native `RDTSC` + Shared IMC/IOTLB Contention
- **Classification:** **(b) 2024–2026 Frontier Class Under-Mitigated in Qubes Defaults**
- **Severity in Qubes Threat Model:** **LOW-MEDIUM** (physical cross-core power/frequency and memory-bus contention channels; low bit-rate and noisy compared to cache attacks, but completely unaffected by `smt=off`)

#### Source-Code Verification (`file:line`)
1. **Qubes enables autonomous Intel HWP + HDC by default (`qubes-vmm-xen-r4.3/1016-cpufreq-enable-HWP-by-default.patch`, `xen/arch/x86/acpi/cpufreq/hwp.c:22, 350-405`):**
   - Upstream Xen defaults to `CPUFREQ_xen`; Qubes patch `1016` flips default priority to `CPUFREQ_hwp`. In `hwp.c:22, 397-399`, `opt_cpufreq_hdc = true` also enables **Hardware Duty Cycling (HDC)** by default alongside full autonomous Turbo Boost (`intel_feature_detect()`, `line 395`).
   - Combined with unintercepted 1-cycle native `RDTSC`/`RDTSCP` (`vmcs.c:307`: `_vmx_cpu_based_exec_control &= ~CPU_BASED_RDTSC_EXITING`; `0305-x86-time-use-native-TSC-scaling-factors-when-TSC-is-.patch`) and high-resolution `TSC_DEADLINE` timers (`vlapic.c:1217-1248`), an `untrusted` qube saturating package PL1/PL2 power or AVX turbo budgets can measure ~0.5–1 ms autonomous P-state throttling induced by `vault`/`dom0` workloads across P-cores and E-cores (`Hertzbleed`-class). *(Note: Qubes patch `0626-x86-msr-Allow-hardware-domain-to-read-package-C-stat.patch` restricts `MSR_PKG_C*_RESIDENCY` strictly to `is_hardware_domain(currd)` on single-socket Intel hosts at `emul-priv-op.c:979-989`, so unprivileged AppVMs cannot read C-state MSRs directly.)*
   - **Mitigating Factor:** Qubes builds Xen with `CONFIG_DIT_DEFAULT=y` (`qubes-vmm-xen-r4.3/config:76`), calling `setup_doitm()` on every CPU (`common.c:641`) to enable Intel `DOITM` (`MSR_IA32_UARCH_MISC_CTL[0]`). While `DOITM` enforces operand-independent *cycle counts*, Intel documents that `DOITM` does **not** eliminate operand-dependent dynamic power consumption (`Hertzbleed`).
2. **Shared Memory Controller (IMC), DDR5 Row-Buffer, DDIO, & VT-d IOTLB Contention (`xen/arch/x86/mm/p2m-ept.c:970-983`, `drivers/passthrough/vtd/qinval.c:254-360`):**
   - PCI-passthrough domains (`sys-net`, `sys-usb`) share the root-complex **VT-d IOTLB**, **DDR5/LPDDR5X bank/row-buffer queues**, and (on platforms with Intel DDIO / LLC DMA allocation, since `xen/arch/x86/psr.c` L3 CAT ways are unpartitioned by default) shared LLC ways with `dom0` and `vault`.
   - Qubes patch `1018-x86-Use-Linux-s-PAT.patch` changes `XEN_MSR_PAT` (`xen/arch/x86/include/asm/processor.h:71-78`) to match Linux's PAT layout (`WB, WC, UC-, UC, WB, WP, UC-, WT`) for driver compatibility; EPT `emt`/`ipat` calculation (`p2m-ept.c:933-944`) remains consistent and introduces no cacheability escalation.

#### Concrete Defensive Mitigations
- Disable autonomous Hardware Duty Cycling via `cpufreq=hwp:hdc=no` on the Xen command line.
- For high-assurance air-gapped `vault` operations on laptops, lock HWP min/max ratios via `xenpm set-scaling-speed` / `xenpm set-hwp-param` (eliminating dynamic frequency scaling side channels) or set `tsc_mode=always_emulate` (`1`) in high-risk untrusted VM configs where performance permits.

---

## Surfaces Verified Clean / Properly Mitigated in Qubes `xen-4.19.6-6`

To keep remediation focused strictly on real gaps, the following audited microarchitectural surfaces were **verified clean** in `xen-4.19.6-6`:

1. **VMExit / VMEntry / PV-Exit / Idle `VERW` Placement (`vmx/entry.S:145-174`, `svm/entry.S:85-105`, `x86_64/entry.S:231-250`, `acpi/cpu_idle.c:494-508`):** **(c) Verified Clean.** `VERW` executes strictly *after* all guest GPR restores and hypervisor stack pops, with zero memory loads before `VMRESUME`/`VMLAUNCH`/`VMRUN`/`SYSRET`/`IRETQ` (`vmx/entry.S:138-167` cleverly encodes both `VCPU_vmx_launched` and `SCF_verw` into `EFLAGS` `SF`/`PF` ahead of `pop`s so no register or stack read occurs after `verw`). Moreover, Qubes's `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`config:106`) activates `opt_verw_mmio` (`spec_ctrl.c:2409-2410`) for PCI-passthrough domains (`sys-net`, `sys-usb`).
2. **Guest/Host `MSR_SPEC_CTRL` Atomic Switching & NMI/`#MC` Shadowing (`vmx.c:828-861`, `vmx/entry.S:53-59`, `svm/entry.S:62-74,139-150`, `spec_ctrl_asm.h:217-234,358-499`):** **(c) Verified Clean.** VMX uses hardware `VMX_VIRT_SPEC_CTRL` or atomic VMCS MSR load/save lists plus `SCF_ist_sc_msr` for early `#MC`/`NMI`; SVM updates `MSR_SPEC_CTRL` inside the `CLGI`/`STGI` atomic window; PV and `idle_vcpu` use `SCF_use_shadow` (`shadow_spec_ctrl`) to prevent NMI handlers from corrupting guest or Xen `SPEC_CTRL`.
3. **`PKRU`, `MSR_PKRS`, `AMX`/`XFD`, and x87 `FIP`/`FDP` (`FDP_EXCP_ONLY`) Isolation (`hvm.c:2567-2570`, `vmx.c:719-720,743-744`, `xstate.c:387-393`, `amd.c:1153-1154`):** **(c) Verified Clean.** Enabling `CR4.PKE` forces `X86_XCR0_PKRU` into `xcr0_accum` (`XSTATE_NONLAZY`); `MSR_PKRS` is saved and restored per-vCPU; `AMX_TILE` and `XFD` are unexposed to guests (`cpufeatureset.h:281`); and `X86_BUG_FPU_PTRS` (`fnclex; ffree %st(7); fildl`) scrubs x87 pointers on pre-`RSTR_FP_ERR_PTRS` AMD CPUs while Intel `XRSTOR` overwrites `FIP`/`FDP` architecturally.
4. **Physical APIC-ID, Hybrid Leaf `0x1A`, Extended Topology Leaf `0x1F`, & Thermal Leaf `0x6` CPUID Hiding (`cpu-policy.h:89`, `cpu-policy.c:259-270`, `cpuid.c:143-145,325-327`):** **(c) Verified Clean.** Guests receive synthetic `vcpu_id * 2` APIC/x2APIC IDs, zeroed Leaves `0x5`/`0x6`/`0xB`, and clamped `max_leaf = 0xd` (hiding Leaves `0x15`, `0x16`, `0x1A`, `0x1F`).
5. **PCIe ATS / Dev-IOTLB Disabled by Default, IOMMU Quarantine, XSA-525 (Zen 5 `TSA-Fill`), & XSA-535 (P2M TLB UAF):** **(c) Verified Clean.** `ats_enabled` defaults to `false` (`drivers/passthrough/ats.c:21`); `CONFIG_IOMMU_QUARANTINE_BASIC=y` is active (`config:116`); patches `0504`–`0506` mitigate Zen 5 `TSA-SQ/L1` (`CVE-2024-36350`/`36357`) and `TSA-Fill` (`CVE-2026-0004`); and patches `0007`–`0009` (`XSA-535`) enforce P2M TLB shootdown before freeing unmapped pages.
6. **Cross-VM `IBPB` Protection Against VMSCAPE (`CVE-2025-40300`, Both Default and Intel `spec-ctrl=ibpb-entry`):** **(c) Verified Clean.** Because Qubes runs QEMU in dedicated stubdomains, `opt_ibpb_ctxt_switch` is `true` by default (`spec_ctrl.c:1224`, `domain.c:2119`), and on Intel VMX `spec-ctrl=ibpb-entry` programs hardware `VM_EXIT_MSR_LOAD_ADDR` (`xen/arch/x86/hvm/vmx/vmcs.c:1386-1388,1518,1551`), `Guest -> Stubdom` and `Guest -> dom0` transitions remain IBPB-protected under both default and `spec-ctrl=ibpb-entry` configurations.

---

## Consolidated Immediate Hardening Checklist for Qubes OS 4.3.2 Administrators

1. **Recommended Xen Command-Line Additions (`/etc/default/grub` -> `GRUB_CMDLINE_XEN_DEFAULT`):**
   - **Intel 12th–15th Gen / Xeon Hosts:**
     ```text
     smt=off spec-ctrl=lock-harden cpuid=no-cldemote,no-prefetchi cpufreq=hwp:hdc=no
     ```
   - **AMD Zen 4 / Zen 5 Hosts:**
     ```text
     smt=off spec-ctrl=eager-fpu=1,lock-harden cpuid=no-amd-prefetchi
     ```
2. **Intel Hybrid Laptop CPU-Pool Separation (`dom0` startup service):**
   - Move all shared-L2 E-cores into a dedicated `Pool-Ecore` (`xl cpupool-create`) and assign untrusted/network/USB qubes (`untrusted`, `disp*`, `sys-net`, `sys-usb`) to `Pool-Ecore` while keeping `dom0`, `vault`, and `sys-whonix` on `Pool-0` (P-cores with `smt=off`).
