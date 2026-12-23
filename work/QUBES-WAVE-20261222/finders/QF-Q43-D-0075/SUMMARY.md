# Audit Summary — Q43-D-0075

- **Chunk:** `Q43-D-0075`
- **Tree / Class:** `r43` / `R43D`
- **Scope:** `qubes-core-admin/qubes/tools/__init__.py:1-596` (596 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0075 LEDGER.tsv` -> `OK Q43-D-0075 rows=29` (exit 0)

## Function Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 29 |
| `clean` | 5 |
| `lead` | 0 |
| `unreachable` | 24 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Summary

Every line and all 29 functions in `qubes-core-admin/qubes/tools/__init__.py` (`r43`) were audited in source order against the Qubes OS cross-boundary threat model. Only three dom0 startup/CLI tools in `r43` use `QubesArgumentParser` (`qubesd`, `qmemmand`, `qubes-create`, all with trusted dom0 systemd or installer arguments), and `get_parser_for_command` is called only by offline Sphinx documentation helpers (`qubes/dochelpers.py`). The other 24 functions are uncalled legacy `qvm-*` CLI helpers retained in `r43` and removed in `r44`. No cross-boundary security defects were found.
