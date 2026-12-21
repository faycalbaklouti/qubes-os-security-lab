# Findings: Chunk X44-0030 (tree r44)

## LEAD X44-0030-01 | xen/arch/x86/hvm/asid.c:69 | hvm_asid_init resets core_asid_generation to 1 on S3 resume and CPU online, causing AMD SVM cross-domain ASID collision without TLB flush

- **Path from attacker to the line**:
  - Host lifecycle trigger (AMD SVM):
    - ACPI S3 resume on CPU 0: `xen/arch/x86/acpi/power.c:301` (`enter_state` -> `hvm_cpu_up()`) -> `xen/arch/x86/include/asm/hvm/hvm.h:597` (`hvm_funcs.cpu_up`) -> `xen/arch/x86/hvm/svm/svm.c:1560-1563` (`svm_cpu_up` -> `_svm_cpu_up(false)`) -> `xen/arch/x86/hvm/svm/svm.c:1536` (`svm_asid_init(c)`) -> `xen/arch/x86/hvm/svm/asid.c:22` (`hvm_asid_init(nasids)`) -> `xen/arch/x86/hvm/asid.c:69,72`.
    - ACPI S3 resume on APs (`k > 0`) or CPU offline/online hotplug: `xen/arch/x86/acpi/power.c:308` (`enable_nonboot_cpus`) -> `xen/common/cpu.c:235` (`cpu_up(cpu)`) -> `xen/common/cpu.c:170` (`__cpu_up`) -> `xen/arch/x86/smpboot.c:222` (`hvm_cpu_up()`) -> `_svm_cpu_up(false)` -> `svm_asid_init(c)` -> `xen/arch/x86/hvm/asid.c:69,72`.
  - Attacker / victim guest execution path after resume or CPU online:
    - Context switch onto pCPU `k`: `xen/arch/x86/domain.c:2149` (`write_ptbase(n)`) -> `xen/arch/x86/mm.c:546` (`switch_cr3_cr4`) -> `xen/arch/x86/flushtlb.c:122` (`hvm_flush_guest_tlbs()`) -> `xen/arch/x86/include/asm/hvm/hvm.h:508` (`hvm_asid_flush_core()`) -> `xen/arch/x86/hvm/asid.c:93` (`++data->core_asid_generation`, advancing `core_asid_generation` without flushing hardware TLB or resetting `next_asid`).
    - Guest VM-entry on AMD SVM: `xen/arch/x86/hvm/svm/svm.c:950-957` (`svm_do_resume`) -> `xen/arch/x86/hvm/svm/entry.S:56` (`svm_vmenter_helper`) -> `xen/arch/x86/hvm/svm/svm.c:983` (`svm_asid_handle_vmrun()`) -> `xen/arch/x86/hvm/svm/asid.c:36` (`hvm_asid_handle_vmenter(p_asid)`) -> `xen/arch/x86/hvm/asid.c:115-135` -> `xen/arch/x86/hvm/svm/asid.c:47-51` -> `xen/arch/x86/hvm/svm/entry.S:104` (`vmrun`).

