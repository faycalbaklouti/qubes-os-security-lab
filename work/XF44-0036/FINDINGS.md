# Findings — Chunk X44-0036 (`xen/arch/x86/hvm/hvm.c:1487-2977`)

## LEAD X44-0036-01 | xen/arch/x86/hvm/hvm.c:2284 | Unprivileged HVM/PVH guest can set hardware CR0.CD (and invalid CD=0,NW=1) via `hvm_set_cr0()`, and passthrough guests trigger `wbinvd()` regardless of `iommu_snoop`

- **Path from attacker to line**:
  - Intel VMX: Guest kernel (ring 0 in any HVM or PVH qube) executes `mov %rax, %cr0` (intercepted because `CR0_GUEST_HOST_MASK` is `~0UL` at `xen/arch/x86/hvm/vmx/vmcs.c:1271`) -> `vmx_vmexit_handler` (`xen/arch/x86/hvm/vmx/vmx.c:4617-4621`) -> `vmx_cr_access` (`vmx.c:3278-3279`) -> `hvm_mov_to_cr` (`xen/arch/x86/hvm/hvm.c:2188-2189`) -> `hvm_set_cr0` (`hvm.c:2265-2404`) -> `hvm_update_cr` (`hvm.c:2394`) -> `vmx_update_guest_cr` (`vmx.c:1768-1770`, writes `GUEST_CR0`), and for passthrough domains `vmx_handle_cd` (`vmx.c:1477-1525`, executes `wbinvd()` at `vmx.c:1512`).
  - AMD SVM: Guest kernel executes `mov %rax, %cr0` (intercepted by `CR_INTERCEPT_CR0_WRITE` at `xen/arch/x86/hvm/svm/vmcb.c:80`) -> `svm_vmexit_handler` (`xen/arch/x86/hvm/svm/svm.c:2883-2888`) -> `svm_vmexit_do_cr_access` (`svm.c:1648`) -> `hvm_mov_to_cr` (`hvm.c:2189`) -> `hvm_set_cr0` (`hvm.c:2265-2404`) -> `hvm_update_cr` (`hvm.c:2394`) -> `svm_update_guest_cr` (`svm.c:126-129`, writes `VMCB._cr0`).
  - Also reachable via emulated CR0 write (`hvmemul_write_cr` at `xen/arch/x86/hvm/emulate.c:2347`).

