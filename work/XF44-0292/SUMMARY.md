# Summary: XF44-0292

## Chunk and counts

- Chunk: `X44-0292` (tree `r44`, class `D0`, `xen/common/efi/compat.c:1-30;xen/common/efi/runtime.c:1-702`, 732 lines)
- Functions reviewed: 11
  - `clean`: 0
  - `lead`: 1 (`efi_runtime_call`, dom0-only `code-note`)
  - `unreachable`: 10
  - `not-built`: 0
- Leads reported: 1 (0 security, 1 `code-note`: `X44-0292-01`, `defect: medium`, `trigger under Qubes defaults: low`)
- Class changes to `G`: 0
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0292 LEDGER.tsv` -> `OK X44-0292 rows=11`

## Bug-class (a)-(l) pass summary

- **(a) Sizes/counts/indices:** Checked `efi_get_info` (`bufsz / sizeof(*efi_fw_vendor)`, `efi_memory_descriptor_len` from Qubes patch `0618`, `uint64_t` wrap check on `info->mem.addr + info->mem.size`), `xvmalloc_array`/`xvzalloc_array` (`UINT_MAX / size` overflow check), and `copy_*_guest` 32-bit `unsigned int n` bounds. Found missing `size == 0` / `size < sizeof(CHAR16)` check in `XEN_EFI_get_next_variable_name` (`LEAD X44-0292-01`) and zero-size `ZERO_BLOCK_PTR` note in `XEN_EFI_set_variable`.
- **(b) Spectre array indexing:** No guest-controlled array indexing (`efi_enabled` takes compile-time constants; `efi_get_info` switches on `idx` and scans boot tables).
- **(c) Guest memory access / double fetch:** Verified `guest_handle_okay` before `__copy_to_guest_offset` in `XEN_FW_EFI_VENDOR`, `gwstrlen` + `__copy_from_guest` + `wmemchr` TOCTOU guard in `XEN_EFI_{get,set}_variable`, and matching `copy_from_guest` before `__copy_to_guest` in `XEN_EFI_get_next_variable_name`. Found missing NUL-termination check in `XEN_EFI_get_next_variable_name` (`LEAD X44-0292-01`).
- **(d) Locking:** Consistent lock order `xenpf_lock` -> `efi_rs_lock` -> `rtc_lock` (`irqsave`); `sync_local_execstate()` and `irq_enter()`/`irq_exit()` paired cleanly in `efi_rs_enter`/`efi_rs_leave`.
- **(e) Reference counts:** None used in this chunk; all `xvmalloc_array`/`xvzalloc_array` allocations are paired with `xvfree` on every path.
- **(f) Error paths:** `efi_rs_enter` returning `{ .cr3 = 0 }` does not hold `efi_rs_lock` or switch CR3/GDT/FPU/CET; `efi_rs_leave` returns early on `!state->cr3`; all error returns in `efi_runtime_call` free `name`/`data`.
- **(g) Continuations/preemption:** No hypercall continuations; `gwstrlen` has no preemption check under `xenpf_lock` (noted as non-lead dom0-only observation).
- **(h) `ASSERT`/`BUG`/`panic`:** Only `BUILD_BUG_ON` in `cast_time`/`cast_guid`. `efi_rs_enter`/`efi_rs_leave` properly guard `vcpu_save_fpu`/`vcpu_restore_fpu` with `!is_idle_vcpu(...)` (commit `5740b8b0f3`), and `CR0.TS` is cleared on idle paths via `sync_local_execstate()`.
- **(i) Uninitialized copy-out:** `op` is copied in from caller before dispatch; `caps`/`enabled`/`pending` are read only when `!EFI_ERROR(status)`; `QueryVariableInfo` stack temporaries are zero-initialized (commit `f0abfb5eca`); `XEN_EFI_get_next_variable_name` uses `xvzalloc_array` (commits `4783ee894f`, `9b6ab66219`).
- **(j) 32-bit compat translation:** Verified `compat.c` macro redefinitions (`copy_from_guest` -> `copy_from_compat_offset`, `__copy_to_guest` -> `__copy_to_compat_offset`, `XEN_GUEST_HANDLE_PARAM` -> `COMPAT_HANDLE`), 4-byte alignment of `EFI_TIME`/`EFI_GUID`/`&op->misc` and 8-byte stack bounce in `XEN_EFI_query_variable_info`, and 64->32-bit `op->status` compression at `runtime.c:697`.
- **(k) XSM:** Verified `do_platform_op` and `compat_platform_op` enforce `xsm_platform_op(XSM_PRIV, op->cmd)` before invoking `efi_get_info` or `efi_runtime_call`; dummy XSM permits only `is_control_domain` (dom0).
- **(l) XSA history:** Verified `XSA-267` (`437211cb6965`, FPU restore) and `XSA-494` (`622c9a5ba95d`, `sync_local_execstate` + `switch_cr3_cr4(idle_vcpu[...], ...)`) are intact in `r44`, and verified commit `ad38db5852`'s NUL-termination hardening was applied to `get_variable`/`set_variable` but missed `get_next_variable_name`.

## Model record

Verified from session transcript (`$PI_SESSION_FILE`, every assistant message ran on the same model with no refusal fallback):

- Model: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- Steps performed by `ai-gateway/gemini/gemini-4-neon`:
  - Input discovery, caller/XSM tracing, upstream `dev-qubes` / `r43` / `xsa-history.tsv` / tracker duplicate checks
  - Class verification for all 11 functions (0 moved to `G`)
  - Full line-by-line review of `xen/common/efi/compat.c:1-30` and `xen/common/efi/runtime.c:1-702` and bug-class (a)-(l) pass
  - Writing internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`) and running `ledger_check.py`
- No submitted patches or public/user-facing prose were written (internal source-review lane only).