- **What the attacker controls and what goes wrong**:
  - `xen/arch/x86/hvm/asid.c:51-73` unconditionally resets the per-CPU ASID generation counter and allocator back to `1` every time `hvm_asid_init()` runs:
    ```c
    void hvm_asid_init(unsigned int nasids)
    {
        ...
        /* Zero indicates 'invalid generation', so we start the count at one. */
        data->core_asid_generation = 1;

        /* Zero indicates 'ASIDs disabled', so we start the count at one. */
        data->next_asid = 1;
    }
    ```
  - On AMD SVM, `svm_cpu_down()` (`xen/arch/x86/hvm/svm/svm.c:102-105`) only clears `EFER_SVME` and does not clear any vCPU's `launch_core` or flush any vCPU's `n1asid`:
    ```c
    static void cf_check svm_cpu_down(void)
    {
        write_efer(read_efer() & ~EFER_SVME);
    }
    ```
    (Unlike Intel VMX, where `vmx_cpu_down()` at `xen/arch/x86/hvm/vmx/vmcs.c:827-829` clears all active VMCSes on `active_vmcs_list` and sets `active_cpu = -1`, forcing `vmx_do_resume()` at `vmcs.c:1906` to call `hvm_asid_flush_vcpu(v)`.)
  - On AMD SVM, `svm_do_resume()` (`xen/arch/x86/hvm/svm/svm.c:950-957`) flushes a vCPU's ASID only if `launch_core != smp_processor_id()`:
    ```c
        if ( v->arch.hvm.svm.launch_core != smp_processor_id() )
        {
            v->arch.hvm.svm.launch_core = smp_processor_id();
            hvm_migrate_timers(v);
            hvm_migrate_pirqs(v);
            /* Migrating to another ASID domain.  Request a new ASID. */
            hvm_asid_flush_vcpu(v);
        }
    ```
  - During ACPI S3 suspend (`xen/arch/x86/acpi/power.c:191-204`), `freeze_domains()` pauses all domains and `scheduler_disable()` disables scheduling before `disable_nonboot_cpus()` and `hvm_cpu_down()`. Thus a vCPU `vA` of domain A that last ran on pCPU `k` (especially pCPU 0, or any AP `k` to which it is later rescheduled before running elsewhere) retains `vA->arch.hvm.svm.launch_core == k` and its pre-S3 `(vA->arch.hvm.n1asid.generation = G_old, vA->arch.hvm.n1asid.asid = A_old)` across S3 resume (and likewise for an idle/blocked vCPU across CPU `k` offline/online, where `xen/common/percpu.c:85-88` also frees and re-zeroes the per-CPU area).
  - After S3 resume or CPU online, `data->core_asid_generation` restarts at `1` and `data->next_asid` restarts at `1`. Normal context switches (`write_ptbase` -> `switch_cr3_cr4` -> `hvm_asid_flush_core`) increment `core_asid_generation` (`1, 2, 3, ...`) without flushing hardware TLB entries; hardware TLB flush (`TLB_CTRL_FLUSH_ALL`) only occurs when `hvm_asid_handle_vmenter` allocates `asid == 1` (`asid.c:135`, every `max_asid` = `32767` allocations on Zen CPUs). An untrusted HVM/PVH guest `vB` running on pCPU `k` drives `core_asid_generation` and `next_asid` forward through normal scheduling/yields and TLB/ASID flushes.
  - When `data->core_asid_generation` reaches `G_old` while `vA` is scheduled on pCPU `k`:
    - `svm_do_resume()` sees `vA->arch.hvm.svm.launch_core == k` and skips `hvm_asid_flush_vcpu(vA)` (`shown`).
    - `hvm_asid_handle_vmenter(&vA->arch.hvm.n1asid)` (`asid.c:115-116`) matches `read_atomic(&asid->generation) == data->core_asid_generation` (`G_old == G_old`) and returns `0` (`need_flush = false`) without allocating a new ASID (`shown`).
    - `svm_asid_handle_vmrun()` (`svm/asid.c:47-51`) loads `vmcb->asid = A_old` with `vmcb->tlb_control = TLB_CTRL_NO_FLUSH` (`shown`).
  - Consequences:
    - **Cross-domain ASID reuse without TLB flush (`shown`)**: If `A_old < data->next_asid`, another domain `vB` has already used `ASID = A_old` since the last `TLB_CTRL_FLUSH_ALL` and left live `(ASID = A_old, GVA -> Domain B HPA)` entries in the pCPU TLB; `vA` then executes `VMRUN` with `ASID = A_old` and `TLB_CTRL_NO_FLUSH`. Conversely, if `A_old >= data->next_asid` (with `A_old >= 2`), `vA` executes with `ASID = A_old` (populating TLB entries pointing to Domain A's physical RAM) and a later `hvm_asid_handle_vmenter` for `vB` allocates `data->next_asid++ == A_old` with `need_flush = false` (`A_old != 1`) and `TLB_CTRL_NO_FLUSH`.
    - **Cross-domain memory read/write via stale NPT TLB translations (`inferred`)**: Under AMD SVM Nested Paging, guest TLB entries are tagged by `(ASID, GVA)` rather than `nCR3`; executing two domains with distinct NPT roots under the same hardware ASID without a TLB flush permits one domain's memory accesses to translate through the other domain's cached `(GVA -> HPA)` TLB entries (breaking inter-domain memory isolation).

- **Preconditions under Qubes defaults**:
  - Host CPU is AMD with SVM and ASIDs enabled (Intel VMX is not affected because `vmx_cpu_down()` clears `active_vmcs_list` and sets `active_cpu = -1`).
  - Both attacker and victim are HVM or PVH qubes (all Qubes AppVMs are PVH; `sys-net`/`sys-usb` are HVM).
  - XSM is off (dummy policy; irrelevant because no hypercall privilege check is involved).
  - Requires at least one host ACPI S3 suspend/resume cycle (routine laptop sleep/wake initiated by user/dom0) or a dom0 CPU offline/online cycle while the victim domain exists.
  - Victim vCPU `vA` must remain on (or return to) its pre-S3 `launch_core` and not execute a VM-entry there before `core_asid_generation` climbs from `1` back to `vA`'s saved `G_old` (most easily satisfied when `vA` is an idle background qube such as `vault`, or when `G_old` was small after boot or a previous S3 resume).
  - Could not establish by source review alone: how quickly `G_old` is reached in practice on a specific AMD Qubes workload, and whether any microarchitectural TLB flush side effect on specific AMD microarchitectures occurs during `context_switch` (architecturally, host CR3 writes flush only ASID 0).

- **Decisive observation for a lab test**:
  - On an AMD SVM Qubes host (or nested SVM VM) with two PVH/HVM domains A and B pinned to CPU 0: record `vA->arch.hvm.n1asid.{generation,asid}` and `vA->arch.hvm.svm.launch_core` before an ACPI S3 suspend/resume (or offline/online of pCPU 1 with `vA` blocked on pCPU 1). After resume/online, confirm `per_cpu(hvm_asid_data, cpu).core_asid_generation` restarted at `1` while `vA` still holds `launch_core == cpu` and its old `(G_old, A_old)`. Advance `core_asid_generation` to `G_old` while domain B obtains `ASID == A_old`, then observe via Xen trace/instrumentation or page-contents check that `vA` and `vB` both execute `VMRUN` on the same pCPU with identical `vmcb->asid == A_old` and `vmcb->tlb_control == TLB_CTRL_NO_FLUSH` without any intervening `TLB_CTRL_FLUSH_ALL` / `TLB_CTRL_FLUSH_ASID`, and verify whether stale TLB translations from one domain are observed by the other.

- **Duplicate search**:
  - Upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, `4.23-unstable`): `git show HEAD:xen/arch/x86/hvm/asid.c` lines 68-73 are identical to `r44` (`data->core_asid_generation = 1; data->next_asid = 1;`), unfixed. `git log -s -L 51,73:xen/arch/x86/hvm/asid.c` identifies commit `2f5d40aab98f` (2011-01-07, `"x86 asid: Do not check for per-cpu asid state being already initialised"`), which removed the re-init check based on the false assumption that all vCPUs migrate off a downed CPU and flush their generation stamp; commit `b58ebec511` (2025-08-06) only polished log messages and `g_disabled`.
  - `xsa-history.tsv`: `-` for `xen/arch/x86/hvm/asid.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero hits for this issue (only `EXP-U56` diff logs and `xen-devel` mail index entries for commit `b58ebec511`).

- **Comparison with r43**:
  - `r43` (`xen/arch/x86/hvm/asid.c:51-71`, `xen/arch/x86/hvm/svm/svm.c:101-104,986-992`) has the exact same bug: `hvm_asid_init` sets `data->core_asid_generation = 1; data->next_asid = 1;` unconditionally, `svm_cpu_down` only clears `EFER_SVME`, and `svm_do_resume` flushes ASID only when `launch_core != smp_processor_id()`. The only r43->r44 diff in `asid.c` is commit `b58ebec511` (`nasids` type and `g_disabled` printk polish).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/hvm/asid.c:hvm_asid_init -k 12`: checked `svm_asid_init` (`svm/asid.c:14-23`), `svm_asid_handle_vmrun` (`svm/asid.c:29-52`), `hvm_asid_flush_core` (`asid.c:86-103`), `hvm_asid_handle_vmenter` (`asid.c:105-140`), `hvm_asid_flush_vcpu_asid` (`asid.c:75-78`), `hvm_asid_flush_vcpu` (`asid.c:80-84`), `hvm_vcpu_initialise` (`hvm.c:1611-1687`). Confirmed `_vmx_cpu_up` (`vmcs.c:781`) calls `hvm_asid_init` as well, but VMX is protected by `vmx_cpu_down` (`vmcs.c:817-836`) clearing `active_vmcs_list` (`active_cpu = -1`).
  - `xenidx.py query --tree r44 "reset per-CPU generation counter or ASID state on CPU online or S3 resume" -k 12`: checked `hvm_s3_resume` (`hvm.c:4076-4086`, guest S3 only), `vcpu_reset` (`common/domain.c:1815-1846`, resets `is_initialised` not ASID), `hvm_vcpu_reset_state` (`hvm.c:3961-4038`, calls `paging_update_paging_modes` which updates CR3/ASID), `arch_vcpu_reset` (`arch/x86/domain.c:1647-1661`), and `xen/common/percpu.c:72-101` (`cpu_percpu_callback` frees per-CPU areas on non-S3 `CPU_DEAD`, meaning a fix for CPU hotplug must also invalidate SVM vCPUs' `launch_core` / ASIDs rather than only preserving per-CPU `core_asid_generation`).

- **Optional features / parameters**:
  - Xen command-line `asid` (`opt_asid_enabled`, `xen/arch/x86/hvm/asid.c:17-18`): default `true`; Qubes (`qubes-vmm-xen`, `qubes-core-admin`) does not override `asid=0`; guest cannot change it.
  - AMD SVM hardware ASID support (`cpuid(0x8000000a).ebx > 1`, `!AMD_ERRATUM_170`): default on on all modern AMD CPUs (e.g., Zen 2-5); guest cannot change it.
  - Host ACPI S3 suspend (`CONFIG_SYSTEM_SUSPEND=y` in `xen/.config`): default on; initiated by dom0/user, not directly by a guest.
  - CPU hotplug (`XENPF_cpu_offline`/`online`): dom0-only; not guest-controllable.

- **Ratings**:
  - `defect: high` - `hvm_asid_init` breaks the documented monotonic-generation invariant on every S3 resume and CPU online while AMD SVM fails to clear `launch_core` or flush vCPU ASIDs, directly causing two different domains to share a hardware ASID with `TLB_CTRL_NO_FLUSH`.
  - `trigger under Qubes defaults: medium` - ASIDs and PVH/HVM domains are enabled by default and S3 sleep/wake is common on Qubes laptops, but exploitation requires an AMD SVM host, a user/dom0 S3 cycle (or CPU offline/online), and matching the victim's saved `core_asid_generation` before the victim wakes on that core.

---

## LEAD X44-0030-02 | xen/arch/x86/hvm/domain.c:268 | arch_set_info_hvm_guest enables CR4.PKE without setting X86_XCR0_PKRU in xcr0_accum, leaking and sharing hardware PKRU across domains (XSA-220 bypass)

- **Path from attacker to the line**:
  - Untrusted HVM or PVH guest (any qube with `vcpus >= 2`, Qubes default) calls `HYPERVISOR_vcpu_op(VCPUOP_initialise, vcpuid, &ctx)`:
    - 64-bit guest: `xen/arch/x86/domain.c:1672` (`do_vcpu_op`) -> `xen/common/domain.c:2159-2163` (`common_vcpu_op`) -> `xen/arch/x86/domain.c:1629-1638` (`arch_initialise_vcpu`) -> `xen/arch/x86/hvm/domain.c:103,268-287` (`arch_set_info_hvm_guest`).
    - 32-bit compat guest: `xen/common/compat/domain.c:50-64` (`compat_common_vcpu_op`) -> `xen/arch/x86/hvm/domain.c:103,268-287` (`arch_set_info_hvm_guest`).
  - Guest then starts the vCPU with `HYPERVISOR_vcpu_op(VCPUOP_up, vcpuid, NULL)` (`xen/common/domain.c:2177-2185`), which schedules `v` via `xen/arch/x86/domain.c:2136` (`__context_switch` -> `vcpu_restore_fpu`) -> `xen/arch/x86/i387.c:175-180` (`fpu_xrstor`) -> `xen/arch/x86/i387.c:31-35`.

- **What the attacker controls and what goes wrong**:
  - The guest controls `ctx->cpu_regs.x86_64.cr4` (or `x86_32.cr4`), copied from guest memory and stored into `v->arch.hvm.guest_cr[4]` (`domain.c:201,252`).
  - At `xen/arch/x86/hvm/domain.c:268-287`:
    ```c
        valid = hvm_cr4_guest_valid_bits(d);
        if ( v->arch.hvm.guest_cr[4] & ~valid )
        {
            gprintk(XENLOG_ERR, "Bad CR4 %#lx (valid %#lx, rejected %#lx)\n",
                    v->arch.hvm.guest_cr[4], valid,
                    v->arch.hvm.guest_cr[4] & ~valid);
            return -EINVAL;
        }
        ...
        hvm_update_guest_cr(v, 4);
    ```
  - On any host CPU with PKU (`p->feat.pku == 1`), `hvm_cr4_guest_valid_bits(d)` (`xen/arch/x86/hvm/hvm.c:1017`) includes `X86_CR4_PKE`, so `arch_set_info_hvm_guest()` accepts `X86_CR4_PKE` and writes it directly into hardware `GUEST_CR4` (`xen/arch/x86/hvm/vmx/vmx.c:1820`) or `vmcb->cr4` (`xen/arch/x86/hvm/svm/svm.c:153`).
  - However, `arch_set_info_hvm_guest()` never sets `X86_XCR0_PKRU` in `v->arch.xcr0_accum`, which remains `0` from `xstate_alloc_save_area()` (`xen/arch/x86/xstate.c:573`).
  - Contrast `hvm_set_cr4()` (`xen/arch/x86/hvm/hvm.c:2535-2554`, added by XSA-220 commit `de20bb6c4f65`):
    ```c
        /*
         * {RD,WR}PKRU are not gated on XCR0.PKRU and hence an oddly behaving
         * guest may enable the feature in CR4 without enabling it in XCR0. We
         * need to context switch / migrate PKRU nevertheless.
         */
        if ( (value & X86_CR4_PKE) && !(v->arch.xcr0_accum & X86_XCR0_PKRU) )
        {
            int rc = handle_xsetbv(XCR_XFEATURE_ENABLED_MASK,
                                   get_xcr0() | X86_XCR0_PKRU);
    ```
    VMX traps `MOV CR4` writes to `X86_CR4_PKE` (`vmx.c:1834`) and SVM traps all `MOV CR4` writes (`vmcb.c:80`) specifically so `hvm_set_cr4()` enforces this invariant, but `VCPUOP_initialise` bypasses `hvm_set_cr4()` completely on both VMX and SVM.
  - On context switch to `v`, `fpu_xrstor()` (`xen/arch/x86/i387.c:31-35`) executes:
    ```c
        ok = set_xcr0(v->arch.xcr0_accum | XSTATE_FP_SSE);
        ASSERT(ok);
        xrstor(v, mask);
        ok = set_xcr0(v->arch.xcr0 ?: XSTATE_FP_SSE);
    ```
    Because `v->arch.xcr0_accum == 0`, `XCR0` is set to `XSTATE_FP_SSE` (`0x3`, bit 9 `X86_XCR0_PKRU` clear). `XRSTOR` computes `RFBM = XSTATE_ALL & XCR0 = 0x3` and skips component 9 (`PKRU`), leaving the hardware `PKRU` register untouched. Likewise `fpu_xsave()` (`xen/arch/x86/i387.c:120-122`) skips saving `PKRU` on switch-out. Neither `idle` (`arch/x86/domain.c:2108,2125`) nor PV dom0 (which clears `X86_CR4_PKE` in `pv/domain.c:189` and normally lacks `X86_XCR0_PKRU` in `xcr0_accum`) scrubs hardware `PKRU`.
  - Neither VMX nor SVM intercepts `RDPKRU` or `WRPKRU`, and both instructions execute whenever `GUEST_CR4.PKE == 1` regardless of `XCR0.PKRU`.
  - Consequences:
    - **Cross-domain hardware `PKRU` information leak (`shown`)**: When `v` is scheduled on a pCPU after any other HVM/PVH domain that used `PKRU` (even with `idle` or PV dom0 running in between), `v` executes `RDPKRU` and directly reads the other domain's 32-bit `PKRU` register value.
    - **Zero-noise 32-bit cross-domain covert channel (`shown`)**: Two untrusted HVM/PVH domains whose APs are initialized with `CR4.PKE` via `VCPUOP_initialise` (leaving `xcr0_accum & X86_XCR0_PKRU == 0`) can pass arbitrary 32-bit values across domain isolation boundaries via `WRPKRU` and `RDPKRU` on the same pCPU.
    - **Missing save/restore and migration of guest `PKRU` state (`shown`)**: `fpu_xsave()` (`i387.c:120`) and `hvm_save_cpu_xsave_states()` (`hvm.c:1243`) omit `PKRU` whenever `v->arch.xcr0_accum` lacks `X86_XCR0_PKRU`, and Xen's own page-table walker (`guest_walk.c:407`) calls `rdpkru()` reading the unscrubbed hardware register. (Note: PV dom0 and Xen itself are not faulted by attacker `WRPKRU`, because `pv_make_cr4` clears `X86_CR4_PKE` at `pv/domain.c:189` and Xen kernel pages are supervisor pages.)

- **Preconditions under Qubes defaults**:
  - Host CPU supports PKU (Intel Skylake-X/Ice Lake/Tiger Lake/Alder Lake/Raptor Lake/etc., AMD Zen 3/4/5).
  - Attacker is any untrusted PVH or HVM qube with `vcpus >= 2` (default `vcpus = 2` for Qubes AppVMs and HVMs).
  - No special config, no nested HVM, no PCI passthrough, and no dom0 action required; XSM dummy policy permits `VCPUOP_initialise` on the caller's own vCPUs.
  - Nothing major left unestablished in source; only needs live confirmation on a PKU-capable Intel or AMD host.

- **Decisive observation for a lab test**:
  - On a PKU-capable Intel or AMD Qubes host, pin two PVH or HVM qubes (A and B) to the same pCPU. Domain A enables PKU normally and writes a distinct non-zero 32-bit pattern (e.g., `0x55555550`) with `WRPKRU`. Domain B initializes vCPU 1 via `VCPUOP_initialise` with `cr4` containing `X86_CR4_PKE` (without executing `XSETBV` or `MOV CR4`), brings vCPU 1 up with `VCPUOP_up`, and executes `RDPKRU`. Observe that Domain B's `RDPKRU` returns Domain A's 32-bit `PKRU` pattern rather than `0`, and that `WRPKRU` from Domain B's vCPU 1 is observed by another domain's similarly initialized vCPU via `RDPKRU`.

- **Duplicate search**:
  - Upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, `4.23-unstable`): `git show HEAD:xen/arch/x86/hvm/domain.c` lines 271-291 are unchanged from `r44` and still do not update `v->arch.xcr0_accum` for `X86_CR4_PKE`. `git log -s -L 2535,2555:xen/arch/x86/hvm/hvm.c` confirms XSA-220 (`de20bb6c4f65`, 2017-06-20) patched only `hvm_set_cr4()`.
  - `xsa-history.tsv`: `-` for `xen/arch/x86/hvm/domain.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero reports of this bug. Notably, `/srv/qubes-lab/tracker/audit/tcb/novel-microarchitectural-flaws-qubes-xen.md:224` marked PKRU isolation `"Verified Clean"` after checking only `hvm_set_cr4()` (`hvm.c:2540`), missing `arch_set_info_hvm_guest()`.

- **Comparison with r43**:
  - `r43` (`xen/arch/x86/hvm/domain.c:268-287`, `xen/arch/x86/i387.c:32,145`, `xen/include/public/arch-x86/cpufeatureset.h:221`) has the exact same vulnerable code.

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/hvm/domain.c:arch_set_info_hvm_guest -k 12`:
    - `hvm_load_cpu_ctxt` (`xen/arch/x86/hvm/hvm.c:1058-1224`): dom0-only restore/migration path; also validates `ctxt.cr4` against `hvm_cr4_guest_valid_bits(d)` without checking/setting `v->arch.xcr0_accum |= X86_XCR0_PKRU` (normally paired with `hvm_load_cpu_xsave_states`, and dom0 is trusted).
    - `arch_set_info_guest` (`xen/arch/x86/domain.c:1122-1623`): PV-only; safe because `pv_make_cr4` (`pv/domain.c:189`) clears `X86_CR4_PKE`.
    - `hvm_set_info_guest` (`hvm.c:459-465`) / `vmx_set_info_guest` (`vmx.c:2160-2186`): does not modify CR4.
  - `xenidx.py query --tree r44 "set guest CR4 PKE without updating xcr0_accum PKRU extended state" -k 12`:
    - `hvm_set_cr4` (`hvm.c:2463-2557`): properly enforces `X86_XCR0_PKRU` in `v->arch.xcr0_accum` (`hvm.c:2540-2554`).
    - `pv_make_cr4` (`pv/domain.c:185-231`): strips `X86_CR4_PKE` for all PV domains.
    - Checked `MSR_PKRS` (`X86_CR4_PKS`) as a related feature: explicitly context-switched on VMX (`vmx.c:736,762`) independent of `xcr0_accum`, so not vulnerable to the same omission.

