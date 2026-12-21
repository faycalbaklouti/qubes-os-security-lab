# Findings for X43-0090 (`xen/common/efi/runtime.c:1-701`, tree `r43`)

No leads.

## Class Check Summary

All 12 functions in `xen/common/efi/runtime.c:1-701` (including the `COMPAT` instantiations `efi_compat_get_info` and `efi_compat_runtime_call` via `xen/common/efi/compat.c`) remain non-guest-reachable (`D0`, with 0 class changes):

- `efi_get_info` / `efi_compat_get_info` (`runtime.c:224-313`) and `efi_runtime_call` / `efi_compat_runtime_call` (`runtime.c:364-700`, plus their static helpers `gwstrlen`, `cast_time`, `cast_guid`) are called exclusively by `do_platform_op` / `compat_platform_op` (`xen/arch/x86/platform_hypercall.c:427,453`). Entry to the switch in `do_platform_op` is gated at `platform_hypercall.c:229` by `xsm_platform_op(XSM_PRIV, op->cmd)`, which under Qubes defaults (`# CONFIG_XSM is not set`) evaluates `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:99,611-615`). HVM/PVH qubes, PV stub domains, and PCI driver domains all receive `-EPERM` before reaching EFI code. Neither Xen tools (`tools/`) nor Qubes dom0 forward untrusted guest inputs into `XEN_FW_EFI_INFO` or `XENPF_efi_runtime_call`.
- `efi_enabled` (`runtime.c:75-78`) and `wmemchr` (`runtime.c:211-219`) are called only from `__init` boot setup paths, host reboot (`default_reboot_type` via `machine_restart`), and dom0-only `efi_get_info` / `efi_runtime_call`.
- `efi_rs_enter` (`runtime.c:82-134`) and `efi_rs_leave` (`runtime.c:136-159`) are called only from dom0-only `efi_runtime_call` / `efi_compat_runtime_call`, host-reboot `efi_reset_system`, and dead/disabled `efi_get_time` / `efi_halt_system`.
- `efi_reset_system` (`runtime.c:195-207`) is called solely by `machine_restart` (`xen/arch/x86/shutdown.c:606`) on hardware-domain shutdown (`hwdom_shutdown`), dom0/serial debug key `R` (`reboot_machine`), or host `panic()`, taking only boot cmdline `reboot_mode != 0`.
- `efi_get_time` (`runtime.c:161-180`) has its sole call site (`xen/arch/x86/time.c:1262`) compiled out by `#undef USE_EFI_GET_TIME` (`time.c:1249`, Qubes patch `0603`), and `get_cmos_time` is boot/S3-resume only.
- `efi_halt_system` (`runtime.c:182-193`) has zero callers in `r43` (dead code, removed upstream in `0f410b45de`).

## Bug-Class Review (`a` to `l`) and XSA History

Because none of the 12 functions is reachable by an untrusted guest, stub domain, or driver domain, the entire file was also checked across bug classes `a` to `l` for clear memory-safety bugs (`code-note`) reachable even by dom0:

