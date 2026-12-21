# XF44-0084 Summary

Chunk: `X44-0084` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main`, class `G`, 202 lines, 13 functions):
- `xen/arch/x86/include/asm/pv/domain.h:1-98`
- `xen/arch/x86/include/asm/pv/trace.h:1-48`
- `xen/arch/x86/include/asm/pv/traps.h:1-56`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 13 |
| clean | 6 |
| lead | 0 |
| unreachable | 1 |
| not-built | 6 |

- `clean` (6): `get_pcid_bits`, `trace_pv_trap`, `trace_pv_page_fault`, `trace_trap_one_addr`, `trace_trap_two_addr`, `trace_ptwr_emulation` (all 5 `trace_*` wrappers are compiled inline and dead-code eliminated at compile time because `CONFIG_TRACEBUFFER` is unset in Qubes `xen/.config`).
- `unreachable` (1): `pv_trap_callback_registered` (`asm/pv/traps.h:24-28`; called only from `inject_vmce()` on hardware MCE or dom0 `do_mca`, and `unmmap_broken_page()` rejects non-hardware PV domains before `inject_vmce()` is reached).
- `not-built` (6): `!CONFIG_PV` stubs in `asm/pv/traps.h:32-43` (`pv_raise_nmi`, `pv_emulate_privileged_op`, `pv_emulate_sw_interrupt`, `pv_emulate_gate_op`, `pv_emulate_invalid_op`, `pv_trap_callback_registered` lines 39-43), excluded because `CONFIG_PV=y`.

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

No leads found.

## Scope Note Verification

`scope.tsv` marks all three headers as class `G` ("PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"):
- `asm/pv/domain.h`: accurate (`get_pcid_bits()` is reached by PV64 stub domains via `make_cr3()`, `write_ptbase()`, and `toggle_guest_mode()`).
- `asm/pv/trace.h`: call sites are PV64-reachable, but Qubes disables `CONFIG_TRACEBUFFER`, reducing all five inline wrappers to compile-time no-ops.
- `asm/pv/traps.h`: overstated for compiled inline functions — the only compiled inline function (`pv_trap_callback_registered`, lines 24-28) is only called from `inject_vmce()` (`vmce.c:412`), which is unreachable for untrusted PV/HVM/PVH guests (dom0-only `do_mca` or hardware MCE with `unmmap_broken_page()` rejecting non-hardware PV domains).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0084 LEDGER.tsv`: `OK X44-0084 rows=13` (exit 0).
- `LEDGER.times`: 13 sequential UTC timestamps recorded as each function was audited.
- Bug-class checklist (a)-(l) completed in `CHECKLIST.md`, including XSA-293 (`b2dd00574a4f` / `eccc170053`) review, `r43` diff check, and upstream `dev-qubes` comparison.

## Models Used

- Full source review, caller/input tracing, XSA history review, bug-class checklist, ledger, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, no refusal fallbacks occurred).