- **Optional features / parameters**:
  - Guest `PKU` CPUID feature (`XEN_X86_FEATURE_PKU`): default ON for all HAP HVM/PVH guests on PKU-capable hosts (`xen/include/public/arch-x86/cpufeatureset.h:224 /*H` and `qubes-core-admin/templates/libvirt/xen.xml:24` `<cpu mode='host-passthrough'>`, which disables only `vmx`, `svm`, and Ivy Bridge `rdrand`); guest cannot enable it if host lacks PKU.
  - Guest `vcpus`: default `2` in `qubes-core-admin/qubes/vm/qubesvm.py:903` (`default_with_template("vcpus", 2, active=False)`) and `templates/libvirt/xen.xml:20`, giving every default qube an uninitialized vCPU 1 at boot; HVM guests can also re-uninitialize secondary vCPUs via vLAPIC INIT IPI.

- **Ratings**:
  - `defect: high` - Direct, deterministic bypass of XSA-220 allowing an unprivileged HVM/PVH guest to enable `CR4.PKE` without `X86_XCR0_PKRU` in `v->arch.xcr0_accum`, breaking hardware `PKRU` isolation between domains.
  - `trigger under Qubes defaults: high` - Every default PVH AppVM and HVM qube (`vcpus = 2`, `PKU` exposed by default on modern Intel/AMD CPUs) can trigger it directly via `VCPUOP_initialise` + `VCPUOP_up` with no host/dom0 preconditions.

