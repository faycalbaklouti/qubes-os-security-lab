# Findings: X44-0292

No guest-reachable security vulnerabilities were found in chunk `X44-0292` (`xen/common/efi/compat.c:1-30;xen/common/efi/runtime.c:1-702`). All 11 functions remain class `D0` (dom0/boot only under Qubes OS defaults). One dom0-only memory-safety defect in `efi_runtime_call()` is recorded below as a `code-note` lead (not a security issue under the Qubes OS threat model).

## LEAD X44-0292-01 | xen/common/efi/runtime.c:588 | code-note: XEN_EFI_get_next_variable_name passes ZERO_BLOCK_PTR on size==0 and an unvalidated non-NUL-terminated buffer to firmware

**Classification:** `code-note` (not security; dom0 only).

**Defect description:**
In `efi_runtime_call()`, the `XEN_EFI_get_next_variable_name` case allocates `name.raw` with `xvzalloc_array(unsigned char, size)`, copies `size` caller-supplied bytes from dom0, and invokes `efi_rs->GetNextVariableName(&size, name.str, ...)` without rejecting `size < sizeof(CHAR16)` or verifying that `name.str` contains a `CHAR16` NUL terminator within `size` bytes:

```c
/* xen/common/efi/runtime.c:587-604 */
        size = op->u.get_next_variable_name.size;
        name.raw = xvzalloc_array(unsigned char, size);
        if ( !name.raw )
            return -ENOMEM;
        if ( copy_from_guest(name.raw, op->u.get_next_variable_name.name,
                             size) )
        {
            xvfree(name.raw);
            return -EFAULT;
        }

        state = efi_rs_enter();
        if ( state.cr3 )
        {
            status = efi_rs->GetNextVariableName(
                &size, name.str,
                cast_guid(&op->u.get_next_variable_name.vendor_guid));
            efi_rs_leave(&state);
```

This creates two concrete memory-safety defects in the buffer handed to EFI runtime services (where `efi_rs_enter()` has already called `irq_enter()`, disabling `fixup_page_fault()` so any fault is fatal):

1. **Zero-size `ZERO_BLOCK_PTR` (`0xBAD0BAD0BAD0BAD0UL`) passed as a non-NULL `VariableName` pointer:** When `op->u.get_next_variable_name.size == 0`, `xvzalloc_array(unsigned char, 0)` calls `_xvzalloc(0, 1)` (`xen/common/vmap.c:382`) -> `_xzalloc(0, 1)` (`xen/common/xmalloc_tlsf.c:640`) -> `_xmalloc(0, 1)` (`xmalloc_tlsf.c:613`), which returns `ZERO_BLOCK_PTR` (`(void *)0xBAD0BAD0BAD0BAD0UL` on x86, `xen/arch/x86/include/asm/config.h:53`). Because `name.raw` is non-NULL, the `!name.raw` check passes, `copy_from_guest(..., 0)` succeeds without reading guest memory (returning 0 even for an invalid pointer in `copy_from_guest_pv`), and Xen passes `(CHAR16 *)0xBAD0BAD0BAD0BAD0UL` to `efi_rs->GetNextVariableName()`. That non-canonical sentinel bypasses firmware `VariableName == NULL` checks; any firmware that checks `VariableName[0]` or calls `StrSize(VariableName)` before checking `*VariableNameSize < sizeof(CHAR16)` takes a fatal `#GP(0)` in ring 0. By contrast, `XEN_EFI_get_variable` at `runtime.c:501-511` explicitly guards `if ( size ) ... else data = NULL;`.
2. **Unterminated or odd-sized `CHAR16` input buffer:** For `size > 0` (including `size == 1` or any non-zero-filled buffer with no `0x0000` `CHAR16`), `XEN_EFI_get_next_variable_name` performs no `size >= sizeof(CHAR16)` check and no `wmemchr(name.str, 0, size / sizeof(CHAR16))` check. By contrast, `XEN_EFI_get_variable` (`runtime.c:487-498`) and `XEN_EFI_set_variable` (`runtime.c:540-550`) were specifically hardened in commit `ad38db5852` with `gwstrlen()` + `wmemchr(name, 0, len) != name + len - 1` so firmware never receives an unterminated `CHAR16` string. On UEFI implementations that call `StrSize(VariableName)` without bounding by `*VariableNameSize`, passing an unterminated buffer causes an out-of-bounds read past `name.raw` into adjacent Xen heap memory (`size <= PAGE_SIZE`) or an unmapped `vmap` guard page (`size > PAGE_SIZE`, fatal `#PF`).