- **What the attacker controls and what goes wrong**:
  - The attacker controls the 64-bit `value` written to `CR0`.
  - `hvm_set_cr0()` masks only `HVM_CR0_GUEST_RESERVED_BITS`, which explicitly retains both `X86_CR0_CD` (bit 30) and `X86_CR0_NW` (bit 29) (`xen/arch/x86/hvm/hvm.c:982-987, 2284`), does not reject the architecturally illegal `CD=0, NW=1` combination (`!(value & X86_CR0_CD) && (value & X86_CR0_NW)`), and passes `value` straight through `hvm_update_cr(v, 0, value)` (`hvm.c:2394`) into the hardware VMCS `GUEST_CR0` (`vmx.c:1768-1770`) and SVM `VMCB._cr0` (`svm.c:126-129`) without clearing `X86_CR0_CD` or `X86_CR0_NW`:

    ```c
    // xen/arch/x86/hvm/hvm.c:982-987
    #define HVM_CR0_GUEST_RESERVED_BITS             \
        (~((unsigned long)                          \
           (X86_CR0_PE | X86_CR0_MP | X86_CR0_EM |  \
            X86_CR0_TS | X86_CR0_ET | X86_CR0_NE |  \
            X86_CR0_WP | X86_CR0_AM | X86_CR0_NW |  \
            X86_CR0_CD | X86_CR0_PG)))

    // xen/arch/x86/hvm/hvm.c:2284-2291
        value &= ~HVM_CR0_GUEST_RESERVED_BITS;
        /* ET is reserved and should be always be 1. */
        value |= X86_CR0_ET;
        if ( !nestedhvm_vmswitch_in_progress(v) &&
             (value & (X86_CR0_PE | X86_CR0_PG)) == X86_CR0_PG )
            return X86EMUL_EXCEPTION;

    // xen/arch/x86/hvm/hvm.c:2387-2395
        if ( ((value ^ old_value) & X86_CR0_CD) &&
             is_iommu_enabled(d) && hvm_funcs.handle_cd &&
             (!rangeset_is_empty(d->iomem_caps) ||
              !rangeset_is_empty(d->arch.ioport_caps) ||
              has_arch_pdevs(d)) )
            alternative_vcall(hvm_funcs.handle_cd, v, value);

        hvm_update_cr(v, 0, value);
    ```

    ```c
    // xen/arch/x86/hvm/vmx/vmx.c:1768-1770
            v->arch.hvm.hw_cr[0] =
                v->arch.hvm.guest_cr[0] | hw_cr0_mask;
            __vmwrite(GUEST_CR0, v->arch.hvm.hw_cr[0]);

    // xen/arch/x86/hvm/svm/svm.c:126-129
            value = v->arch.hvm.guest_cr[0];
            if ( paging_mode_shadow(v->domain) )
                value |= X86_CR0_PG | X86_CR0_WP;
            vmcb_set_cr0(vmcb, value);
    ```

  - Consequences of this defect:
    1. **Hardware cache-disable (`CR0.CD=1`) propagation into VMX `GUEST_CR0` / SVM `VMCB._cr0` for any unprivileged HVM/PVH guest** (`shown` in source; host impact `inferred` pending hardware verification): On Intel VMX (`vmx.c:1768-1770`) and AMD SVM (`svm.c:126-129`), `X86_CR0_CD` is not cleared from the hardware CR0 loaded on VM entry, even for an ordinary unprivileged PVH AppVM with no passthrough devices (`!has_arch_pdevs(d)`). While that vCPU runs on a physical core (or SMT sibling sharing L1/L2 caches on CPUs where VMX/SVM honors guest `CR0.CD` for core-level cache fill), hardware cache fill can be suppressed / forced UC, causing severe performance interference or microarchitectural/memory-bus contention on the shared core or package. (On CPUs where `MSR_IA32_VMX_CR0_FIXED1` permits bit 30, VM entry succeeds with `CR0.CD=1`; on CPUs where bit 30 is fixed-0 in VMX, VM entry fails with `EXIT_REASON_INVALID_GUEST_STATE` and crashes the guest.)
    2. **Repeated local `wbinvd()` from driver domains (`sys-net`/`sys-usb`) on Intel VMX even when `iommu_snoop` is true** (`shown`): At `hvm.c:2387-2392`, any HVM/PVH domain with an IOMMU and PCI/IOMEM/IOPORT resources toggling `CR0.CD` `0 -> 1` invokes `vmx_handle_cd()` (`vmx.c:1477-1525`), which unconditionally executes `wbinvd()` (`vmx.c:1512`) on every `0 -> 1` transition without checking `!iommu_snoop` or `X86_FEATURE_XEN_SELFSNOOP` — unlike `vmx_wbinvd_intercept()` (`vmx.c:3865`, which returns early when `iommu_snoop` is true) and unlike the 2025 `memory_type_changed()` fix (`2d779cabdd`, `mtrr.c:805-806`). Because `wbinvd` flushes and invalidates the entire physical CPU cache hierarchy (including shared LLC on x86) for all domains on the socket, a compromised driver domain toggling `CR0.CD` in a tight loop can cause severe host-wide performance degradation / DoS even on snooping VT-d systems where `WBINVD` itself is suppressed.
    3. **Missing architectural `CR0.CD=0, CR0.NW=1` rejection** (`shown`): `hvm_set_cr0()` does not reject `(value & (X86_CR0_CD | X86_CR0_NW)) == X86_CR0_NW` with `#GP(0)` (unlike `svm_vmcb_isvalid()` at `vmcb.c:343`, which explicitly checks `if ( !(cr0 & X86_CR0_CD) && (cr0 & X86_CR0_NW) )`). Writing `CR0` with `NW=1, CD=0` writes an invalid `GUEST_CR0` / `VMCB._cr0` and causes hardware VM-entry failure (`EXIT_REASON_INVALID_GUEST_STATE` on Intel / `VMEXIT_INVALID` on AMD), crashing the guest instead of injecting `#GP(0)` (guest-local architectural bug; no cross-domain impact).

