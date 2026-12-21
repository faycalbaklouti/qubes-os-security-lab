# Summary - Lane XF43-0099 (Chunk X43-0099)

- **Chunk:** `X43-0099` (`r43` = Xen 4.19.6 + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9)
- **Span:** `xen/arch/x86/acpi/boot.c:1-765` (19 functions), `xen/arch/x86/acpi/wakeup_prot.S:1-148` (2 functions)
- **Initial class:** `BOOT` (913 lines, 21 functions, all `built=yes`)

## Counts

| Metric | Count |
|---|---:|
| Total functions in chunk | 21 |
| `unreachable` (`BOOT`: 19 boot-only in `boot.c`; `D0`: 2 dom0-only S3 routines in `wakeup_prot.S`) | 21 |
| `clean` | 0 |
| `lead` | 0 |
| `not-built` | 0 |
| Class changes (`BOOT -> D0`: `do_suspend_lowlevel`, `s3_resume`; moved to `G`: 0) | 2 |
| Security leads | 0 |
| `code-note` leads | 0 |

## Gate Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0099 LEDGER.tsv` -> `OK X43-0099 rows=21` (exit 0).

## Models Used (from session transcript `out.jsonl`)

- **Initial turn before provider fallback (todo view only):** `ai-gateway/gemini/gemini-4-neon` (configured lane model `ai-gateway/gemini/gemini-4-neon:xhigh`; failed after 1 turn and fell back to `ai-gateway/gemini/gemini-4-carbon`).
- **Reachability class audit, source & checklist `a`-`l` review, XSA/upstream comparison, ledger generation, gate check, and deliverable writing (`LEDGER.tsv`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-carbon` (`reasoning=high`).
