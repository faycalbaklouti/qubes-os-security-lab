# Summary — XF44-0086 (Chunk X44-0086)

- Chunk: `X44-0086` (`r44`, class `G`, `xen/arch/x86/pv/emul-inv-op.c:1-82`)
- Reachability check (`scope.tsv`): verified accurate. Under Qubes OS defaults (`CONFIG_PV=y`, `CONFIG_PV32` off, `CONFIG_HVM=y`), HVM/PVH qubes take VMEXIT `#UD` and do not reach this file, while PV64 stub domains of HVM qubes (and trusted dom0) reach `do_invalid_op()` -> `pv_emulate_invalid_op()` -> `emulate_forced_invalid_op()` via host `#UD` (`entry_UD` / FRED `entry_from_pv`).
- Cross-tree check: `r43` differs only by `#include <asm/pv/traps.h>` and splitting `"\xf\xbxen"` into `"\xf\xb" "xen"` (MISRA C:2012 Rule 4.1); upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`) is identical to `r44`.

## Function Counts

| Metric | Count |
|---|---:|
| functions | 2 |
| clean | 2 |
| lead | 0 |
| unreachable | 0 |
| not-built | 0 |

## Leads by Confidence

- defect high: 0
- defect medium: 0
- defect low: 0
- total leads: 0

## Ledger Gate

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0086 LEDGER.tsv` -> `OK X44-0086 rows=2`

## Model Record (from session transcript)

- Session transcript (`PI_SESSION_FILE`): all assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`); no refusal-fallback model ran.
- Steps performed:
  - Source audit, caller/callee tracing, and ledger recording (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
  - 12-item bug-class checklist (`CHECKLIST.md`), XSA cross-check, and `r43`/upstream comparison (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
  - Ledger gate check (`ledger_check.py`) and summary (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
  - Patch / PR / public text / lab tests: none (source-review-only lane; 0 leads).
