# Summary — XF44-0076 (`X44-0076`)

- Chunk: `X44-0076` (`r44`, class `G`, 524 lines, 15 functions)
- Files: `xen/arch/x86/x86_emulate/util-xen.c:1-238`, `xen/arch/x86/x86_emulate/util.c:1-286`
- Tree comparison: both files are byte-identical in `r44`, `r43`, and current upstream `/srv/qubes-lab/repos/xen` (`QubesOS/xen` `dev-qubes`).

## Function Verdicts

| Category | Count |
|---|---:|
| Total functions | 15 |
| `clean` | 11 |
| `lead` | 0 |
| `unreachable` | 3 |
| `not-built` | 1 |

- `not-built` (1): `x86_emulate_free_state` (`util-xen.c:17-21`; `#ifndef NDEBUG`, `CONFIG_DEBUG` is not set in Qubes `xen/.config`).
- `unreachable` (3): `x86_insn_opsize` (`util-xen.c:24-29`), `x86_insn_operand_ea` (`util-xen.c:53-61`), `x86_insn_immediate` (`util-xen.c:99-113`); sole caller `pv_emulate_gate_op` (`xen/arch/x86/pv/emul-gate-op.c`) requires `CONFIG_PV32=y`, which is disabled in Qubes `xen/.config`.
- `clean` (11): `x86_insn_modrm`, `x86_insn_is_portio`, `x86_insn_is_cr_access`, `x86emul_read_xcr`, `x86emul_write_xcr`, `x86emul_read_dr`, `x86emul_write_dr`, `x86emul_cpuid`, `x86_insn_length`, `x86_insn_is_mem_access`, `x86_insn_is_mem_write`.

## Reachability Note Check (`scope.tsv`)

`scope.tsv` describes both files as HVM/PVH emulation and VM exit handling. In addition to HVM/PVH guests, PV64 guests (PV stub domains and dom0) reach `x86_insn_modrm`, `x86emul_write_xcr`, `x86emul_read_dr`, `x86emul_write_dr`, `x86emul_cpuid`, `x86_insn_length`, and `x86_insn_is_mem_write` via `pv/emul-priv-op.c`, `pv/misc-hypercalls.c`, and `pv/ro-page-fault.c`. Three compiled functions in `util-xen.c` (`x86_insn_opsize`, `x86_insn_operand_ea`, `x86_insn_immediate`) are unreachable under Qubes defaults (`CONFIG_PV32` off).

## Leads by Confidence

None (`0` leads).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0076 LEDGER.tsv`: `OK X44-0076 rows=15` (exit 0).
- `LEDGER.times`: 15 incremental UTC timestamps recorded per function in source order.

## Models Used

- Source audit, bug-class checklist, ledger, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallback occurred).
