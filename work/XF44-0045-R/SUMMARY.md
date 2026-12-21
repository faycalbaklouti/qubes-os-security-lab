# Summary: XF44-0045-R (Chunk X44-0045)

Chunk: `X44-0045` | tree `r44` | class `G` | `xen/arch/x86/hvm/svm/nestedsvm.c:1493-1600` (108 lines, 3 functions)

## Function counts
- Total functions: `3`
- `clean`: `0`
- `lead`: `2` (`svm_vmexit_do_clgi`, `svm_nested_features_on_efer_update`)
- `unreachable`: `1` (`start_nested_svm` — boot-only `__init`)
- `not-built`: `0`

## Leads by confidence (4 total)
1. **`X44-0045R-03`** (`xen/arch/x86/hvm/svm/nestedsvm.c:1550`, `svm_nested_features_on_efer_update`) — `defect: high`, `trigger under Qubes defaults: low`
   - Runs unconditionally on `n2vmcb` during every L1->L2 `VMRUN` (`nsvm_vmcb_prepare4vmrun()` at `nestedsvm.c:465`) on Zen 2+ AMD CPUs (`cpu_has_svm_vgif`), forcibly setting `n2vmcb->_vintr.fields.vgif_enable = 1` with stale `svm->ns_gif`, stripping L1's `GENERAL2_INTERCEPT_STGI | GENERAL2_INTERCEPT_CLGI` intercepts (allowing L2 to clear vGIF in hardware and block all L0->L1 interrupts and NMIs via `intr.c:164-168`), and leaking `vgif_enable = 1` back into `ns_vmcb->_vintr` on exit (`nestedsvm.c:976`). Same missing `n1vmcb` check applies to `vloadsave_enable` / `VMLOAD|VMSAVE` intercepts (`1539-1548`), and clearing `STGI` intercept in L1 stalls pending interrupts after hardware `STGI` because `svm_intr_assist()` skips `svm_enable_intr_window()`.
2. **`X44-0045R-01`** (`xen/arch/x86/hvm/svm/nestedsvm.c:1510`, `svm_vmexit_do_clgi`) — `defect: high`, `trigger under Qubes defaults: low`
   - Does not check `nestedhvm_vcpu_in_guestmode(v)` or `vmcb->_vintr.fields.vgif_enable`. On `!cpu_has_svm_vgif` hosts when L1 leaves `GENERAL2_INTERCEPT_CLGI` clear on L2, L2 executing `CLGI` reaches `svm_vmexit_do_clgi()` with `vmcb == n2vmcb`, unconditionally clearing `n2vmcb->_vintr.fields.irq = 0` and `GENERAL1_INTERCEPT_VINTR` (dropping L1's virtual interrupts and VINTR intercepts on L2) and updating only `ns_gif` rather than `vgif`.
3. **`X44-0045R-04`** (`xen/arch/x86/hvm/svm/nestedsvm.c:1577`, `svm_nested_features_on_efer_update`) — `defect: high`, `trigger under Qubes defaults: low`
   - In the `!nsvm_efer_svm_enabled(v)` branch, `svm->ns_gif = vintr.fields.vgif;` overwrites `ns_gif = 1` set earlier by `nestedhvm_vcpu_reset()` in `hvm_set_efer()` (`hvm.c:2167` -> `2172`), leaves a secondary vCPU booting with `ns_gif = 0` (all interrupts/NMIs blocked) across AP reset in `hvm_vcpu_reset_state()` (`hvm.c:3995-3996`), and corrupts L1's `svm->ns_gif` on rejected `nsvm_vmcb_prepare4vmrun()` entries with `EFER_SVME == 0`.
4. **`X44-0045R-02`** (`xen/arch/x86/hvm/svm/nestedsvm.c:1501`, `svm_vmexit_do_clgi`) — `defect: medium`, `trigger under Qubes defaults: low`
   - Checks only `!nsvm_efer_svm_enabled(v)` and omits software `vmcb_get_cpl(vmcb) != 0` (`#GP(0)`) and protected-mode `!(v->arch.hvm.guest_cr[0] & X86_CR0_PE)` (`#UD`) checks (relying solely on hardware `POST_EX` intercept ordering, unlike `nvmx_handle_vmx_insn()` and KVM's `nested_svm_check_permissions()`).

## Verification of `scope.tsv` reachability note
`scope.tsv` assigns `xen/arch/x86/hvm/svm/nestedsvm.c` to class `G` with note: *"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default."*
- **Accurate for `svm_vmexit_do_clgi` (`1494-1520`)**: Every HVM or PVH qube on an AMD SVM host reaches `svm_vmexit_do_clgi()` under Qubes defaults (`nestedhvm=0`), because `construct_vmcb()` (`vmcb.c:63`) unconditionally intercepts `CLGI` and `svm_vmexit_handler()` (`svm.c:2960-2961`) unconditionally calls it. However, under Qubes defaults (`nestedhvm=0`, enforced by `qubes-core-admin/templates/libvirt/xen.xml:25-27` and `libxl_create.c:437`), `hvm_efer_valid()` (`hvm.c:969`) prevents `EFER_SVME` from being set, so execution exits at lines `1501-1505` with `#UD`.
- **Overbroad for `svm_nested_features_on_efer_update` (`1526-1586`)**: Not reachable under Qubes defaults; its sole caller `svm_update_guest_efer()` (`svm.c:212-213`) guards it with `if ( nestedhvm_enabled(v->domain) )`.
- **Overbroad for `start_nested_svm` (`1588-1600`)**: Boot-only `__init` function (`BOOT` behavior), called once via `__initcall(nestedhvm_setup)` (`nestedhvm.c:161`) and freed after boot; unreachable by any domain.
- **Platform/domain restriction**: AMD SVM hosts only (`using_svm()`); PV64 stub domains and Intel VMX hosts never reach this file.

## Model record (from session transcript)
- Source reading, call-graph tracing, bug-class audit (`CHECKLIST.md`), duplicate/variant/`r43`/Qubes-default checks (`FINDINGS.md`), ledger authoring (`LEDGER.tsv`, `LEDGER.times`), and summary (`SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback occurred.
- No patch code, PoC/exploit code, or public prose was written (source review only).
