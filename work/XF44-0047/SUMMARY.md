# Summary: XF44-0047

Chunk: `X44-0047` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class `G` | `xen/arch/x86/hvm/svm/svm.c:1464-2498`

## Function Counts (`LEDGER.tsv`)

- **Total functions:** 29
- **clean:** 21
- **lead:** 4 (`svm_msr_read_intercept`, `nsvm_get_nvmcb_page`, `svm_vmexit_do_vmload`, `svm_vmexit_do_vmsave` — corresponding to 2 distinct defects in `FINDINGS.md`)
- **unreachable:** 4 (`_svm_cpu_up`, `svm_cpu_up`, `start_svm`, `svm_fill_funcs` — boot, AP bringup, S3 resume, and dom0 CPU hotplug only)
- **not-built:** 0 (all 29 functions have `built=yes`)

## Leads by Confidence

1. **`X44-0047-01` (`xen/arch/x86/hvm/svm/svm.c:2144`, `nsvm_get_nvmcb_page` / `svm_vmexit_do_vmload` / `svm_vmexit_do_vmsave`)** — `defect: high`, `trigger under Qubes defaults: low`
   - When nested SVM is enabled and the host lacks `SVM_FEATURE_VLOADSAVE` (`!cpu_has_svm_vloadsave`), an L2 guest executing `VMLOAD` or `VMSAVE` (not intercepted by L1) reaches `nsvm_get_nvmcb_page()` while still in nested guest mode (`vcpu_guestmode == 1`). `nsvm_get_nvmcb_page()` unconditionally calls `nestedsvm_vmcb_map(v, vmcbaddr)`, which unmaps L1's active `nv->nv_vvmcx` and leaves it `NULL` if mapping `vmcbaddr` fails — causing an immediate Xen ring-0 NULL pointer dereference on the next L2 VMEXIT (`svm.c:2563`) or `#GP` intercept (`nestedsvm.c:947`). With a valid writable L1 GPA, it translates L2's `vmcbaddr` directly in L1's P2M and redirects `nv->nv_vvmcx`. Also absent in `svm_vmexit_do_vmload()`/`svm_vmexit_do_vmsave()` is a `vmcb_get_cpl(vmcb) == 0` check.
   - Present identically in `r43` and newest upstream (`119f9b8f47`). Gated behind `nested_hvm=1` (disabled by default in Qubes OS) and `!cpu_has_svm_vloadsave`.

2. **`X44-0047-02` (`xen/arch/x86/hvm/svm/svm.c:1831`, `svm_msr_read_intercept`)** — `defect: medium`, `trigger under Qubes defaults: low`
   - `d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH]` indexes a 2-element array using the 32-bit guest-controlled `msr` without `array_index_nospec()` / `array_access_nospec()`. Disassembly of `build-r44/xen/arch/x86/hvm/svm/svm.o` (with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`) confirms an unmasked `mov 0x3d8(%r8,%rax,8),%rax`. Unlike `hvm_msr_read_intercept()` (MTRRs) and `guest_rdmsr()` (`DR_MASK`). Under Qubes defaults `extd.osvw` is `0` (not exposed in HVM CPUID policy), which impedes training of the second branch, and no immediate second dependent load follows.
   - Present identically in `r43` and newest upstream (`119f9b8f47`).

## Reachability Note Check (`scope.tsv`)

`scope.tsv` notes that `svm.c` is reached by every HVM or PVH qube and that nested virtualisation and vPMU are off by default. One addition for chunk `X44-0047`: `svm_load_segs()` (`svm.c:1465-1506`) is also reached by **PV64 guests** (including PV64 Linux stub domains in Qubes OS) on AMD hosts via `load_segments()` (`xen/arch/x86/domain.c:1829`). Four functions in the chunk (`_svm_cpu_up`, `svm_cpu_up`, `start_svm`, `svm_fill_funcs`) are boot/hotplug/S3-only (`unreachable`).

## Verification & Model Record

- `ledger_check.py X44-0047 LEDGER.tsv`: passed (`OK X44-0047 rows=29`).
- Source review only; no lab tests, no exploit/PoC code, no judge items queued, no upstream submissions.
- **Model used (from session transcript):**
  - Source audit, bug-class pass, disassembly verification, duplicate/variant checks, and report writing (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns; no refusal fallbacks occurred).