- **Preconditions under Qubes defaults**:
  - Consequence 1 (hardware `CR0.CD=1` in `GUEST_CR0`/`VMCB._cr0`): any HVM or PVH qube (default Qubes AppVM is PVH; `qubesvm.py:840`, `templates/libvirt/xen.xml:33-53`), ring-0 guest kernel code. No special Xen command-line option or XSM override needed. What could not be established from source alone: whether target bare-metal Intel and AMD CPUs honor `GUEST_CR0.CD=1` on VM entry (affecting sibling hyperthreads / memory bandwidth) or ignore `CD` in non-root/SVM mode, and the measured throughput drop on co-scheduled dom0/other-qube workloads.
  - Consequence 2 (unthrottled `wbinvd()` via `CR0.CD` toggle despite `iommu_snoop`): Intel VMX host with IOMMU enabled (Qubes requires VT-d/AMD-Vi for driver domains) and an attacker inside a driver domain such as `sys-net` or `sys-usb` (`has_arch_pdevs(d)` is true). What could not be established from source alone: the measured latency/throughput degradation on dom0 and co-resident qubes from tight-loop `CR0.CD` toggling versus `WBINVD` on Intel bare metal.
  - Consequence 3 (`CD=0, NW=1`): any HVM or PVH qube; guest-self crash only.

- **Decisive observation for a lab test**:
  - On Intel (`perf3bm`) and AMD (`amd1bm`) bare-metal Qubes OS 4.3.2 (KSM off):
    1. From an unprivileged PVH AppVM (no PCI passthrough), write `CR0 |= X86_CR0_CD` (bit 30) from ring 0 and observe (a) whether VM entry succeeds without `#GP` or domain crash, (b) whether memory-access latency inside the guest and on a co-resident workload on the sibling SMT thread or same package degrades sharply, and (c) what `GUEST_CR0` / `VMCB._cr0` holds.
    2. From a PCI-passthrough HVM driver domain (`sys-net` / test passthrough HVM) on Intel with `iommu_snoop=1`, toggle `CR0.CD` `0 -> 1 -> 0` in a loop while measuring dom0/other-qube LLC miss rates and wall-clock latency of a cache-resident benchmark on another core (comparing against toggling `WBINVD`, which `vmx_wbinvd_intercept` suppresses when `iommu_snoop=1`).
    3. From a throwaway PVH/HVM qube, write `CR0` with `NW=1, CD=0` and observe `xl dmesg` for `vmentry failure` / `VMEXIT_INVALID` followed by `domain_crash` instead of `#GP(0)`.

- **Duplicate search**:
  - `git log -L 2284,2292:xen/arch/x86/hvm/hvm.c` and `git log -L 2387,2395:xen/arch/x86/hvm/hvm.c` in newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, dev-qubes 4.23-unstable): unchanged; lines `2284-2291` and `2387-2394` are identical in `HEAD`.
  - `xsa-history.tsv`: XSA-60 (`1c84d04673`, `62652c00ef`, `fce79f8ce9`) modified `hvm_set_cr0` and added `vmx_handle_cd` in 2013–2014; commit `6afff051a2` (2014) removed `!iommu_snoop` from `hvm_set_cr0:2388`; commit `2d779cabdd` (May 2025) restored the `iommu_snoop`/`XEN_SELFSNOOP` gate in `mtrr.c:memory_type_changed()`, but did not update `hvm_set_cr0()` / `vmx_handle_cd()`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `ENTRY-XEN-20261217/reviews.md:26-30` (R3) noted briefly that `CR0.CD` toggles on passthrough domains call `hvm_funcs.handle_cd` doing local `wbinvd` ("same class as the WBINVD intercept"), but did **not** notice that (a) `vmx_wbinvd_intercept` checks `iommu_snoop` whereas `hvm_set_cr0`/`vmx_handle_cd` does not, (b) `CR0.CD` is passed straight into hardware `GUEST_CR0`/`VMCB._cr0` for *all* non-passthrough HVM/PVH qubes, or (c) `CD=0, NW=1` is not rejected. No existing issue, advisory, or PR covers this.

