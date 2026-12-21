# Summary — Lane XF44-0044-R (Chunk X44-0044)

- **Chunk:** `X44-0044` | tree `r44` (Xen 4.22.0 + Qubes `main` queue) | class `G` | `xen/arch/x86/hvm/svm/nestedsvm.c:1-1492`
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0044 LEDGER.tsv` -> `OK X44-0044 rows=30`

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 30 (all `built=yes`)
- **clean:** 23
- **lead:** 7 (mapping to 6 distinct defects in `FINDINGS.md`; `nsvm_vmcb_guest_intercepts_event` and `nsvm_vcpu_vmexit_event` share `X44-0044R-03`)
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

### High defect confidence (`defect: high`, `trigger under Qubes defaults: low`)
1. **`X44-0044R-01`** (`nestedsvm.c:113`, `nsvm_vcpu_destroy`): Circular guest-page / domain reference-count deadlock because `nv->nv_vvmcx` is only unmapped in `nsvm_vcpu_destroy()` (during `complete_domain_destroy()`) with no `.nhvm_domain_relinquish_resources` hook in `svm_function_table` (`svm.c:2414-2422`), permanently leaving any nested-SVM domain that mapped a VMCB (`VMRUN`/`VMLOAD`/`VMSAVE`) as a zombie domain leaking domain/vCPU/xenheap/guest memory. Also leaves `v->arch.hvm.svm.vmcb_pa` pointing to freed `nv_n2vmcx_pa` and `nv_vvmcxaddr` stale. Present in `r44` and `r43`; fixed upstream in Xen 4.23-unstable by `4d069a84ee`.
2. **`X44-0044R-02`** (`nestedsvm.c:904`, `nsvm_vmcb_guest_intercepts_exitcode`): Guest-reachable Xen host `BUG()` panic on valid hardware SVM exitcodes omitted from the switch — unconditionally via `VMEXIT_RDPRU` (`0x8e`, enabled by Xen in `vmcb.c:67` and OR'd into `n2vmcb` at `nestedsvm.c:396`, triggered even from L2 ring 3 on AMD Zen 2+), plus L1-enabled `_general2_intercepts` bits 15..31 (`0x8f..0x9f`), exceptions 20..31 (`VMEXIT_EXCEPTION_CP = 0x55`), and `DR8..15` (`0x28..0x2f`, `0x38..0x3f`). Present in `r44` and `r43`; host `BUG()` downgraded to `domain_crash()` in Xen 4.23-unstable by `d1a5335baa` (missing switch cases remain).
3. **`X44-0044R-03`** (`nestedsvm.c:938`, `nsvm_vmcb_guest_intercepts_event` and `nsvm_vcpu_vmexit_event` at line `765`): Unbounded `vector` (`0..255`) from `hvm_inject_event()` (reachable from a compromised stub domain via `XEN_DMOP_inject_event` at `dm.c:302,523` -> `hvm.c:545` with zero vector/type validation) is unconditionally added to `VMEXIT_EXCEPTION_DE` (`64`), triggering `BUG()` at `nestedsvm.c:904` for vectors `20..31` and `78..255` (`r44`/`r43` host panic) and aliasing vectors `32..77` onto unrelated VMEXITs (e.g., `VMEXIT_INTR`, `VMEXIT_MSR`, `VMEXIT_VMRUN`). Unfixed in `r43`, `r44`, and `4.23-unstable`; VMX variant exists in `nvmx_intercepts_exception()` (`vvmx.c:514-517`, `ASSERT(vector < 32)` and UB `1 << vector`).
4. **`X44-0044R-04`** (`nestedsvm.c:464`, `nsvm_vmcb_prepare4vmrun`): Double fetch of live guest-mapped `ns_vmcb->_efer` across lines 464-465 allows a concurrent guest vCPU clearing `EFER_SVME` to invoke `hvm_set_efer()` -> `nestedhvm_vcpu_reset()` -> `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` + `nv->nv_vvmcx = NULL` mid-function, causing ring-0 use-after-unmap/UAF on `ns_vmcb` at line 472 and ring-0 NULL pointer dereference of `nv->nv_vvmcx` on return (`nsvm_vmcb_prepare4vmexit` / `svm_vmexit_handler`) -> host panic in both debug and release builds. Unfixed in `r43`, `r44`, and `4.23-unstable`.
5. **`X44-0044R-05`** (`nestedsvm.c:26`, `nestedsvm_vmcb_map`): Unmaps and clears `nv->nv_vvmcx = NULL` and `nv->nv_vvmcxaddr = INVALID_PADDR` before validating/mapping the replacement `vmcbaddr`. When reached in L2 guestmode via `VMLOAD`/`VMSAVE` -> `nsvm_get_nvmcb_page()` (`svm.c:2144`) — directly when `!cpu_has_svm_vloadsave`, or even on AMD Zen 1..5 (`cpu_has_svm_vloadsave = 1`) via the single-vCPU `clean.intercepts = 1` mismatch at `nestedsvm.c:362-396` — an unmapped `rax` leaves `nv->nv_vvmcx == NULL` while `nv_guestmode == 1`, causing a deterministic single-vCPU ring-0 NULL dereference host panic on the next VMEXIT (`svm.c:2563`) or `#GP` intercept (`nestedsvm.c:975`). Unfixed in `r43`, `r44`, and `4.23-unstable`.

### Medium defect confidence (`defect: medium`, `trigger under Qubes defaults: low`)
6. **`X44-0044R-06`** (`nestedsvm.c:125`, `nsvm_vcpu_reset`): Omits restoring `v->arch.hvm.svm.vmcb` / `vmcb_pa` back to `nv->nv_n1vmcx` / `nv->nv_n1vmcx_pa` (and clearing `ns_iomap_pa`/`ns_oiomap_pa`/`ns_vmexit.exitcode`). When L2 clears `EFER.SVME` via `WRMSR MSR_EFER`, `hvm_set_efer()` (`hvm.c:2161`) calls `nestedhvm_vcpu_reset()` -> `nsvm_vcpu_reset()`, leaving the vCPU in host mode (`nv_guestmode == 0`) executing on `nv->nv_n2vmcx` with a flushed nested-p2m `_h_cr3`. Unfixed in `r43`, `r44`, and `4.23-unstable`; impact is domain-local VMCB/state corruption rather than a host crash.

## Reachability Check Against `scope.tsv`
- `scope.tsv` notes: *"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default."*
- Code check confirms this note is accurate: under Qubes OS defaults, `qubes-core-admin/templates/libvirt/xen.xml` explicitly disables `vmx` and `svm` CPU features for all non-PV qubes, `tools/libs/light/libxl_create.c:468` defaults `nested_hvm` to `false`, and `HVM_PARAM_NESTEDHVM` returns `-EINVAL` (`hvm.c:4166,4442`) so guests cannot enable `XEN_DOMCTL_CDF_nested_virt`. Only `nsvm_vcpu_destroy`, `nsvm_vcpu_switch`, and `svm_vmexit_do_stgi` execute on AMD HVM/PVH qubes when nested virtualization is off, and all three cleanly no-op or inject `#UD`. All 6 leads therefore require dom0 to explicitly enable `nested_hvm` on an AMD host (`trigger under Qubes defaults: low`).

## Model Record (from session transcript)
- **Source review, ledger audit, bug-class pass, duplicate/r43/variant checks, and report drafting:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages in `PI_SESSION_FILE`, no refusal fallbacks).
