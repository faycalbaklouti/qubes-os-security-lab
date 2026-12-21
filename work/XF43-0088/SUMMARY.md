# Summary: XF43-0088 (Chunk X43-0088)

- Chunk: `X43-0088`
- Tree: `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` `60777e871b5a`, 4.19.6-9)
- Scope: `xen/arch/x86/cpu/microcode/core.c:1-926`
- Initial class: `D0`
- Verified class: `D0` (0 class changes; no functions moved to class `G`)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 29 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 29 (9 boot-only `__init`, 20 dom0-only/boot) |
| `not-built` | 0 |
| Class changes | 0 |

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0088 LEDGER.tsv` -> `OK X43-0088 rows=29` (exit 0)

## Model record

Verified from session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF43-0088--/2026-12-21T07-05-16-163Z_01a2976b-3882-7c4f-9176-413e34a1b908.jsonl`):

- Source reading, caller and XSM reachability check, memory-safety review, ledger generation, gate verification, and deliverable writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallbacks occurred.
