# Summary — XF44-0071 (`X44-0071`)

Chunk: `X44-0071` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class `G` | `xen/arch/x86/msr.c:1-713;xen/arch/x86/x86_emulate.c:1-37`

## Counts

| Metric | Count |
|---|---:|
| Functions in chunk | 6 |
| Clean | 6 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

(`xen/arch/x86/x86_emulate.c:1-37` is a 37-line wrapper with 0 function definitions; its lines were audited alongside `xen/arch/x86/msr.c`.)

## Leads by confidence

None (0 leads).

## Scope note

`scope.tsv` lists both `xen/arch/x86/msr.c` and `xen/arch/x86/x86_emulate.c` as reached by HVM and PVH qubes. Under Qubes OS defaults, PV64 stub domains also reach both files via `xen/arch/x86/pv/emul-priv-op.c:903,1072` (`guest_rdmsr`/`guest_wrmsr`) and `emul-priv-op.c:1393` (`x86_emulate`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0071 /srv/lanes/XF44-0071/LEDGER.tsv` -> `OK X44-0071 rows=6` (exit 0).
- `LEDGER.times` records sequential UTC timestamps for all 6 functions written one row at a time during source review.

## Models used

- Source audit, caller tracing, 12-item bug-class checklist, XSA history verification, ledger validation, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; verified from session transcript, no refusal fallbacks occurred).
