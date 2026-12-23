# Audit Summary — Chunk Q44-S-0021

- **Chunk**: `Q44-S-0021` (`r44`, class `S`, 188 lines)
- **Files audited**:
  - `qubes-core-admin/qubes/tools/__init__.py:1-131` (4 functions)
  - `qubes-core-admin/qubes/tools/qubes_create.py:1-57` (1 function)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0021 LEDGER.tsv` -> `OK Q44-S-0021 rows=5` (exit 0)

## Function Verdict Counts
- Total functions: `5`
- `clean`: `5`
- `lead`: `0`
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence
- `high`: `0`
- `medium`: `0`
- `low`: `0`

## Summary
All 5 functions are dom0-local CLI argument parsing (`QubesArgumentParser`), install-time store initialization (`qubes_create.main`), or Sphinx build-time documentation helpers (`get_parser_for_command`). Cross-repo caller tracing (`rg` across all 14 `r44` repos and `qubesidx.py`) confirmed zero reachability from untrusted qubes, USBVMs, NetVMs, stubdomains, or cross-qube RPC handlers. Three purely dom0-local functional bugs (`set_qubes_verbosity` unclamped negative index on `-qq`/`-q*5`, direct `namespace.debug` attribute access in `set_qubes_verbosity`, and ignored `-v`/`-q` plus stale `--property` doc/test in `qubes-create`) were noted in `CHECKLIST.md` and `FINDINGS.md` as non-security observations.
