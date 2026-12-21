# Summary — Lane XF43-0054 (Chunk X43-0054, tree r43)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 21 |
| clean | 14 |
| lead | 0 |
| unreachable | 4 |
| not-built | 3 |

Breakdown by verdict:
- `clean` (14): `cpu_has`, `boot_cpu_has`, `lgdt`, `lldt`, `alloc_vcpu_guest_context`, `free_vcpu_guest_context`, `pv_inject_hw_exception`, `pv_inject_DB`, `pv_inject_page_fault`, `pv_inject_sw_interrupt`, `invpcid`, `invpcid_flush_one`, `invpcid_flush_all`, `invpcid_flush_all_nonglobals`
- `unreachable` (4): `_write_gate_lower`, `_set_gate_lower`, `lidt`, `ltr`
- `not-built` (3): `_update_gate_addr_lower` (`CONFIG_KEXEC=n`), `pv_inject_event` (`#else` stub with `CONFIG_PV=y`), `invpcid_flush_single_context` (no callers in r43)
- `lead` (0): none

## Leads by confidence

None (0 leads).

## Scope / reachability note check (`scope.tsv`)

- `xen/arch/x86/include/asm/cpufeature.h` (`class G`): accurate. Both `cpu_has` and `boot_cpu_has` are compiled and invoked on guest-reachable paths (`guest_cpuid`, `vmx_msr_write_intercept`, `hvmemul_put_fpu`, `get_page_from_l1e`, etc.), though neither receives guest-controlled inputs.
- `xen/arch/x86/include/asm/desc.h` (`class G`): file-level class `G` is accurate (`lgdt` and `lldt`, plus the selector macros `guest_gate_selector_okay`/`fixup_guest_*_selector`, are reached by PV64 stub domains via `MMUEXT_SET_LDT`, descriptor updates, and context switches). Per function, however, only 2 of the 7 functions are guest-reachable: `_write_gate_lower` and `_set_gate_lower` are built only for `play_dead()` (CPU offline, privileged/D0), `lidt` and `ltr` are called only from `load_system_tables()` (boot/CPU online/S3 resume, BOOT/D0), and `_update_gate_addr_lower` is not built (`CONFIG_KEXEC=n`).
- `xen/arch/x86/include/asm/domain.h` (`class G`): file-level class `G` is accurate, specifically for PV64 stub domains. All 6 built inline functions (`alloc_vcpu_guest_context`, `free_vcpu_guest_context`, `pv_inject_hw_exception`, `pv_inject_DB`, `pv_inject_page_fault`, `pv_inject_sw_interrupt`) are PV-only (`arch_initialise_vcpu` handles HVM/PVH without calling `default_initialise_vcpu`, and `pv_inject_*` are PV-only); HVM and PVH guests do not reach any inline function in this header (they interact only with macros/struct fields such as `is_hvm_pv_evtchn_domain` and `arch_vm_assist_valid_mask`). `pv_inject_event` (718-721) is the unbuilt `!CONFIG_PV` stub.
- `xen/arch/x86/include/asm/invpcid.h` (`class G`): accurate. `invpcid`, `invpcid_flush_one`, `invpcid_flush_all`, and `invpcid_flush_all_nonglobals` are compiled and reached via `flushtlb.c` (PV64 TLB flush hypercalls and context switches, plus global TLB flushes). `invpcid_flush_single_context` has no callers and is not built. The `cpu/mtrr/generic.c` uses cited in `scope.tsv` (`prepare_set`/`post_set`) are host MTRR programming paths (boot/CPU init), not guest-reachable.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0054 LEDGER.tsv`: `OK X43-0054 rows=21` (exit 0).
- `LEDGER.times` records sequential per-function UTC timestamps matching source order across all 21 functions.
- Compared `r43` vs `r44` across all 4 headers after completing the `r43` audit; no security fix was missed in `r43` within these 4 files (only feature/struct cleanups, IDT header extraction to `idt.h`, and removal of the unused `!HAVE_AS_INVPCID` fallback).

## Model record

Recorded from session transcript (`PI_SESSION_FILE`, 87 assistant entries, zero fallback switches):
- Source audit, caller tracing, bug-class checklist, ledger, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
