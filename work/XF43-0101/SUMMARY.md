# Summary - XF43-0101 (Chunk X43-0101)

- Chunk: `X43-0101` | tree `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9) | initial class `BOOT` | `xen/arch/x86/boot/head.S:1-888`
- Functions reviewed: `9` (all `built=yes`)
- Verdicts: `unreachable`: `9`, `clean`: `0`, `lead`: `0`, `not-built`: `0`
- Leads: `0` (0 security, 0 `code-note`)
- Class changes: `1` (`__high_start` moved `BOOT` -> `D0`; 8 functions remain `BOOT`; 0 functions moved to `G`)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X43-0101 LEDGER.tsv` -> `OK X43-0101 rows=9`

## Models Used

From transcript `/root/.omo/agent/sessions/--srv-lanes-XF43-0101--/2026-12-21T08-04-32-401Z_01a297a1-7c10-7954-b55f-d8d92f967465.jsonl`:

- Source review, class check, ledger, duplicate check, and lane notes: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallback).
