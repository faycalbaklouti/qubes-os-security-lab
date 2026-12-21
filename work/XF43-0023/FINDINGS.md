# Findings — X43-0023

No leads.

## Why the bug-class pass found nothing

Chunk `X43-0023` consists solely of two architecture header files in `r43`:
- `xen/arch/x86/include/asm/hvm/svm/svm.h` (60 lines): defines `SVM_FEATURE_*` bit numbers (`0..20`), 14 `cpu_has_*` convenience macros, and 1 inline function `cpu_has_svm_feature(unsigned int feat)` testing `svm_feature_flags & (1u << feat)`.
- `xen/arch/x86/include/asm/hvm/svm/vmcb.h` (684 lines): defines AMD SVM VMCB architectural enums, bitfield unions, `struct vmcb_struct`, `struct svm_domain`, `struct svm_vcpu`, and the `VMCB_ACCESSORS` / `VMCB_ACCESSORS_` macros generating 53 built trivial `static inline` getter/setter functions.

Every function and data structure in both headers was audited line by line across all 12 bug classes (a–l):
- `cpu_has_svm_feature` only ever receives compile-time constant feature indices `0..20` via macros and tests a boot-initialized host `u32` flag word (`svm.c:2494-2500`), with unsigned shift `1u << feat` and no guest input.
- Every `struct vmcb_struct` field offset and bitfield layout (`intinfo_t`, `intstat_t`, `vintr_t`, `ioio_info_t`, `virt_ext_t`, `vmcbcleanbits_t`, `ei.*`, `_np_ctrl`) was checked against AMD APM Vol. 2 Appendix B, verified with a C layout test, and corroborated by Xen's `BUILD_BUG_ON` checks in `vmcb.c:267-288`.
- Every `vmcb_set_*` function clears the exact AMD APM Table 15-3 VMCB clean bit for its field (`intercepts`, `iopm`, `asid`, `tpr`, `np`, `cr`, `dr`, `seg`, `cr2`, `lbr`, `cet`) and uses the exact field type (or `bool` for 1-bit flags in `_np_ctrl`).
- None of the 54 functions perform array indexing, pointer arithmetic, guest memory copies, reference counting, locking, continuations, `ASSERT`/`BUG`/`domain_crash` calls, or uninitialised data copies to guests.
- Callers on non-nested paths (Qubes OS defaults) operate on Xen-allocated per-vCPU VMCBs (zeroed by `alloc_vmcb()` in `vmcb.c:33`) and validate guest-controlled register/MSR values (`CR0`, `CR3`, `CR4`, `EFER`, `PAT`, `DR6`, `DR7`) before calling the setters. Nested-SVM callers that map L1 guest VMCB pages (`nv->nv_vvmcx`) live outside this chunk (`nestedsvm.c`, `svmdebug.c`, `intr.c`) and are disabled under Qubes defaults (`nestedhvm` off).
- Cross-checking against `r44` (`xen/arch/x86/include/asm/hvm/svm.h`, `xen/arch/x86/hvm/svm/vmcb.h`) and upstream `QubesOS/xen` git history confirmed that subsequent commits only relocated/refactored these headers and added Bus Lock Threshold / vNMI definitions, with no bug or security fixes to any function in `X43-0023`.
