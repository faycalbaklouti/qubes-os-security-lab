# Chunk X44-0013 Review Summary

Lane: `XF44-0013` | Chunk: `X44-0013` | Tree: `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, 4.22.0-1) | Class: `G`
Files reviewed (211 lines, 6 functions):
- `xen/arch/x86/x86_64/domain.c:1-138` (`runstate_area_populate`, `compat_vcpu_op`)
- `xen/arch/x86/x86_64/entry-fred.S:1-73` (`entry_FRED_R3`, `eretu_exit_to_guest`, `eretu_error_dom_crash`, `entry_FRED_R0`)

## Function Counts (`LEDGER.tsv`)

| Category | Count | Functions |
|---|---:|---|
| Total functions | 6 | all 6 `built=yes` |
| `clean` | 2 | `runstate_area_populate`, `eretu_error_dom_crash` |
| `lead` | 4 | `compat_vcpu_op`, `entry_FRED_R3`, `eretu_exit_to_guest`, `entry_FRED_R0` |
| `unreachable` | 0 | — |
| `not-built` | 0 | — |

The 4 `lead` function rows map to **3 distinct defects** in `FINDINGS.md` (`entry_FRED_R3`, `eretu_exit_to_guest`, and `entry_FRED_R0` share the missing `SPEC_CTRL`/VERW/XPTI defect `X44-0013-03`, while `eretu_exit_to_guest` also carries the missing `EFRAME_eflags` `IF=1` sanitization defect `X44-0013-02`).

Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0013 LEDGER.tsv` -> `OK X44-0013 rows=6` (exit 0). Per-function timestamps are recorded sequentially in `LEDGER.times`.

## Leads by Confidence

### High defect / High trigger under Qubes defaults (on `r44`)
- **`X44-0013-01`** (`xen/arch/x86/x86_64/domain.c:111`, `compat_vcpu_op`): `VCPUOP_register_vcpu_time_memory_area` calls `force_update_vcpu_system_time(v)` for an unpaused remote `v != current` without `domain_lock(d)`, racing with `VCPUOP_register_vcpu_time_phys_area` unmap/remap in `map_guest_area()` for a use-after-free / unmapped-vmap write in `update_secondary_system_time()` -> `write_time_guest_area()`. Companion `VCPUOP_register_runstate_phys_area` (`domain.c:85`) and `VCPUOP_register_vcpu_time_phys_area` (`domain.c:118-119`) also allow remote `v != current`.
  - **Duplicate status**: **duplicate of published XSA-552 / CVE-2026-142569 / QSB-131** (already fixed in `r43` `xen-4.19.6-9` via patches `0513`/`0514` and upstream `stable-4.22` `59e7e39179`; missing from unreleased R4.4 `qubes-vmm-xen` `main` `9b0525df` and `QubesOS/xen` `dev-qubes` `119f9b8f47`, already recorded as `EXP-U67-N01` and `11327-02` / `work/XK-e2e2/`).

### High defect / Low trigger under Qubes defaults
- **`X44-0013-02`** (`xen/arch/x86/x86_64/entry-fred.S:53`, `eretu_exit_to_guest`): Executes `eretu` without forcing `X86_EFLAGS_IF = 1` (or clearing `IOPL|VM`) in `EFRAME_eflags(%rsp)`. After a PV64 guest executes `SYSENTER`, `entry_from_pv()` (`xen/arch/x86/traps.c:2458`) clears `X86_EFLAGS_IF`, `create_bounce_frame()` (`entry.S:621-622`) preserves `IF = 0`, and `eretu` enters Ring 3 with hardware interrupts disabled (pCPU hard lockup / host deadlock on release builds; `ASSERT(regs->eflags & X86_EFLAGS_IF)` crash in `pv_emulate_privileged_op()` on debug builds). Low trigger under Qubes defaults because Intel FRED is opt-in (`fred=1`, `traps-setup.c:395`) while AMD Long Mode raises `#UD` on `SYSENTER`.
  - **Duplicate status**: **unfixed in newest upstream `QubesOS/xen` `dev-qubes` `119f9b8f47`**; **duplicate of earlier lab finding `EXP-U71-F01`** (`R/EXP-U71/SUMMARY.md`, `proofs/xen__x86-fred-pv-ibpb-entry/scripts/apply-f01-fix.py`).
- **`X44-0013-03`** (`xen/arch/x86/x86_64/entry-fred.S:14`, `entry_FRED_R3`, `eretu_exit_to_guest`, `entry_FRED_R0`): All three FRED entry/exit stubs omit Xen's `SPEC_CTRL_*` macros (`SPEC_CTRL_ENTRY_FROM_PV`, `SPEC_CTRL_EXIT_TO_PV`, `SPEC_CTRL_COND_VERW`, `SPEC_CTRL_ENTRY_FROM_INTR[_IST]`, `SPEC_CTRL_EXIT_TO_XEN`) and XPTI `pv_cr3`/`xen_cr3` switches, while `spec_ctrl.c:1138` still disables `opt_ibpb_ctxt_switch` when `opt_ibpb_entry_pv && opt_ibpb_entry_hvm` is enabled. Low trigger under Qubes defaults because Intel FRED is opt-in (`fred=1`) and AMD Zen 6+ FRED silicon is expected to enumerate `BTC_NO`/`SRSO_US_NO`/`TSA_*_NO` (exact silicon CPUID unknown) unless `spec-ctrl=ibpb-entry` or `xpti=on` is configured.
  - **Duplicate status**: **unfixed in newest upstream `QubesOS/xen` `dev-qubes` `119f9b8f47`**; **duplicate of earlier lab finding `EXP-U71-F02`** (`proofs/xen__x86-fred-pv-ibpb-entry/README.md`, where the Xen security team replied on 2026-12-17 that this is intended behaviour of the FRED work, not a security issue).

## `scope.tsv` Reachability Check

- `xen/arch/x86/x86_64/domain.c` (`class G`): Accurate. Reached by HVM and PVH guests switching to 32-bit/16-bit/real mode (`hvm_hypercall` -> `call_handlers_hvm32`), not by PV32 (`CONFIG_PV32` disabled in `r44/xen/.config`) or PV64 stub domains (`pv64` dispatches to `do_vcpu_op`).
- `xen/arch/x86/x86_64/entry-fred.S` (`class G`): Accurate on FRED-enabled hosts (`opt_fred=1`, default on AMD FRED CPUs and opt-in `fred=1` on Intel FRED CPUs; absent in `r43`). Reached by PV64 guests (Qubes `stubdom-linux` and dom0) for all four routines, and by Ring-0 events interrupting HVM/PVH VMX VMExit/VMEntry in `entry_FRED_R0`.

## Model Record

Measured directly from this session's transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0013--/2026-12-20T23-48-58-893Z_01a295db-c98d-7773-b8d3-2c04ece8ab74.jsonl`):

| Step | Model | Refusal fallback? |
|---|---|---|
| Chunk metadata, source review (all 6 functions), LEDGER, 12-class checklist, lead analysis, duplicate & `xenidx.py` variant checks, validation, summary | `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`) | None (100% of assistant messages on `ai-gateway/gemini/gemini-4-neon`) |

No fix code, user-facing documentation, `proof-for-publish/` folders, or `JUDGE-QUEUE` items were produced (source-review finder lane only).
