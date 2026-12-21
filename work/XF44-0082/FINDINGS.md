# Findings — X44-0082 (`xen/include/public/arch-x86/hvm/save.h:1-645`)

No leads.

## Why the bug-class pass found nothing

1. **Both functions in the chunk are dom0-only (`unreachable` by untrusted domains):**
   - `_hvm_hw_fix_cpu()` (`xen/include/public/arch-x86/hvm/save.h:263-285`) and its macro-generated wrapper `__HVM_SAVE_FIX_COMPAT_CPU()` (`save.h:287`, from `DECLARE_HVM_SAVE_TYPE_COMPAT` in `xen/include/public/hvm/save.h:48-50`) are only called via `hvm_load_entry_zeroextend(CPU, h, &ctxt)` in `hvm_load_cpu_ctxt()` (`xen/arch/x86/hvm/hvm.c:1042`).
   - `hvm_load_cpu_ctxt()` is invoked only via `hvm_load()` (`xen/arch/x86/hvm/save.c:363`). The only active caller of `hvm_load()` in Qubes builds is `XEN_DOMCTL_sethvmcontext` (`xen/arch/x86/domctl.c:477`), which is gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`). Under Qubes OS defaults (`# CONFIG_XSM is not set`), `xsm_default_action(XSM_PRIV, ...)` (`xen/include/xsm/dummy.h:97-100`) allows only `is_control_domain(current->domain)` (dom0). The other caller in the tree, `hvm_copy_context_and_params()` (`xen/arch/x86/hvm/hvm.c:5446`), is compiled out (`# CONFIG_MEM_SHARING is not set` in `xen/.config`) and is also dom0-only.
   - Neither an HVM/PVH qube, a PV64 stub domain (`XSM_DM_PRIV`), nor a driver domain can reach either function.

2. **No memory-safety or arithmetic defect in `_hvm_hw_fix_cpu()` itself:**
   - Caller `hvm_load_cpu_ctxt()` passes a 1032-byte stack `struct hvm_hw_cpu ctxt`, and `_hvm_check_entry()` / `_hvm_read_entry()` (`xen/arch/x86/hvm/save.c:423-468`) guarantee `desc->length <= sizeof(struct hvm_hw_cpu)` (1032) and zero-extend any trailing bytes before invoking `HVM_SAVE_FIX_COMPAT`.
   - For `size == sizeof(struct hvm_hw_cpu_compat)` (1016), the backwards in-place field shifts (`error_code`: 1012->1020, `pending_event`: 1008->1016, `tsc`: 1000->1008, `msr_tsc_aux = 0`: 1000..1007, `flags`: 1024..1027) stay strictly within the 1032-byte buffer without overlapping unread source fields.

3. **Non-security / dom0-only struct layout notes (out of threat model):**
   - `struct hvm_msr` (`save.h:617-624`) has 4 bytes of unnamed alignment padding between `uint32_t count` and `struct hvm_one_msr msr[]` on 64-bit (`offsetof(msr) == 8`, vs `4` on 32-bit), which `hvm_save_cpu_msrs()` (`hvm.c:1408-1486`) does not zero in its `xmalloc_bytes` buffer (leaking 4 uninitialized heap bytes to dom0 only; already documented in `XF44-0035/CHECKLIST.md:75`).
   - `struct hvm_hw_lapic` (`save.h:392-398`) has 4 bytes of unnamed trailing padding after `uint32_t pending_esr` on 64-bit (`sizeof == 32`, vs `28` on 32-bit); `vlapic.hw` is zero-allocated with `xzalloc` and only read by dom0.
   - `struct hvm_hw_vpic` (`save.h:294-340`) places `poll:1` in the same byte as `special_mask_mode:1` and other control bits; the unlocked `vpic->poll = 0` race lives in `xen/arch/x86/hvm/vpic.c:335-338` (outside this chunk and already tracked in `XEN-KITS-PUBLIC/council/evidence-vpic.md`).
   - `r43` and `r44` copies of `xen/include/public/arch-x86/hvm/save.h` are identical (0 changed lines).