---

## LEAD X44-0030-03 | xen/arch/x86/hvm/domain.c:199 | arch_set_info_hvm_guest mutates guest_cr[0] before CR4/EFER/CR3 error returns, causing shadow-mode put_page(mfn 0) via vLAPIC SIPI

- **Path from attacker to the line**:
  - Step 1 (failing `VCPUOP_initialise`): Untrusted HVM guest calls `HYPERVISOR_vcpu_op(VCPUOP_initialise, vcpuid, &ctx)` -> `common_vcpu_op` (`xen/common/domain.c:2163`) -> `arch_initialise_vcpu` (`xen/arch/x86/domain.c:1638`) or `compat_common_vcpu_op` (`xen/common/compat/domain.c:64`) -> `arch_set_info_hvm_guest` (`xen/arch/x86/hvm/domain.c:103`), passing `cr0` with `X86_CR0_PG` set together with an invalid `cr4` (or invalid `efer`, or invalid shadow `cr3`).
  - Step 2 (vLAPIC SIPI): Untrusted HVM guest sends a Startup IPI to the still-uninitialized vCPU `v` -> `vlapic_accept_irq` / `vlapic_init_sipi_action` -> `hvm_vcpu_reset_state(v, ...)` (`xen/arch/x86/hvm/hvm.c:3961-3976`).

