# Summary — XF44-0056 (Chunk X44-0056)

Chunk audited: `X44-0056` | tree `r44` (`Xen 4.22.0` + qubes-vmm-xen `main`) | class `G` | `xen/arch/x86/hvm/vmx/vmcs.c:1-1459` (38 functions, all `built=yes`, no Qubes patches).

## Verdict Counts
- Total functions: 38
- `clean`: 12
- `lead`: 3
- `unreachable`: 23
- `not-built`: 0

`ledger_check.py X44-0056 LEDGER.tsv`: `OK X44-0056 rows=38` (38 incremental timestamps in `LEDGER.times`).

## Leads by Confidence

### High defect / Low trigger under Qubes defaults
1. **`X44-0056-01` (`xen/arch/x86/hvm/vmx/vmcs.c:138`, `parse_ept_param_runtime`)** — `defect: high`, `trigger under Qubes defaults: low` (dom0-only clear bug, not guest-reachable).
   - Commit `dcca45531f` replaced `if ( !paging_mode_hap(d) )` with `if ( paging_mode_shadow(d) )` in `for_each_domain ( d )`. Non-hardware PV domains (including Qubes PV64 Linux stub domains) have `d->arch.paging.mode == 0`, so they are not skipped, undergo `arch.pv`/`arch.hvm` union aliasing on `d->arch.hvm.vmx.exec_sp`, and trigger an immediate NULL function pointer call (`d->arch.p2m->change_entry_type_global == NULL`) and host crash if dom0 writes `exec-sp=1` to hypfs `/params/ept`. Not present in `r43`; unfixed in upstream `HEAD` (`119f9b8f47`).
2. **`X44-0056-03` (`xen/arch/x86/hvm/vmx/vmcs.c:1455`, `vmx_find_msr`)** — `defect: high`, `trigger under Qubes defaults: low`.
   - Sets `end = start + total` (`vmx->msr_load_count`) instead of `start + subend` (`vmx->msr_save_count`), so for `VMX_MSR_GUEST` when `locate_msr_entry()` returns `start + subend` and any `VMX_MSR_GUEST_LOADONLY` entry exists (e.g., `MSR_FLUSH_CMD` under `opt_l1d_flush`), line 1458 reads and can wrongly match `start[subend]` in `VMX_MSR_GUEST_LOADONLY`. Same bug exists in `vmx_add_msr` (`vmcs.c:1529-1533`) and `vmx_del_msr` (`vmcs.c:1608-1612`, chunk X44-0057). Present in both `r43` and `r44` and unfixed in upstream `HEAD`. Currently mitigated from matching by guest RDMSR/WRMSR because both existing `VMX_MSR_GUEST_LOADONLY` MSRs (`MSR_FLUSH_CMD`, `MSR_EFER`) are intercepted earlier in `msr.c` and `hvm.c`.

### Medium defect / Low trigger under Qubes defaults
3. **`X44-0056-02` (`xen/arch/x86/hvm/vmx/vmcs.c:997`, `vmx_msr_is_intercepted`)** — `defect: medium`, `trigger under Qubes defaults: low`.
   - Passes L2 guest-controlled `msr` (`regs->ecx`) directly to `test_bit(msr, ...)` (`btl`) in the `msr <= 0x1fff` branch without `array_index_nospec(msr, 0x2000)` or `msr & 0x1fff`, unlike the adjacent `0xc0000000..0xc0001fff` branch, `vlapic.c:684`, and AMD SVM `nsvm_vmcb_guest_intercepts_msr()`. Present in `r43`, `r44`, and upstream `HEAD`, with the same pattern also seen in `monitor_bitmap_for_msr()` / `monitored_msr()` (`monitor.c:51,125`). Unreachable under Qubes defaults because nested virtualization is disabled in `qubes-core-admin/templates/libvirt/xen.xml:25-27`.

## `scope.tsv` Reachability Check
`scope.tsv` classifies `xen/arch/x86/hvm/vmx/vmcs.c` as `G` ("reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). That classification is accurate overall: 13 functions in lines 1–1459 (the 12 `clean` functions `vmx_free_vmcs`, `__vmx_clear_vmcs`, `vmx_clear_vmcs`, `vmx_load_vmcs`, `vmx_vmcs_reload`, `vmx_vmcs_try_enter`, `vmx_vmcs_enter`, `vmx_vmcs_exit`, `vmx_set_host_env`, `vmx_clear_msr_intercept`, `vmx_set_msr_intercept`, and `locate_msr_entry`, plus `vmx_find_msr`) are reached during HVM/PVH VM exits, scheduling, context switches, and teardown. Refinements for lines 1–1459:
- 17 of the 38 functions are boot, CPU hotplug/resume, dom0 vCPU creation, or dom0-only hypfs code (16 `unreachable` plus the dom0-only lead `parse_ept_param_runtime`).
- 8 functions (7 `unreachable` plus `vmx_msr_is_intercepted`) are nested-VMX-only and unreachable under Qubes defaults (matching `scope.tsv`'s note).
- PV64 stub domains do not directly reach VMCS functions via `do_dm_op`, though they are iterated by `parse_ept_param_runtime` (dom0-only).

## Model and Process Record
- Steps performed (function-by-function source audit, 12-class bug review, XSA history check, duplicate/r43/variant checks, and internal audit artifacts `LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
- Source review only: no lab tests, no exploit/PoC code, no subagents, no Matrix posts, no external submissions, and no JUDGE-QUEUE items queued (none of the three leads is a guest-triggerable security vulnerability under Qubes defaults).