- `a` (sizes, counts, overflow, truncation): `XEN_FW_EFI_VENDOR` bounds `n = bufsz / 2` and checks `guest_handle_okay`; `XEN_FW_EFI_MEM_INFO` uses Qubes patch `0620`'s `efi_memory_descriptor_len()` (preventing `NumberOfPages << EFI_PAGE_SHIFT` and `PhysicalStart + len` overflow) and checks uint64 wraparound on `addr + size`; `gwstrlen` hits the x86_64 non-canonical hole via `access_ok` well before `long` overflow; `xmalloc_array` checks `num > UINT_MAX / size`; `xmalloc_bytes`/`xzalloc_bytes` in `r43` check `size + align - MEM_ALIGN` wraparound and cap allocations at `MAX_ORDER = 18` (1 GiB < `UINT_MAX`), preventing `unsigned int` length truncation in `copy_{from,to}_guest_{pv,hvm}`.
- `b` (array_index_nospec): no guest-controlled array indices in this file.
- `c` (double fetch, unchecked `__copy_*`, handles): `XEN_FW_EFI_VENDOR` calls `guest_handle_okay` before `__copy_to_guest_offset`; `XEN_EFI_{get,set}_variable` validate every offset in `gwstrlen`, copy into a private Xen heap buffer, and re-verify `wmemchr(name, 0, len) == name + len - 1` (`ad38db5852`); `XEN_EFI_get_next_variable_name` validates the full caller buffer with `copy_from_guest` before `__copy_to_guest` of the same caller-supplied length.
- `d` (locking, RCU, teardown, UAF): `xenpf_lock` serializes `do_platform_op`; `efi_rs_lock` (and `rtc_lock` with IRQ save for time calls) serializes EFI runtime calls; `efi_rs_enter` calls `sync_local_execstate()` and switches CR3 with `idle_vcpu` tracking (`XSA-494`, `622c9a5ba9`); `efi_rs_enter`/`efi_rs_leave` and `xfree` are balanced on all paths.
- `e` (refcounts): none taken or released in this file.
- `f` (error paths): every failure path frees allocated heap buffers, calls `efi_rs_leave` when `state.cr3 != 0`, and returns negative errno so `do_platform_op` skips copying output back.
- `g` (preemption): `gwstrlen` and `XEN_FW_EFI_VENDOR` have no preemption check under `xenpf_lock`, but are dom0-only (and `efi_fw_vendor` is a short firmware string).
- `h` (`ASSERT`/`BUG`/`panic`): no runtime `ASSERT`/`BUG`/`panic` in `runtime.c` (only `BUILD_BUG_ON` in `cast_time`/`cast_guid`). In `r43`, `save_fpu_enable()` and `vcpu_restore_fpu_nonlazy()` exit before `ASSERT(!is_idle_vcpu(v))` when `idle_vcpu` has clean FPU state, so `r43` does not have the later `r44`/4.22 idle-vCPU assertion regression fixed by `5740b8b0f3`.
- `i` (uninitialized copy-out): `op` is copied in full from caller in `do_platform_op`; `XEN_EFI_get_next_variable_name` uses `xzalloc_bytes` (`4783ee894f`); `XEN_EFI_query_variable_info` zero-initializes its stack OUT variables; `XEN_EFI_get_time`/`get_wakeup_time` only read OUT locals on `!EFI_ERROR(status)`.
- `j` (32-bit compat, PV/HVM/PVH): `xen/common/efi/compat.c` remaps every guest-handle and copy macro used in `runtime.c` (including `XEN_GUEST_HANDLE_PARAM` via x86's `XEN_GUEST_HANDLE`, `copy_from_guest` via `copy_from_guest_offset`, and `__copy_to_guest` via `__copy_to_guest_offset`); `BUILD_BUG_ON` checks compat `EFI_TIME`/`EFI_GUID` layouts; `query_variable_info` bounces OUT vars through 8-byte-aligned stack locals (`be12fcca8b`); `efi_rs_enter`/`efi_rs_leave` handles PV vs HVM/PVH GDT properly. `CONFIG_PV32` is off in Qubes.
- `k` (XSM): `xsm_platform_op(XSM_PRIV, op->cmd)` enforces control-domain-only access before any EFI code runs.
- `l` (XSA history): `XSA-267` (`437211cb6965`), `XSA-494` (`622c9a5ba95d`), `ad38db5852`, `4783ee894f`, and Qubes patch `0620` (`c52e746d52`) are all present and complete in `r43`.

## Non-Lead Defensive Observations

None of the following is a clear Xen memory-safety bug (each is dom0-only and safe under UEFI-compliant trusted firmware), so none is filed as a lead:

1. `XEN_EFI_set_variable` (`runtime.c:551`) and `XEN_EFI_get_next_variable_name` (`runtime.c:585`) call `xmalloc_bytes(size)` / `xzalloc_bytes(size)` without guarding `size == 0` (unlike `XEN_EFI_get_variable` at `runtime.c:502-510`, which passes `NULL`). For `size == 0`, `_xmalloc` returns `ZERO_BLOCK_PTR` (`0xBAD0BAD0BAD0BAD0UL` on x86_64), so that non-canonical poison pointer is passed to `efi_rs->SetVariable(..., 0, data)` or `efi_rs->GetNextVariableName(&size, name.str, ...)`. Xen itself does 0-byte copy/memset/xfree safely without dereferencing it, and UEFI-compliant firmware does not dereference `Data`/`VariableName` when the byte size is 0.
2. `XEN_EFI_get_variable` (`runtime.c:521`) passes the firmware-updated `size` to `copy_to_guest` without checking `size <= op->u.get_variable.size` (whereas `XEN_EFI_get_next_variable_name` at `runtime.c:610` uses the caller-supplied size to guard against buggy firmware). Under UEFI semantics `size <= op->u.get_variable.size` holds whenever `!EFI_ERROR(status)`, and firmware is trusted in the threat model.
3. `XEN_EFI_get_next_variable_name` (`runtime.c:588-603`) does not verify NUL termination of `name.str` within `size` bytes before calling firmware; UEFI 2.7+ requires `GetNextVariableName` itself to validate NUL termination within `*VariableNameSize` bytes.
