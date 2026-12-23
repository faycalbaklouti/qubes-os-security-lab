# Summary: Q44-G-0047

- Chunk: `Q44-G-0047` (`r44`, class `G`, 333 lines)
- Files:
  - `qubes-core-qrexec/qrexec/policy/parser_compat.py:1-207` (17 functions)
  - `qubes-core-qrexec/qrexec/policy/utils.py:1-126` (10 functions)
- Model run: `ai-gateway` / `gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts
- Total functions: 27
- `clean`: 26
- `lead`: 0
- `unreachable`: 1 (`Compat40Parser.walk_includes`, `@abc.abstractmethod` overridden by `Compat40Loader` and `TestCompat40Loader`)
- `not-built`: 0

## Leads by Confidence
- High: 0
- Medium: 0
- Low: 0

## Verification
- Mechanical ledger gate: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0047 LEDGER.tsv` -> `OK Q44-G-0047 rows=27` (exit code 0).
- Comparison against `r43`: `utils.py` is identical; `parser_compat.py` differs only in docstrings.
- Result: No cross-boundary security defects found under Qubes OS defaults.
