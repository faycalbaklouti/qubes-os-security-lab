# Audit Summary: Q43-D-0028

- **Chunk:** `Q43-D-0028`
- **Tree / Class:** `r43` / `R43D`
- **File:** `qubes-core-qrexec/qrexec/policy/parser_compat.py:1-221` (221 lines)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger Gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0028 LEDGER.tsv` -> `OK Q43-D-0028 rows=17` (exit 0)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 17 |
| clean | 16 |
| lead | 0 |
| unreachable | 1 |
| not-built | 0 |

- `unreachable` (1): `Compat40Parser.walk_includes` (`lines 127-135`), an `@abc.abstractmethod` stub raising `NotImplementedError`, always overridden by `Compat40Loader.walk_includes` and `TestCompat40Loader.walk_includes` without `super()`.

## Leads Grouped by Confidence

- **High confidence:** 0
- **Medium confidence:** 0
- **Low confidence:** 0

## Key Notes
- `qubes-core-qrexec/qrexec/policy/parser_compat.py` is identical in executable logic between `r43` and `r44` (the `+9/-5` line delta in `r43-delta.tsv` is docstring-only).
- No cross-boundary security defects were found in `parser_compat.py` under the Qubes OS threat model. Non-security / out-of-chunk observations (transient list-then-open fail-closed race with `r43` `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:modify_qrexec_policy`, and lack of directory-containment checks on dom0-only `Compat40Loader.resolve_path`) are documented in `CHECKLIST.md` and `FINDINGS.md`.
