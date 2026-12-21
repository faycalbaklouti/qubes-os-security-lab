# Findings — Chunk X44-0052

## LEAD X44-0052-01 | xen/arch/x86/hvm/viridian/viridian.c:442 | Guest-controlled MSR index into vv->crash_param[] lacks array_access_nospec() in guest_rdmsr_viridian() and guest_wrmsr_viridian()

- **Path from the attacker to the line:**
  - Read path (RDMSR):
    1. Guest kernel executes `RDMSR` with attacker-controlled 32-bit `ECX`, causing a VM exit.
    2. Intel VMX: `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4632`) calls `hvm_msr_read_intercept(regs->ecx, &msr_content)`. AMD SVM: `svm_do_msr_access()` (`xen/arch/x86/hvm/svm/svm.c:2051`) calls `hvm_msr_read_intercept(regs->ecx, &msr_content)`. Instruction emulation also enters via `hvmemul_read_msr()` (`xen/arch/x86/hvm/emulate.c:2419`).
    3. `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3539`) calls `guest_rdmsr(v, msr, msr_content)`.
    4. `guest_rdmsr()` (`xen/arch/x86/msr.c:275-278`) matches `case 0x40000000 ... 0x400001ff:`, checks `if ( is_viridian_domain(d) )`, and calls `guest_rdmsr_viridian(v, msr, val)`.
    5. `guest_rdmsr_viridian()` (`xen/arch/x86/hvm/viridian/viridian.c:433-443`) matches `HV_X64_MSR_CRASH_P0`..`HV_X64_MSR_CRASH_P4` (`0x40000100..0x40000104`), computes `idx -= HV_X64_MSR_CRASH_P0`, and reads `*val = vv->crash_param[idx]` at `viridian.c:442`.
  - Write path (WRMSR):
    1. Guest kernel executes `WRMSR` with attacker-controlled `ECX` (`idx`) and `EDX:EAX` (`val`).
    2. `vmx_vmexit_handler()` (`vmx.c:4647`) / `svm_do_msr_access()` (`svm.c:2056`) / `hvmemul_write_msr()` (`emulate.c:2433`) calls `hvm_msr_write_intercept()`.
    3. `hvm_msr_write_intercept()` (`hvm.c:3673`) calls `guest_wrmsr(v, msr, msr_content)`.
    4. `guest_wrmsr()` (`msr.c:612-615`) checks `if ( is_viridian_domain(d) )` and calls `guest_wrmsr_viridian(v, msr, val)`.
    5. `guest_wrmsr_viridian()` (`viridian.c:350-360`) computes `idx -= HV_X64_MSR_CRASH_P0` and writes `vv->crash_param[idx] = val` at `viridian.c:359`.

- **What the attacker controls and what goes wrong:**
  - The attacker controls the 32-bit MSR index `idx` (`regs->ecx`) and (on WRMSR) the 64-bit value `val`. Neither `guest_rdmsr_viridian()` nor `guest_wrmsr_viridian()` clamps `idx` with `array_access_nospec()` / `array_index_nospec()` (`viridian.c` does not include `<xen/nospec.h>`):
    ```c
    /* xen/arch/x86/hvm/viridian/viridian.c:433-443 (guest_rdmsr_viridian) */
    case HV_X64_MSR_CRASH_P0:
    case HV_X64_MSR_CRASH_P1:
    case HV_X64_MSR_CRASH_P2:
    case HV_X64_MSR_CRASH_P3:
    case HV_X64_MSR_CRASH_P4:
        BUILD_BUG_ON(HV_X64_MSR_CRASH_P4 - HV_X64_MSR_CRASH_P0 >=
                     ARRAY_SIZE(vv->crash_param));

        idx -= HV_X64_MSR_CRASH_P0;
        *val = vv->crash_param[idx];
        break;
    ```
    ```c
    /* xen/arch/x86/hvm/viridian/viridian.c:350-360 (guest_wrmsr_viridian) */
    case HV_X64_MSR_CRASH_P0:
    case HV_X64_MSR_CRASH_P1:
    case HV_X64_MSR_CRASH_P2:
    case HV_X64_MSR_CRASH_P3:
    case HV_X64_MSR_CRASH_P4:
        BUILD_BUG_ON(HV_X64_MSR_CRASH_P4 - HV_X64_MSR_CRASH_P0 >=
                     ARRAY_SIZE(vv->crash_param));

        idx -= HV_X64_MSR_CRASH_P0;
        vv->crash_param[idx] = val;
        break;
    ```
  - Consequences:
    - **[shown]** Missing Spectre v1 array-index sanitization under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (`xen/.config:70`): unlike the sibling MSR-range array accesses in `xen/arch/x86/hvm/viridian/synic.c:154,264` (`&array_access_nospec(vv->sint, sintx)`), `xen/arch/x86/hvm/viridian/time.c:366,391,471,495` (`&array_access_nospec(vv->stimer, stimerx)`), `xen/arch/x86/msr.c:360,674` (`array_index_nospec`), and `xen/arch/x86/hvm/hvm.c:3595,3602,3612` (`array_index_nospec`), `vv->crash_param[idx]` is indexed directly after a range check on guest-controlled `idx` with no `array_index_mask_nospec` mask or speculation barrier.
    - **[inferred]** Under branch misprediction of the switch range check `(idx - HV_X64_MSR_CRASH_P0) <= 4` (and, if also mispredicted, the outer `0x40000000..0x400001ff` switch in `guest_rdmsr()`/`guest_wrmsr()`), `*val = vv->crash_param[idx]` speculatively loads 8 bytes from out-of-bounds Xen heap addresses `vv->crash_param + (uint64_t)(uint32_t)(idx - 0x40000100U) * 8` (up to `0xff` qwords within the inner range, or up to `2^32 - 1` qwords / 32 GiB if the outer range check also mispredicts), and `vv->crash_param[idx] = val` performs a speculative out-of-bounds store (Spectre v1.1). Whether the speculatively loaded `*val` feeds a microarchitectural side channel before architectural rollback on `X86EMUL_EXCEPTION` is not established by source inspection alone.
    - **[shown]** Architecturally, no out-of-bounds access occurs: the `switch` cases restrict `idx` to `0x40000100..0x40000104`, and `BUILD_BUG_ON` guarantees `idx - HV_X64_MSR_CRASH_P0 < ARRAY_SIZE(vv->crash_param)` (`5`).

