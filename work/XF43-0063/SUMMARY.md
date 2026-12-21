# Summary: XF43-0063 (Chunk X43-0063)

- Chunk: `X43-0063` (`tools/libs/light/libxl_create.c:1-1488`, tree `r43`, class `G`, priority `G11 dom0 tools`)
- Ledger gate: `OK X43-0063 rows=18` (`ledger_check.py` passed)

## Function counts
- Total functions: 18
- `clean`: 16
- `lead`: 0
- `unreachable`: 2 (`domcreate_vgt_instance`, `domcreate_bootloader_console_available`)
- `not-built`: 0

## Leads by confidence
- High: 0
- Medium: 0
- Low: 0

## Scope and review highlights
- `scope.tsv` reachability discrepancy: `scope.tsv` describes `tools/libs/light/libxl_create.c` as reading xenstore nodes writable by guests, stub domains, or driver-domain backends, or QMP replies. In lines 1-1488, no QMP calls, xenstore watches, or reads of guest-/stubdom-/driver-domain-writable xenstore nodes occur; all xenstore reads reached from this chunk target dom0-owned `roperm` or `noperm` nodes (`/local/domain/<id>/name`, `/local/domain/<domid>/image/device-model-domid`, `/libxl/<domid>/type`).
- Verified domain-creation defaults, xenstore ACLs in `libxl__domain_make` (`noperm`/`roperm`/`rwperm`), all 7 Qubes patches touching lines 1-1488 (`0600`, `0604`, `1007`, `1010`, `1012`, `1014`, `1202`), all 6 historical XSAs (`XSA-46`, `XSA-160`, `XSA-175`, `XSA-368`, `XSA-409`, `XSA-443`), and diff against `r44`: no attacker-reachable security leads under Qubes OS defaults.
- Minor dom0-only bugs observed (not security issues under the threat model) are documented in `FINDINGS.md` and `CHECKLIST.md`.

## Model record
- All steps (metadata inspection, source review of all 18 functions, caller tracing, XSA history check, `r44` comparison, bug-class pass, and writing `LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`; verified from session transcript, 0 fallback turns).
