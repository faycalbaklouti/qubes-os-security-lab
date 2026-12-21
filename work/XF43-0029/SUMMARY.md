# Summary — XF43-0029 (Chunk X43-0029)

- **Chunk:** `X43-0029` | tree `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9) | class `G` | priority `G03 PV emulation`
- **Range:** `xen/arch/x86/traps.c:1-1405` (1405 lines)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0029 LEDGER.tsv` -> `OK X43-0029 rows=29`

## Counts

| Category | Count |
|---|---:|
| Functions | 29 |
| clean | 25 |
| lead | 0 |
| unreachable | 3 |
| not-built | 1 |

- `unreachable` (3):
  - `compat_show_guest_stack` (`traps.c:196-259`): gated by `is_pv_32bit_vcpu(v)`, which compiles to constant `false` because `CONFIG_PV32` is unset in Qubes `xen/.config`.
  - `show_hvm_stack` (`traps.c:334-397`): sole call site (`traps.c:707` in `vcpu_show_execution_state`) requires `v != current && is_hvm_vcpu(v)`; `hvm_triple_fault` exits via the `v == current` fast path (`traps.c:671-675`), and `dump_hwdom_action`/`dump_hwdom_registers` only inspect PV64 dom0.
  - `do_unhandled_trap` (`traps.c:830-833`): only reached for `#TS` and reserved exception vectors (`9, 15, 20, 22-31`), which have DPL=0 IDT gates and cannot be triggered by untrusted guests in IA-32e mode.
- `not-built` (1):
  - `_show_trace` (`traps.c:487-527`): frame-pointer variant compiled only when `CONFIG_FRAME_POINTER=y` (`# CONFIG_FRAME_POINTER is not set` in Qubes `xen/.config`).

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

No security leads were found in `xen/arch/x86/traps.c:1-1405`. Non-security observations ruled out under the Qubes OS threat model are recorded in `FINDINGS.md` and `CHECKLIST.md`.

## `scope.tsv` reachability note check

`scope.tsv` labels `xen/arch/x86/traps.c` as class `G` with the note `"PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"`. Class `G` is correct, but the note understates HVM/PVH reachability: HVM and PVH qubes also reach `guest_rdmsr_xen` (`987`), `guest_wrmsr_xen` (`1003`), `cpuid_hypervisor_leaves` (`1059`), and `vcpu_show_execution_state` (`658`, via `hvm_triple_fault`), plus Xen-mode emulation-stub recovery through `do_trap`, `do_invalid_op`, `do_int3`, `do_general_protection`, `extable_fixup`, and `fixup_exception_return`.

## Model record

- Source review, caller/input tracing, bug-class checklist (a)-(l), XSA history verification, and internal audit deliverables (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript (100% of assistant turns; no refusal fallback occurred).