- **What the attacker controls and what goes wrong**:
  - In `xen/arch/x86/hvm/domain.c:199-202` (`VCPU_HVM_MODE_32B`) and `domain.c:250-253` (`VCPU_HVM_MODE_64B`), `arch_set_info_hvm_guest()` overwrites `v->arch.user_regs`, `v->arch.hvm.guest_cr[0,3,4]`, and `v->arch.hvm.guest_efer` before validating `cr4` (`domain.c:268-275`), `efer` (`domain.c:277-283`), or shadow `cr3` (`domain.c:290-304`):
    ```c
        v->arch.hvm.guest_cr[0] = regs->cr0;
        v->arch.hvm.guest_cr[3] = regs->cr3;
        v->arch.hvm.guest_cr[4] = regs->cr4;
        v->arch.hvm.guest_efer  = regs->efer;
    ...
    if ( v->arch.hvm.guest_cr[4] & ~valid )
    {
        ...
        return -EINVAL;
    }

    errstr = hvm_efer_valid(v, v->arch.hvm.guest_efer, -1);
    if ( errstr )
    {
        ...
        return -EINVAL;
    }

    hvm_update_guest_cr(v, 0);
    hvm_update_guest_cr(v, 3);
    hvm_update_guest_cr(v, 4);
    hvm_update_guest_efer(v);

    if ( hvm_paging_enabled(v) && paging_mode_shadow(v->domain) )
    {
        struct page_info *page = get_page_from_gfn(v->domain,
                                 v->arch.hvm.guest_cr[3] >> PAGE_SHIFT,
                                 NULL, P2M_ALLOC);
        if ( !page )
        {
            gprintk(XENLOG_ERR, "Invalid CR3: %#lx\n",
                    v->arch.hvm.guest_cr[3]);
            return -EINVAL;
        }

        v->arch.guest_table = pagetable_from_page(page);
    }
    ```
  - When any of the checks at lines `274`, `282`, or `300` returns `-EINVAL`, `v->is_initialised` remains `0`, `v->arch.guest_table` remains `pagetable_null()` (`mfn = 0`), **but `v->arch.hvm.guest_cr[0]` now has `X86_CR0_PG` set**.
  - When the guest subsequently sends a vLAPIC SIPI to `v`, `hvm_vcpu_reset_state()` (`xen/arch/x86/hvm/hvm.c:3968-3976`) sees `!v->is_initialised` and executes:
    ```c
    if ( paging_mode_shadow(d) )
    {
        if ( v->arch.hvm.guest_cr[0] & X86_CR0_PG )
            put_page(pagetable_get_page(v->arch.guest_table));
        v->arch.guest_table = pagetable_null();
    }
    ```
  - Also note related validation gaps in the same block: `domain.c:265-266` sets `EFER_LMA` unconditionally whenever `EFER_LME` is set (even if `CR0.PG == 0` in `VCPU_HVM_MODE_32B`) and passes `cr0_pg = -1` to `hvm_efer_valid()` (`domain.c:277`), and `regs->cr0` / `regs->cr3` are not checked against `HVM_CR0_GUEST_RESERVED_BITS` / `maxphysaddr` (though on HAP-only builds those cause only `domain_crash()` of the calling domain on VM-entry).
  - Consequences:
    - **Shadow-mode page refcount underflow / host `BUG()` crash (`shown` on `CONFIG_SHADOW_PAGING=y` builds)**: `hvm_vcpu_reset_state()` calls `put_page(mfn_to_page(0))` on `pagetable_null()`, underflowing MFN 0's reference count or tripping `BUG()` in `put_page()`.
    - **On Qubes defaults (`CONFIG_SHADOW_PAGING` off, HAP only) (`shown`)**: `paging_mode_shadow(d)` compiles to `false`, so `hvm_vcpu_reset_state()` skips `put_page()` and overwrites `guest_cr[0,3,4]` and `guest_efer`; no host crash or cross-domain impact occurs under Qubes defaults.

