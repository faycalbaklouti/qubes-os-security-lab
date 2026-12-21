# Summary: XF43-0096 (`X43-0096`)

- **Chunk:** `X43-0096` (`r43`, setup class `D0`, `xen/include/xen/byteorder/swab.h:1-183`, 9 functions)
- **Result:** No attacker-reachable paths (`0` class changes to `G`), no security leads, and no memory-safety `code-note` leads.

## Counts

| Metric | Count |
|---|---:|
| Total functions | 9 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 3 (`__fswab16` boot-only; `__fswab32`, `__fswab64` dom0-only + boot) |
| `not-built` | 6 (`__swab16p`, `__swab16s`, `__swab32p`, `__swab32s`, `__swab64p`, `__swab64s`) |
| Class changes | 0 |
| Leads by confidence | high: 0, medium: 0, low: 0 |

## Verification

- `ledger_check.py X43-0096 LEDGER.tsv`: `OK X43-0096 rows=9` (verified both locally on `aws2` and on `aws` in `/srv/qubes-lab/runs/completion-20261212/XF43-0096/`).
- Upstream comparison: `xen/include/xen/byteorder/swab.h` was removed upstream in commit `de68c123ff` ("xen: Remove old byteorder infrastructure") and is absent from `r44` (Xen 4.22.0). `xsa-history.tsv` records no XSAs for this file.

## Model Record (from session transcript)

Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF43-0096--/2026-12-21T07-11-13-407Z_01a29770-abff-78e7-9c54-807463c5deff.jsonl`

- **Class check and caller tracing:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Line-by-line source review and ledger generation:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Deliverable verification (`ledger_check.py`):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Refusal fallbacks:** none (100% of assistant turns ran on `ai-gateway/gemini/gemini-4-neon`)
