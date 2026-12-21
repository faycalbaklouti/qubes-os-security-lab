# Summary: XF44-0049 (Chunk X44-0049)

## Scope & Counts

Chunk `X44-0049` (tree `r44`, class `G`, 1,218 lines):
- `xen/arch/x86/hvm/svm/svm.h` (lines 1-108, 3 functions)
- `xen/arch/x86/hvm/svm/vmcb.c` (lines 1-479, 11 functions)
- `xen/arch/x86/hvm/svm/vmcb.h` (lines 1-631, 53 macro-expanded VMCB accessors)

Function verdict counts (`LEDGER.tsv`, verified with `ledger_check.py`: `OK X44-0049 rows=67`):
- Total functions: 67
- `clean`: 60
- `lead`: 2 (`construct_vmcb`, `svm_vmcb_dump`)
- `unreachable`: 4 (`svm_invlpga`, `svm_vmcb_isvalid`, `vmcb_dump`, `setup_vmcb_dump`)
- `not-built`: 1 (`build_assertions`)

## Leads by Confidence

1. **High (`defect: high`, `trigger under Qubes defaults: high`) — `LEAD X44-0049-01` (`xen/arch/x86/hvm/svm/vmcb.c:74`):** `construct_vmcb()` leaves VMCB `_general3_intercepts` bits 0 (`INVLPGB`), 1 (`INVLPGB_ILLEGAL`), 3 (`MCOMMIT`), and 4 (`TLBSYNC`) clear (setting only bit 5 `GENERAL3_INTERCEPT_BUS_LOCK`). Because Xen allocates SVM ASIDs independently per physical CPU (`xen/arch/x86/hvm/asid.c:49`), any default HVM or PVH qube kernel on AMD Zen 3+ hardware can execute unintercepted `INVLPGB` and `TLBSYNC` instructions that broadcast hardware TLB invalidations using its local `vmcb->_asid`, invalidating TLB entries of unrelated HVM/PVH qubes sharing that numeric ASID on other pCPUs and generating unthrottled host-wide fabric broadcasts. Present in both `r44` (Xen 4.22.0), `r43` (Xen 4.19.6), and upstream Xen 4.23-unstable (`119f9b8f47`).
2. **Low trigger / clear dom0-path bug (`defect: medium`, `trigger under Qubes defaults: low`) — `LEAD X44-0049-02` (`xen/arch/x86/hvm/svm/vmcb.c:254`):** `svm_vmcb_dump()` checks `if ( vmcb == curr->arch.hvm.svm.vmcb )` without checking `is_hvm_vcpu(curr)`, reading an inactive union member overlapping `struct pv_vcpu` (`xen/arch/x86/include/asm/domain.h:634-637`) when invoked from debug keyhandler `'v'` (`vmcb_dump`) while a PV vCPU (dom0 or a PV stub domain) is `current`. Present in `r44`, `r43` (`svmdebug.c:27`), and upstream Xen 4.23-unstable (`119f9b8f47`, though an unmerged xen-devel patch series `[PATCH v8 04/65] x86/svm: Pass struct vcpu to svm_vmcb_dump()` is in flight).

## `scope.tsv` Reachability Check

`scope.tsv` classifies all three files as `G` with the note: *"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default."*

Corrections / refinements from source inspection:
- `xen/arch/x86/hvm/svm/svm.h`: `svm_vmload_pa()` is **also reached by PV64 domains (including dom0 and PV64 stub domains)** via `svm_load_segs()` (`svm.c:1503` <- `arch/x86/domain.c:1829`), not only HVM/PVH qubes. `svm_invlpga()` is unreachable under Qubes defaults (nested SVM only).
- `xen/arch/x86/hvm/svm/vmcb.c`: `svm_vmcb_isvalid()` is unreachable under Qubes defaults (nested SVM only); `vmcb_dump()` is dom0/serial-console debug-key-only; `setup_vmcb_dump()` is `__init` boot-only; `build_assertions()` is `not-built` (`built=no`); `alloc_vmcb()`, `free_vmcb()`, `svm_create_vmcb()`, `svm_destroy_vmcb()`, and `construct_vmcb()` run during dom0 vCPU creation/destruction (though `construct_vmcb()` sets the intercept vectors governing all subsequent HVM/PVH guest execution).
- `xen/arch/x86/hvm/svm/vmcb.h`: class `G` is accurate; 45 of the 53 compiled accessors are reached on regular HVM/PVH VM exits/emulation, 7 getters (`iopm_base_pa`, `msrpm_base_pa`, `np_ctrl`, `sev`, `sev_es`, `h_cr3`, `dr_intercepts`) are called only from `svm_vmcb_dump()` (reached on guest `VMEXIT_INVALID` or dom0 key `'v'`), and `vmcb_set_h_cr3()` is called only from dom0 HVM restore (`svm_vmcb_restore`).

## Model Record

- Review, caller tracing, bug-class analysis, duplicate/variant checks, and report authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`). No refusal fallbacks occurred in this session.