- **Preconditions under Qubes defaults**:
  - **Not reachable under Qubes OS defaults**: both `r44` and `r43` Qubes hypervisor configs have `# CONFIG_SHADOW_PAGING is not set` (`xen/.config:28`), so `paging_mode_shadow(d)` is compile-time `false`.
  - Reachable on upstream/non-Qubes Xen builds with `CONFIG_SHADOW_PAGING=y` for any shadow-mode HVM guest with `vcpus >= 2`.

- **Decisive observation for a lab test**:
  - Not applicable on Qubes stock hypervisor (`CONFIG_SHADOW_PAGING=n`). On a `CONFIG_SHADOW_PAGING=y` Xen build running a shadow-mode HVM guest with 2 vCPUs, call `VCPUOP_initialise` on vCPU 1 with `VCPU_HVM_MODE_64B`, `cr0 = X86_CR0_PG | X86_CR0_PE`, and an invalid `cr4` bit (expect `-EINVAL`), then send a vLAPIC SIPI to vCPU 1 and observe `hvm_vcpu_reset_state()` calling `put_page(mfn_to_page(0))` (refcount underflow / Xen crash).

- **Duplicate search**:
  - Upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, `4.23-unstable`): `git show HEAD:xen/arch/x86/hvm/domain.c` lines 250-307 still mutate `guest_cr[0]` before the error returns at lines 277, 285, and 303, unfixed.
  - `xsa-history.tsv`: `-` for `xen/arch/x86/hvm/domain.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `ENTRY-XEN-20261217/FINDINGS.md:101` noted unchecked CR0/CR3 reserved bits causing own-domain `domain_crash()` on VM-entry, but did not report this error-path partial-mutation / shadow `put_page(mfn 0)` bug.

- **Comparison with r43**:
  - `r43` (`xen/arch/x86/hvm/domain.c:199,250,268-304`) has the exact same bug (using `!paging_mode_hap(v->domain)` instead of `paging_mode_shadow(v->domain)` at line 290; `CONFIG_SHADOW_PAGING` is likewise disabled in `r43` Qubes `xen/.config:28`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/hvm/domain.c:arch_set_info_hvm_guest -k 12` and `xenidx.py query --tree r44 "set guest cr0 cr4 efer before validation checks leaving partial state on error" -k 12`:
    - `hvm_load_cpu_ctxt` (`xen/arch/x86/hvm/hvm.c:1045-1122`): validates `ctxt.cr0`, `ctxt.cr4`, `ctxt.msr_efer`, and `ctxt.cr3` on the local `ctxt` struct *before* mutating `v->arch` (`hvm_funcs.load_cpu_ctxt`), so it does not have the same partial-mutation bug.
    - `hvm_set_cr0` (`hvm.c:2265-2404`) and `hvm_set_cr4` (`hvm.c:2463-2557`): validate `value` before calling `hvm_update_cr`, so clean.

- **Optional features / parameters**:
  - `CONFIG_SHADOW_PAGING`: disabled in Qubes OS (`# CONFIG_SHADOW_PAGING is not set` in both `r44` and `r43` `xen/.config:28`, `qubes-vmm-xen`); guest cannot change it.
  - `vcpus >= 2`: default `2` in Qubes (`qubes-core-admin/qubes/vm/qubesvm.py:903`).

- **Ratings**:
  - `defect: high` - Mutating `v->arch.hvm.guest_cr[0]` before error returns breaks the `CR0.PG => valid v->arch.guest_table` invariant assumed by `hvm_vcpu_reset_state()`, causing `put_page(mfn_to_page(0))` (host crash / page refcount underflow) on `CONFIG_SHADOW_PAGING=y` builds.
  - `trigger under Qubes defaults: low` - Unreachable on stock Qubes OS hypervisors because `CONFIG_SHADOW_PAGING` is compiled out (`# CONFIG_SHADOW_PAGING is not set`); on HAP-only Qubes builds the remaining missing CR0/CR3/EFER.LMA checks only crash the calling guest.
