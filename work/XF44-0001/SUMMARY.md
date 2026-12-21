# Summary: XF44-0001 (Chunk X44-0001)

Chunk: `X44-0001` | tree `r44` | class `G` | `xen/arch/x86/compat.c:1-81` (81 lines, 3 functions)

## Counts

| Metric | Count |
|---|---:|
| Functions | 3 |
| Clean | 3 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

No leads were found.

## Scope and Tree Notes

- `scope.tsv` reachability check: Class `G` is accurate because PV64 Linux stub domains (in the Qubes threat model) can reach all three functions via `call_handlers_pv64` (`_pv_hypercall` at `xen/arch/x86/pv/hypercall.c:47` and `pv_do_multicall_call` at `xen/arch/x86/pv/hypercall.c:110`). HVM and PVH domains (including HVM driver domains such as `sys-net` and `sys-usb`) cannot reach any function in this file (`xen/include/hypercall-defs.c:237,248,251` leave `hvm32`/`hvm64` as `-`), and `CONFIG_PV32` is unset (`xen/arch/x86/x86_64/compat.c` is not built). The generic G01 reachability note in `scope.tsv` lists other hypercall groups (`vcpu_op`, `xen_version`, `domctl`, guest-memory copy helpers) that are not implemented in `xen/arch/x86/compat.c`.
- Tree comparison: `xen/arch/x86/compat.c` in `r44` is byte-identical to both `r43` and upstream `QubesOS/xen` `dev-qubes` (`/srv/qubes-lab/repos/xen`).
- Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0001 LEDGER.tsv` passed (`OK X44-0001 rows=3`).

## Models Used (from Session Transcript)

All steps in this lane ran on `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`; verified from the session JSONL transcript, with no refusal fallback triggered):
- Source-order function audit (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon`
- Bug-class pass (`CHECKLIST.md`) and `scope.tsv` reachability verification: `ai-gateway/gemini/gemini-4-neon`
- `r43`/upstream/tracker comparison and findings write-up (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon`
- Ledger validation (`ledger_check.py`) and lane summary (`SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon`