- **Preconditions under Qubes defaults:**
  - Domain type: Any **HVM** qube (including `sys-net`, `sys-usb`, and HVM AppVMs/Standalones), running ring-0 code inside the guest. **PVH** qubes (default AppVMs) do not have `HVM_PARAM_VIRIDIAN` set under Qubes defaults and cannot reach `guest_rdmsr_viridian()` / `guest_wrmsr_viridian()`.
  - Config: `CONFIG_VIRIDIAN=y` (default `y` in `xen/arch/x86/hvm/Kconfig:77-79`, compiled into Qubes Xen) and `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (`xen/.config:70`).
  - XSM: XSM is off (dummy policy); no XSM check gates guest `RDMSR`/`WRMSR` intercepts.
  - Not established: The exact compiled machine instructions emitted by Fedora 41 gcc 14.3.1 for `guest_rdmsr_viridian()` / `guest_wrmsr_viridian()` (e.g., range check + indexed load vs. separate per-case constant offsets), and whether any downstream speculative disclosure gadget exists on the return path from `guest_rdmsr_viridian()` through `hvm_msr_read_intercept()`.

- **Decisive observation a lab test should look for:**
  - Disassemble `guest_rdmsr_viridian` and `guest_wrmsr_viridian` in the shipped Qubes `xen-syms` binary and compare the code emitted for `HV_X64_MSR_CRASH_P0..P4` against `viridian_synic_rdmsr` (`vv->sint`) and `viridian_time_rdmsr` (`vv->stimer`). Confirm whether gcc lowers the `HV_X64_MSR_CRASH_P0..P4` switch arm to a single range check `(idx - 0x40000100) <= 4` followed by an unmasked indexed memory load/store `(%reg, %idx, 8)` with no `sbb`/`and` (`array_index_mask_nospec`) or `lfence` between the branch and the memory operand, whereas `viridian_synic_rdmsr`/`viridian_time_rdmsr` emit the `array_index_mask_nospec` masking sequence. Also verify on a live Qubes HVM qube that `HVM_PARAM_VIRIDIAN` has `HVMPV_base_freq` set and `RDMSR`/`WRMSR` on `0x40000100..0x40000104` succeeds without `#GP`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen` on `aws`, HEAD `119f9b8f47`, 4.23-unstable): `git blame` and `git log -L 435,446:xen/arch/x86/hvm/viridian/viridian.c` show lines 353-363 and 436-446 were introduced in `9c4555801fb` ("x86/viridian: implement the crash MSRs", 2017-03-23) and only refactored to use `vv` in `d27a69a29a4` (2019-03-19). **Not fixed upstream.**
  - `xsa-history.tsv`: lists `XSA-472` (`45729a510a35`) and `XSA-475` (`36e90c4ef1f2`) for `xen/arch/x86/hvm/viridian/viridian.c`; neither touches `crash_param` or speculative hardening.
  - Tracker grep (`/srv/qubes-lab/tracker` on `aws` for `guest_rdmsr_viridian`, `guest_wrmsr_viridian`, `crash_param`): an internal calibration run (`work/XFC-0003/FINDINGS.md`, `work/XFC-SCORE-20261220/DETAILS.md`) independently noted the same missing `array_access_nospec()` on `calib/3/.../viridian.c:442` (and `:359`) as `C-0003-02` (rated low). No advisory, proof folder, or upstream submission exists for it in the tracker.

