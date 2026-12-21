# Summary — Lane XF44-0053 (`X44-0053`, `xen/arch/x86/hvm/vlapic.c:1-1479`)

## Counts

- Chunk: `X44-0053` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class `G` | `xen/arch/x86/hvm/vlapic.c:1-1479`
- Total functions: `46` (`built=yes` for all 46)
- `clean`: `41`
- `lead`: `3` functions (`vlapic_ipi`, `vlapic_mmio_read`, `vlapic_mmio_write`) covering `2` distinct defects (`X44-0053-01`, `X44-0053-02`)
- `unreachable`: `2` (`vlapic_set_ppr` — nested VMX only; `is_vlapic_lvtpc_enabled` — vPMU only; both disabled under Qubes defaults)
- `not-built`: `0`
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0053 LEDGER.tsv` -> `OK X44-0053 rows=46` (`LEDGER.times` has 46 unique chronological timestamps from `2026-12-21T00:49:37Z` to `2026-12-21T01:11:59Z`).

## Leads by Confidence

1. **`X44-0053-01`** (`xen/arch/x86/hvm/vlapic.c:511`, `vlapic_ipi` reached via `vlapic_mmio_write:917-964` and `hvm_process_io_intercept`) — `defect: medium`, `trigger under Qubes defaults: medium`
   - Sub-dword `REP STOSW`/`REP STOSB`/`REP MOVSW`/`REP MOVSB` MMIO writes to `APIC_ICR` (`0xfee00300`) batch multiple iterations inside `hvm_process_io_intercept` (`intercept.c:156-194`) without checking `softirq_pending()` or vCPU pause state, re-entering `vlapic_ipi()` on the same pCPU before `vcpu_pause_nosync()` deschedules `current` and firing unratelimited `WARN()` (`BUGFRAME_warn`, `printk` + `show_execution_state`) at `vlapic.c:511` in release builds. Repeatable indefinitely in a guest loop on all AMD SVM Qubes hosts (and Intel hosts without `virtualize_apic_accesses` / `apicv=0`), where GFN `0xfee00` is `p2m_mmio_dm`. Unfixed in `r44`, `r43`, and newest upstream `dev-qubes` (`119f9b8f47`).

2. **`X44-0053-02`** (`xen/arch/x86/hvm/vlapic.c:638`, `vlapic_mmio_read:621-653` and `vlapic_mmio_write:917-964`) — `defect: medium`, `trigger under Qubes defaults: medium`
   - Both xAPIC MMIO handlers compute `offset = address - vlapic_base_address(vlapic)` from guest GPA and pass `offset & ~0xf` into `vlapic_read_aligned()` -> `vlapic_get_reg()` (`&vlapic->regs->data[offset]`) and `vlapic_reg_write()` without `array_index_nospec()` or `evaluate_nospec()`, unlike `guest_rdmsr_x2apic` (`vlapic.c:684`), `guest_wrmsr_x2apic` (`vlapic.c:1066`), `vioapic.c`, `hpet.c`, and `vmsi.c`. Unfixed in `r44`, `r43`, and newest upstream `dev-qubes` (`119f9b8f47`).

## Reachability Note Check (`scope.tsv`)

- `scope.tsv` marks `xen/arch/x86/hvm/vlapic.c` as class `G` reached by every HVM or PVH qube with nested virtualisation and vPMU off by default. This matches the code for this chunk: 44/46 functions are reached by HVM and/or PVH qubes (with PV stub domains reaching `vlapic_set_irq`, `vlapic_match_dest`, and `vlapic_lowest_prio` only indirectly via `dm_op` IRQ/MSI injection targeting their HVM guest), while `vlapic_set_ppr` (nested VMX) and `is_vlapic_lvtpc_enabled` (vPMU) are unreachable under Qubes defaults.

## Model Record

- Session model (verified from `$PI_SESSION_FILE` assistant messages): `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; no refusal fallback triggered).
- Steps performed by `ai-gateway/gemini/gemini-4-neon`: exhaustive source-order function review (46/46 functions), caller/callee tracing, bug-class cross-check (`CHECKLIST.md`), lead verification / `r43` & upstream duplicate check / `xenidx.py` variant search (`FINDINGS.md`), ledger gate check, and `SUMMARY.md`. No fix code or public prose written.
