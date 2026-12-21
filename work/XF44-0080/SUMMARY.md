# Summary: XF44-0080 (`X44-0080`)

- **Chunk:** `X44-0080` (`tree r44`, `class G`, `xen/arch/x86/x86_emulate/x86_emulate.h:1-838`, 838 lines)
- **Ledger check:** `OK X44-0080 rows=10` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0080 LEDGER.tsv`)

## Counts

| Metric | Count |
|---|---:|
| Functions | 10 |
| Clean | 10 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by confidence
- High: 0
- Medium: 0
- Low: 0

No leads were found in `xen/arch/x86/x86_emulate/x86_emulate.h:1-838`.

## `scope.tsv` reachability check
- `scope.tsv` classifies `xen/arch/x86/x86_emulate/x86_emulate.h` as `G` and notes reachability by HVM and PVH qubes.
- Code inspection confirms `class G`, but `scope.tsv` omits PV64 domains: under Qubes defaults (`CONFIG_PV=y`, `CONFIG_PV32` off), PV64 Linux stub domains also reach this header via `xen/arch/x86/pv/emulate.h` (`pv/emul-priv-op.c`, `pv/ro-page-fault.c`, `pv/emul-inv-op.c`).

## Model record (from session transcript)
- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0080--/2026-12-21T01-17-24-998Z_01a2962c-c085-7558-aad3-2fc19926e67a.jsonl`
- Model used across all assistant turns (no refusal fallbacks): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- Steps performed by `ai-gateway/gemini/gemini-4-neon`:
  - Source reading (`x86_emulate.h:1-838` in source order) and caller/input tracing (`xenidx.py` + `grep` on `r44`)
  - Incremental per-function ledger audit (`LEDGER.tsv`, `LEDGER.times`)
  - Bug-class checklist (`a`–`l`), `XSA-190` history review, `r43` vs `r44` diff, and upstream `dev-qubes` git log check
  - Internal lane deliverable drafting (`CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`) and `ledger_check.py` validation