- **Comparison with `r43`:**
  - `/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/viridian/viridian.c` has the **exact same code** at lines 350-360 and 433-443 (verified with `diff -u` between `r43` and `r44`: zero differences in `guest_wrmsr_viridian()` and `guest_rdmsr_viridian()`).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/viridian/viridian.c:guest_rdmsr_viridian -k 15`, `xenidx.py similar r44:xen/arch/x86/hvm/viridian/viridian.c:guest_wrmsr_viridian -k 15`, and `xenidx.py query --tree r44 "guest MSR index subtracted from base and used to index a vcpu array without array_index_nospec" -k 15`.
  - Hits checked:
    - `xen/arch/x86/hvm/viridian/synic.c` (`viridian_synic_rdmsr:191-279`, `viridian_synic_wrmsr:76-189`): hardened with `&array_access_nospec(vv->sint, sintx)` at lines 154 and 264.
    - `xen/arch/x86/hvm/viridian/time.c` (`viridian_time_rdmsr:420-510`, `viridian_time_wrmsr:332-418`): hardened with `&array_access_nospec(vv->stimer, stimerx)` at lines 366, 391, 471, and 495.
    - `xen/arch/x86/msr.c` (`guest_rdmsr:117-390`, `guest_wrmsr:417-703`, `guest_rdmsr_xen:45-59`, `guest_wrmsr_xen:61-115`): DR mask MSRs hardened with `array_index_nospec()` at lines 360 and 674; `guest_*msr_xen` has only `case 0` and no array indexing.
    - `xen/arch/x86/hvm/hvm.c` (`hvm_msr_read_intercept:3529-3640`): MTRR fixed 16K/4K and variable-range MSRs all hardened with `array_index_nospec()` at lines 3595, 3602, and 3612.
    - `xen/arch/x86/cpu/mcheck/vmce.c` (`vmce_rdmsr:171-228` -> `bank_mce_rdmsr:92-116`, outside this chunk): `bank = (msr - MSR_IA32_MC0_CTL) / 4; if ( bank < GUEST_MC_BANK_NUM ) { *val = v->arch.vmce.bank[bank].mci_status; }` at line 111 exhibits the same unhardened pattern (guest MSR index into `v->arch.vmce.bank[]` without `array_index_nospec()`).

- **Optional features, modes, and parameters required to reach:**
  - `CONFIG_VIRIDIAN`: Qubes default is **enabled (`y`)**, from `xen/arch/x86/hvm/Kconfig:77-79` (`default y`, active in Qubes `xen/.config`). Guest cannot change it.
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY`: Qubes default is **enabled (`y`)**, from `xen/.config:70`. Guest cannot change it.
  - `HVM_PARAM_VIRIDIAN` (`HVMPV_base_freq`): Qubes default is **enabled on all HVM qubes** and **disabled (`0`) on PVH qubes**. Source: `qubes-core-admin/templates/libvirt/xen.xml:79-84` emits `<viridian/>` whenever `vm.virt_mode != 'pv'`; `tools/libs/light/libxl_x86.c:317-326, 471-474` sets `HVM_PARAM_VIRIDIAN` to `HVMPV_base_freq | HVMPV_time_ref_count | HVMPV_apic_assist | HVMPV_crash_ctl | HVMPV_no_vp_limit | HVMPV_cpu_hotplug` when `info->type == LIBXL_DOMAIN_TYPE_HVM` (skipping `LIBXL_DOMAIN_TYPE_PVH`). Can the guest change it? No — `hvm_allow_set_param()` (`xen/arch/x86/hvm/hvm.c:4180`) returns `-EPERM` if `d == current->domain`. A stub domain targeting an HVM domain passes `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` (`dummy.h:548-553`) and can set `HVM_PARAM_VIRIDIAN` once from `0` (`hvm.c:4195-4203`), though Qubes HVM qubes already have it set non-zero at creation. Note also that `guest_rdmsr_viridian()` and `guest_wrmsr_viridian()` do not check `HVMPV_crash_ctl` — `HVMPV_base_freq` alone (`is_viridian_domain(d)`) suffices.

- **Ratings:**
  - `defect: low` — Real omission of `array_access_nospec()` on a guest-controlled MSR array index in both `guest_rdmsr_viridian()` (`viridian.c:442`) and `guest_wrmsr_viridian()` (`viridian.c:359`), directly inconsistent with Xen's own Spectre v1 hardening in sibling `viridian/{synic,time}.c` and `hvm.c`/`msr.c` MSR handlers under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`. Rated low because no architectural out-of-bounds access is possible and practical secret exfiltration requires both compiler lowering to an indexed access and a viable speculative disclosure gadget on the return path.
  - `trigger under Qubes defaults: high` — Reached directly from ring 0 in every default Qubes HVM qube (`sys-net`, `sys-usb`, and HVM AppVMs/Standalones), because `qubes-core-admin/templates/libvirt/xen.xml:83` enables `<viridian/>` and `libxl_x86.c:471-474` sets `HVM_PARAM_VIRIDIAN` for all `LIBXL_DOMAIN_TYPE_HVM` domains. (Not triggerable from PVH AppVMs.)
