# XV-029 variants

For each of the 16 leads I did not refute, I ran `xenidx.py similar` on the lead's function and two `query` runs on r43 describing its pattern (46 runs, top 10 hits each, raw output in the lane's `variants/` folder), then checked the hits in the code. Most hits are the lead functions themselves, generic helpers, or code that bounds its input correctly. I also grepped r43 for the same patterns: indexes of the form `[msr - base]`, gfn bounds built from `maxphysaddr`, and per-CPU caches that skip an MSR write when the cached value matches. One location is new.

## LEAD V-029-01 | xen/arch/x86/cpu/amd.c:238 | CPUID-masking and PSR_ASSOC write caches keep their pre-suspend values across S3, the same gap as tsc_aux

VERDICT V-029-01: code-note

I found this while checking similar code for X43-0025-01. `amd_ctxt_switch_masking()` (amd.c:218-258) and `intel_ctxt_switch_masking()` (intel.c:210 onwards) skip the MSR write when `this_cpu(cpuidmasks)` already holds the value (amd.c:238 and the `LAZY` macro at 244-256; intel.c:230 and 236 onwards). `psr_ctxt_switch_to()` skips the write of `MSR_IA32_PSR_ASSOC` when the new value equals `this_cpu(psr_assoc).val` (psr.c:794). Per-CPU areas survive S3. On resume, `recheck_cpu_features()` (cpuid.c:13-30) runs `identify_cpu()`, which calls `early_init_amd()` or `init_intel()` and then `ctxt_switch_levelling(NULL)`, and that compares against the preserved cache. Nothing invalidates it: acpi/power.c:280-330 resynchronises EFER, SPEC_CTRL, PKRS and XSS, but not these. `psr_assoc_init()` re-reads the PSR MSR only on `CPU_STARTING` (psr.c:1657-1658), which the boot CPU doesn't go through at resume.

Reach: S3 is started by dom0. The masking path runs only on CPUs without CPUID faulting (AMD without CpuidUserDis, Intel before Ivy Bridge), and PSR only with a `psr=` boot option, which Qubes doesn't set.

Effect: after resume, the masking MSRs keep their reset values until a different value is loaded. Xen's default masks are derived from the host's own CPUID values (amd.c:317-349), so under Qubes defaults, with no `cpuid_mask_*` options, PV domains (dom0 and the stub domains) see at most the bits Xen forces or masks change. With `psr=cat`, the boot CPU can run a domain with class of service 0 until the cached value changes. No effect on Xen's own memory.

Newer code: the same in dev-qubes (amd.c:167-203, psr.c:808, no reset in acpi/power.c).

Earlier reports: none. No lane record or tracker item names `cpuidmasks` or `psr_assoc` as a resume problem. XF43-0025 checked pkrs, xss, `last_spec_ctrl`, efer and PSR on AP start only.

## Checked and already recorded

These hits share a lead's pattern and already have an earlier record, so I add no new LEAD for them.

- `svm_msr_read_intercept()`, svm.c:1878: the OSVW MSRs index `osvw.raw[]` with `msr - MSR_AMD_OSVW_ID_LENGTH` and no clamp (pattern of X43-0019-01/02). XV-005 X44-0047-02, code-note.
- `vmce_intel_rdmsr()`/`vmce_intel_wrmsr()`, mce_intel.c: the CTL2 bank index has no clamp. XV-003 V-003-03, code-note.
- `guest_rdmsr_viridian()`/`guest_wrmsr_viridian()`: `crash_param[]` has no clamp. XV-009 V-009-03, a duplicate of X44-0052-01.
- `xrstor()`, xstate.c: the fault retry skips the AMD pointer scrub (pattern of X43-0022-01). XV-007 V-007-02, code-note.
- `svm_invlpga_intercept()`: INVLPGA with ASID 0 (pattern of X43-0024-01). XV-007 V-007-03, code-note. `svm_invlpg()` (svm.c:2359-2363) only takes a new ASID, so it has no such call.
- `init_hygon()`, hygon.c:40: the same unlocked LS_CFG write as X43-0102-01. XV-009 V-009-02, needs-lab.
- `inject_event()`, dm.c:307, and the PV vCPU-mask conversion: `d->vcpu[]` indexed after a bare bound check (pattern of X43-0020-04). XV-003 V-003-05 and V-003-04; XV-012 V-012-11.
- `p2m_switch_domain_altp2m_by_id()`: `altp2m_visible_eptp[]` index without a clamp. XV-013 V-013-01, code-note.
- `vioapic_reset()`/`hpet_reset()` during `hvm_s3_suspend()` (pattern of X43-0019-04). XV-007 V-007-01, needs-lab.
- `p2m_pt_get_entry()`: reads the live entry twice without `read_atomic()` (unlocked p2m walks, X43-0020-01). XV-012 V-012-04, code-note.
- `evtchn_2l_set_pending()`/`evtchn_2l_unmask()` on `dummy_vcpu_info` (2-level bit operations, X43-0019-03). XV-001B V-001B-04, needs-lab.

Checked with no defect: `msixtbl_read()` and `msixtbl_write()` clamp the MSI-X entry index (vmsi.c:406-408, 473-485). `guest_rsvd_bits()` (guest_pt.h:284) builds a byte mask of reserved address bits from `maxphysaddr`, which is correct, and the only gfn bound built that way is the lead itself (hvm.c:4789). `choose_hwdom_vcpu()` (vpmu.c:149) indexes with the physical CPU number, not a guest value. `hvm_girq_dest_2_vcpu_id()` returns a real vCPU id.