- **Other tree (`r43`)**:
  - `r43` (`xen/arch/x86/hvm/hvm.c:2298-2435`) has the exact same `HVM_CR0_GUEST_RESERVED_BITS`, missing `CD=0,NW=1` check, `hvm_funcs.handle_cd` call without `!iommu_snoop`, and `vmx_update_guest_cr`/`svm_update_guest_cr` passthrough of `CR0.CD`/`CR0.NW` into `GUEST_CR0`/`VMCB._cr0` (the only diff in `hvm_set_cr0` between `r43` and `r44` is `may_defer &= vm_event_is_enabled(v)` and `!paging_mode_hap` -> `paging_mode_shadow`).

- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:hvm_set_cr0 -k 10`:
    - `hvm_set_cr3` (`hvm.c:2406`), `hvm_set_cr4` (`hvm.c:2463`): checked; properly validate against `maxphysaddr` and `hvm_cr4_guest_valid_bits`.
    - `vmx_restore_cr0_cr3` (`vmx.c:993`): dom0 restore only (`hvm_load_cpu_ctxt` also misses `CD=0,NW=1` check at `hvm.c:1049-1051`, dom0-only).
    - `vmx_update_guest_cr` (`vmx.c:1692`) and `svm_update_guest_cr` (`svm.c:107`): both confirmed to propagate `v->arch.hvm.guest_cr[0]` (including `X86_CR0_CD` and `X86_CR0_NW`) unmodified into `GUEST_CR0` / `VMCB._cr0`.
    - `hvmemul_write_cr` (`emulate.c:2335`): delegates CR0 writes directly to `hvm_set_cr0`.
  - `xenidx.py query --tree r44 "guest control register CR0 cache disable CD bit or NW bit handling" -k 10`:
    - `pv/emul-priv-op.c:write_cr` (`796-851`): checked; rejects any CR0 bit change except `X86_CR0_TS` (`if ((val ^ read_cr0()) & ~X86_CR0_TS) break;`), so PV guests (including PV stub domains) are unaffected.
    - `vmx.c:shadow_handle_cd` (`1441-1475`): shadow-paging-only (`CONFIG_SHADOW_PAGING=n` in Qubes).
    - `vmx.c:vmx_handle_cd` (`1477-1525`): confirmed unconditional `wbinvd()` at line `1512` without checking `iommu_snoop` or `X86_FEATURE_XEN_SELFSNOOP`.

- **Optional features / Qubes defaults**:
  - `PVH` / `HVM` virt mode: default for all Qubes AppVMs (`pvh`, `qubes-core-admin/qubes/vm/qubesvm.py:840`) and driver domains (`hvm`, `sys-net`/`sys-usb` with PCI passthrough); guest cannot change its virt mode.
  - `IOMMU` (`is_iommu_enabled(d)` + `has_arch_pdevs(d)`): enabled by default for driver domains (`sys-net`, `sys-usb`) on Qubes (`qubes-core-admin/qubes/vm/qubesvm.py:1666`, `qubes-vmm-xen/1014-libxl-conditionally-allow-PCI-passthrough-on-PV-with.patch`); `iommu_snoop` is enabled by default on x86 VT-d hardware that supports snoop control (`xen/drivers/passthrough/x86/iommu.c:79`); guest cannot change IOMMU flags.
  - `CONFIG_SHADOW_PAGING`: `n` in Qubes (`xen/.config`), so HAP (EPT/NPT) is always used.
  - `Hardware CR0.CD behavior in VMX non-root / SVM guest mode`: `unknown` until measured on target bare-metal Intel/AMD CPUs (some microarchitectures honor `GUEST_CR0.CD=1` as core/thread UC/no-fill; `vmx_handle_cd`'s `wbinvd()` on Intel driver domains is unconditionally executed by Xen itself in VMX root mode).

- **Ratings**:
  - `defect: medium` — `hvm_set_cr0` unconditionally passes `CR0.CD` and `CR0.NW` into hardware `GUEST_CR0`/`VMCB._cr0` (missing `CD=0,NW=1` validation and missing `CD` masking for non-passthrough guests), and calls `vmx_handle_cd` (`wbinvd()`) without checking `iommu_snoop`/`XEN_SELFSNOOP`, inconsistent with `vmx_wbinvd_intercept()` and the 2025 `memory_type_changed()` fix (`2d779cabdd`).
  - `trigger under Qubes defaults: high` — any default PVH/HVM qube can execute `mov %rax, %cr0` with `CR0.CD=1` or `CD=0,NW=1`, and any default Intel driver domain (`sys-net`/`sys-usb`) hits `vmx_handle_cd` -> `wbinvd()` on every `CR0.CD` `0 -> 1` transition. (Real-world host DoS severity requires bare-metal measurement.)

---

## LEAD X44-0036-02 | xen/arch/x86/hvm/hvm.c:2896 | Unbounded accessed-bit `cmpxchg` retry loop in `task_switch_load_seg()` without preemption (known code note from `ENTRY-XEN-20261217`)

- **Path from attacker to line**:
  - Intel VMX: 32-bit protected-mode HVM or PVH guest triggers a hardware task switch (`CALL`/`JMP`/`IRET` via TSS or task gate) -> `vmx_vmexit_handler` (`xen/arch/x86/hvm/vmx/vmx.c:4544-4570`) -> `hvm_task_switch` (`xen/arch/x86/hvm/hvm.c:3023`) -> `task_switch_load_seg` (`hvm.c:3149, 3170-3175`) -> `do { ... } while` loop (`hvm.c:2896-2951`).
  - AMD SVM: 32-bit protected-mode HVM or PVH guest triggers a hardware task switch -> `svm_vmexit_handler` (`xen/arch/x86/hvm/svm/svm.c:2830`) -> `hvm_task_switch` (`hvm.c:3023`) -> `task_switch_load_seg` (`hvm.c:3149, 3170-3175`) -> `do { ... } while` loop (`hvm.c:2896-2951`).

- **What the attacker controls and what goes wrong**:
  - On a multi-vCPU HVM/PVH guest (Qubes default is 2 vCPUs), one vCPU enters `task_switch_load_seg()` to load a code/data segment selector whose GDT/LDT descriptor has the Accessed bit (`0x100`) clear, while one or more sibling vCPUs continuously mutate the upper 32-bit word (`pdesc->b`) of that guest-RAM descriptor (keeping it valid/present with bit `0x100` clear, e.g. toggling the ignored `AVL` bit `0x100000`).
  - Because `task_switch_load_seg()` retries in an unbounded `do { ... } while` loop without checking `hypercall_preempt_check()` / pending softirqs or returning retry to the guest:

    ```c
    // xen/arch/x86/hvm/hvm.c:2896-2951
        do {
            desc = *pdesc;
            ...
        } while ( !(desc.b & 0x100) && /* Ensure Accessed flag is set */
                  writable && /* except if we are to discard writes */
                  (cmpxchg(&pdesc->b, desc.b, desc.b | 0x100) != desc.b) );
    ```

  - Consequences:
    1. **Unbounded in-hypervisor spin without preemption point** (`shown`): Unlike the instruction emulator's `protmode_load_seg()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1023-1044`, fixed in commit `3aaa72b3f1` in 2018 to return `X86EMUL_RETRY` on `X86EMUL_CMPXCHG_FAILED` so the vCPU exits back to softirq/preemption handling), `task_switch_load_seg()` loops directly in Xen.
    2. **Host pCPU stall / soft lockup if sibling vCPUs win every `cmpxchg` race** (`inferred`; **already tested on bare metal in `ENTRY-XEN-20261217` and `ENTRY-XEN-20261217-ver2`**, where live 3-writer bare-metal tests on Intel and AMD showed `cmpxchg` succeeds within microseconds and produced 0 stalls over 1 ms, leading to a downgrade to `[bug:low]` code note).

- **Preconditions under Qubes defaults**:
  - Any HVM or PVH qube with `vcpus >= 2` (Qubes default is `vcpus = 2`, `qubes-core-admin/qubes/vm/qubesvm.py:903`).
  - Guest kernel (ring 0) switches the vCPU to 32-bit protected mode (standard HVM/PVH guests can transition to 32-bit protected mode from 64-bit mode via compatibility mode and clearing `CR0.PG` + `EFER.LME`, or on HVM boot before entering long mode).
  - No special Xen command-line option or XSM change required.

- **Decisive observation for a lab test**:
  - Already executed in prior lanes `ENTRY-XEN-20261217`, `ENTRY-XEN-20261217-ver`, and `ENTRY-XEN-20261217-ver2` on bare-metal Intel and AMD: measure single hardware task-switch VM-exit latency while sibling vCPUs spin rewriting `pdesc->b` (toggling `AVL` with `A=0`) and verify whether a switch can stay trapped in the `cmpxchg` loop for `> 1 ms` or trigger the NMI watchdog. Prior bare-metal runs observed 0 switches exceeding 1 ms.

- **Duplicate search**:
  - `git log -L 2896,2955:xen/arch/x86/hvm/hvm.c` in newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, dev-qubes 4.23-unstable): still present unchanged at lines `2897-2952`.
  - `xsa-history.tsv`: no XSA fixes this retry loop (XSA-191 `04beafa8e6` and XSA-192 `93aa42b85a` fixed segment present/LDTR VM86 bugs in the same function).
  - Tracker grep (`/srv/qubes-lab/tracker`): **already investigated and downgraded** as `LEAD-01` in `work/ENTRY-XEN-20261217/FINDINGS.md:82`, `work/ENTRY-XEN-20261217-ver/SUMMARY.md:12`, and `work/ENTRY-XEN-20261217-ver2/SUMMARY.md:19` (`bug:low`, tracker code note only; not submitted upstream).

- **Other tree (`r43`)**:
  - `r43` (`xen/arch/x86/hvm/hvm.c:2873-3004`) is byte-for-byte identical to `r44` (`2846-2977`).

- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:task_switch_load_seg -k 10`:
    - `protmode_load_seg` (`xen/arch/x86/x86_emulate/x86_emulate.c:836-1067`): checked lines `1023-1044`; already uses single `ops->cmpxchg` and returns `X86EMUL_RETRY` on failure (clean).
    - `load_seg`, `realmode_load_seg`, `svm_load_segs`, `load_segments`, `vmx_set_segment_register`: checked; none have a `cmpxchg` retry loop on guest memory.
  - `xenidx.py query --tree r44 "unbounded cmpxchg retry loop on guest memory descriptor without preemption" -k 10`:
    - `hvmemul_cmpxchg` (`hvm/emulate.c:1723`), `ptwr_emulated_cmpxchg` (`pv/ro-page-fault.c:235`), `do_update_descriptor` (`pv/descriptor-tables.c:288`): checked; none spin in a retry loop on guest memory.

- **Optional features / Qubes defaults**:
  - Multi-vCPU guest (`vcpus = 2` default in `qubes-core-admin/qubes/vm/qubesvm.py:903`; guest cannot raise vCPU count, but 2 vCPUs suffice to attempt the race).
  - Protected-mode 32-bit execution (hardware task switch is invalid in 64-bit mode, but any HVM/PVH ring-0 kernel can transition out of long mode into 32-bit protected mode).

- **Ratings**:
  - `defect: medium` — genuine missing preemption / unbounded retry loop on concurrent guest-writable memory, inconsistent with `protmode_load_seg()` (`3aaa72b3f1`), though practically self-limiting because hardware cache-line arbitration lets `cmpxchg` win quickly.
  - `trigger under Qubes defaults: low` — reachable under Qubes defaults (`vcpus=2`, HVM/PVH), but prior bare-metal Intel and AMD testing (`ENTRY-XEN-20261217-ver` / `-ver2`) confirmed the race does not sustain a measurable host stall (0 stalls > 1 ms).
