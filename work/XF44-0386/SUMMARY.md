# Summary — XF44-0386 (Chunk X44-0386)

- **Chunk:** `X44-0386` | tree `r44` | initial class `BOOT` | 997 lines | 23 functions
- **Files:** `xen/include/xen/acpi.h:1-211`, `xen/include/xen/cper.h:1-191`, `xen/include/xen/libelf.h:1-507`, `xen/include/xen/lz4.h:1-88`

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 23 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 11 |
| `not-built` | 12 |
| Class changes (`BOOT` -> `D0`) | 5 |
| Class changes (`BOOT` -> `G`) | 0 |

- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0386 LEDGER.tsv` -> `OK X44-0386 rows=23` (exit 0).
- **Leads:** None (0 security leads, 0 `code-note` leads).
- **Class changes:** 5 functions moved from `BOOT` to `D0` (`acpi_get_cstate_limit`, `acpi_set_cstate_limit`, `acpi_get_csubstate_limit`, `acpi_set_csubstate_limit` in `xen/include/xen/acpi.h`; `cper_next_record_id` in `xen/include/xen/cper.h`). All 5 are runtime dom0/hardware-event handlers compiled only into `D0` translation units (`xen/drivers/acpi/pm-op.c` and `xen/arch/x86/cpu/mcheck/mce-apei.c`), with zero guest-reachable paths. See `CLASS.md`.

## Model Record (from session transcript)

- **Session model:** `ai-gateway/gemini/gemini-4-neon` (reasoning effort `xhigh`) — 100% of assistant turns in `PI_SESSION_FILE` (`2026-12-21T07-58-54-742Z_01a2979c-5516-79e5-8ff9-c2edcac1c48f.jsonl`); zero refusal fallbacks.
- **Per-step breakdown:**
  - Setup, metadata, Kconfig, DWARF, and upstream diff checks: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
  - Source review, class verification, and caller tracing across all 23 functions and 997 lines: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
  - Ledger construction, `ledger_check.py` validation, and internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- **Models used:** `ai-gateway/gemini/gemini-4-neon` (`xhigh`) — defensive static source review and internal lane deliverables only (no submitted code or user-facing prose).
