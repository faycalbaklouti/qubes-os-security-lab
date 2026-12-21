# Summary — XF44-0043 (Chunk X44-0043)

## Chunk
- **Chunk ID:** `X44-0043`
- **Tree:** `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue)
- **Class:** `G` (`G02 HVM emulation`)
- **Files:**
  - `xen/arch/x86/hvm/svm/asid.c:1-62`
  - `xen/arch/x86/hvm/svm/emulate.c:1-171`
  - `xen/arch/x86/hvm/svm/entry.S:1-165`
  - `xen/arch/x86/hvm/svm/intr.c:1-246`

## Counts
- **Total functions:** 11
- **clean:** 9
- **lead:** 0
- **unreachable:** 2 (`svm_asid_init`, `arch/x86/hvm/svm/entry.o.unlikely`)
- **not-built:** 0

## Leads by confidence
- **High:** 0
- **Medium:** 0
- **Low:** 0

## Scope note cross-check
- `scope.tsv` classifies all four files as `G` (HVM/PVH emulation and VM exit handling, reached by every HVM or PVH qube; nested virtualisation and vPMU off by default).
- Confirmed accurate at file level on AMD hosts (`using_svm()` is false on Intel hosts). At function level, `svm_asid_init` (`asid.c:14-23`) is only reachable during host boot, CPU bringup, or S3 resume, and `arch/x86/hvm/svm/entry.o.unlikely` (`entry.S:44-53`) is only reachable when nested SVM HAP (`ns_hap_enabled`) is enabled, which is off under Qubes defaults.

## Non-security notes recorded
- `intr.c:38` (`svm_inject_nmi`): direct write to `vmcb->_vintr.fields.vnmi_pending = true` omits clearing `vmcb->cleanbits.tpr` (fixed upstream in commit `0e7b01ce3b`). Affects only guest NMI delivery timing inside the guest itself; no cross-domain, privilege-escalation, or host DoS impact.
- `entry.S:83` (`svm_asm_do_resume`): lacks post-4.22 commit `df8d101a38` (VMRUN `INTR_SHADOW` workaround for FRED guests). Guest-only architectural fidelity issue; no host security impact.
- `intr.c:221-230` (`svm_intr_assist`): has no `hvm_intsrc_mce` branch (unlike `vmx/intr.c`), but `v->arch.mce_pending` is only set by Intel-only `intel_mce_dhandlers` (`mce_intel.c`) and never on AMD SVM (`do_mca` is also dom0-only).

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0043 LEDGER.tsv`: passed (`OK X44-0043 rows=11`).

## Model record (from session transcript)
- **Source audit, bug-class checklist, upstream/r43 comparison, and deliverables:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), no refusal fallbacks occurred.