**Call path:**
- `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `:254`) or `compat_platform_op()` (`xen/arch/x86/x86_64/platform_hypercall.c:15,51`)
- `case XENPF_efi_runtime_call:` (`platform_hypercall.c:494-495`)
- `efi_runtime_call()` / `efi_compat_runtime_call()` (`xen/common/efi/runtime.c:365`)
- `case XEN_EFI_get_next_variable_name:` (`runtime.c:575-620`) -> `xvzalloc_array()` (`:588`) -> `efi_rs->GetNextVariableName()` (`:601-603`)

**Preconditions and Qubes OS defaults:**
- Caller must pass `XSM_PRIV` (dom0 only; `CONFIG_XSM` is disabled in Qubes `xen/.config`, so `xsm_default_action(XSM_PRIV)` requires `is_control_domain(current->domain)`).
- Host must boot via UEFI with runtime services enabled (`EFI_BOOT` and `EFI_RS` set, `efi_l4_mfn != INVALID_MFN`; default on UEFI Qubes hosts unless `efi=no-rs` is passed).
- Dom0 must invoke `XEN_EFI_get_next_variable_name` with `size == 0` (or an odd/unterminated `name` buffer), which normal Linux `efivarfs` does not do.
- Fault/OOB read depends on firmware dereferencing `VariableName` before bounding against `*VariableNameSize` (modern EDK2 added `StrnLenS` bounds checks after CVE-2019-14559, whereas older EDK2 and some OEM UEFI firmwares scan with unbounded `StrSize`).

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`):** `xen/common/efi/runtime.c` and `xen/common/efi/compat.c` are byte-identical to `r44`; defect is still present (`git log -L` shows last touch `9b6ab66219` switching `xzalloc_bytes` to `xvzalloc_array`, and `4783ee894f` fixing heap disclosure without adding `size`/`wmemchr` validation).
- **`r43` tree (`xen/common/efi/runtime.c:584-603`):** Same defect present using `xzalloc_bytes(size)` (which also returns `ZERO_BLOCK_PTR` on `size == 0` and omits NUL-termination checks).
- **`xsa-history.tsv`:** Lists `XSA-267` (`437211cb6965`, FPU state handling) and `XSA-494` (`622c9a5ba95d`, `pgtable_vcpu` tracking in `efi_rs_enter`/`efi_rs_leave`); neither covers `XEN_EFI_get_next_variable_name`.
- **Tracker (`/srv/qubes-lab/tracker`):** No prior finding for `efi_runtime_call` or `XEN_EFI_get_next_variable_name`.
- **Variants checked (`xenidx.py similar` / `query` and local inspection):**
  - `XEN_EFI_set_variable` (`runtime.c:552-565`): shares the same zero-size `ZERO_BLOCK_PTR` pattern (`data = xvmalloc_array(unsigned char, 0)` passes `0xBAD0BAD0BAD0BAD0UL` instead of `NULL` as `Data` to `efi_rs->SetVariable()` when `size == 0`, e.g., on variable deletion), though spec-compliant `SetVariable` ignores `Data` when `DataSize == 0`.
  - `XEN_EFI_get_variable` (`runtime.c:487-511`): properly checks NUL termination via `gwstrlen` + `wmemchr` and sets `data = NULL` when `size == 0`.

**Ratings:**
- `defect: medium` — Passes non-canonical `ZERO_BLOCK_PTR` (`0xBAD0BAD0BAD0BAD0UL`) on `size == 0` and unvalidated unterminated/odd-sized `CHAR16` buffers on `size > 0` to `efi_rs->GetNextVariableName()`, enabling out-of-bounds reads or fatal `#GP`/`#PF` in ring 0 with `irq_enter()` active on firmwares that do not bound `VariableName` scanning.
- `trigger under Qubes defaults: low` — Dom0 only (outside the untrusted-guest threat model under Qubes defaults), requires non-standard dom0 call parameters, and modern EDK2 firmware mitigates unbounded scanning with `StrnLenS`.

---

## Non-lead dom0-only observations

1. **`XEN_EFI_set_variable` zero-size `ZERO_BLOCK_PTR` (`xen/common/efi/runtime.c:552-565`):** When `op->u.set_variable.size == 0` (the standard UEFI variable-deletion call), `xvmalloc_array(unsigned char, 0)` returns `ZERO_BLOCK_PTR` (`0xBAD0BAD0BAD0BAD0UL`) and passes it as `Data` to `efi_rs->SetVariable()` instead of `NULL` (unlike `XEN_EFI_get_variable` at `runtime.c:501-511`). Kept as a note rather than a separate lead because spec-compliant `SetVariable` does not dereference `Data` when `DataSize == 0`.
2. **`XEN_EFI_get_variable` copies firmware-updated `size` without bounding to allocated buffer (`xen/common/efi/runtime.c:521-525`):** `copy_to_guest(op->u.get_variable.data, data, size)` uses the `size` returned by `efi_rs->GetVariable(..., &size, data)` rather than clamping against `op->u.get_variable.size`. On spec-compliant firmware, `!EFI_ERROR(status)` guarantees `size <= op->u.get_variable.size`, so this is only a hardening gap against buggy firmware returning `!EFI_ERROR(status)` with an enlarged `size` (which would read past `data` or dereference `NULL` when `op->u.get_variable.size == 0`).
3. **Unbounded `gwstrlen()` loop under `xenpf_lock` (`xen/common/efi/runtime.c:316-331`):** `gwstrlen()` reads 2 bytes at a time without an upper bound or `hypercall_preempt_check()` while `do_platform_op()` holds `xenpf_lock`. Dom0-only watchdog/liveness issue, not memory safety.
4. **Outside-chunk note seen during allocation check (`xen/common/vmap.c:327-339`, `vzalloc`):** `vzalloc(size)` uses a signed 32-bit `int i` in `for ( i = 0; i < size; i += PAGE_SIZE )`, which stops zeroing at 2 GiB if called with `size > INT_MAX` (e.g., via `xvzalloc_array(unsigned char, size)` where `_xvzalloc_array` permits up to `UINT_MAX`). Outside chunk `X44-0292` (dom0-only caller here).
