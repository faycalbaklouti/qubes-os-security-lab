# Summary: XF44-0265 (Chunk X44-0265)

- Chunk: `X44-0265`
- Tree: `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, 4.22.0-1)
- Scope: `xen/arch/x86/cpu-policy.c:1-1131`
- Initial class: `D0`
- Verified class: `D0` (0 class changes; no functions moved to class `G`)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 25 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 24 (17 boot-only `__init`, 7 dom0-only/boot) |
| `not-built` | 1 (`build_assertions`, `built=no`) |
| Class changes | 0 |

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0265 LEDGER.tsv` -> `OK X44-0265 rows=25` (exit 0)

## Model record

Verified from session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0265--/2026-12-21T06-24-40-898Z_01a29746-0fc2-7d7d-9d5c-abb623a70ff1.jsonl`):

- Source reading, caller and XSM reachability check, memory-safety audit, ledger generation, verification, and deliverable drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallbacks occurred.
