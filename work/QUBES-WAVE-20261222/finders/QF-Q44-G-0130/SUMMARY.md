# Audit Summary: Q44-G-0130

- **Chunk:** `Q44-G-0130`
- **Tree:** `r44` (compared against `r43`)
- **Class:** `G` (`G09 core-admin`)
- **File:** `qubes-core-admin/qubes/vm/adminvm.py:1-533`
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger Gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0130 LEDGER.tsv` -> `OK Q44-G-0130 rows=30` (exit 0)

## Counts

| Metric | Count |
| --- | ---: |
| Total functions | 30 |
| `clean` | 30 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Key Notes

- All 30 functions in `qubes-core-admin/qubes/vm/adminvm.py` were inspected line-by-line in source order (lines 1-200, 201-400, 401-533) and audited against the Qubes OS cross-boundary threat model.
- No cross-boundary security defects were found. `AdminVM` enforces immutable identity/memory-limit properties (`setter=qubes.property.forbidden`), unconditionally refuses dom0 lifecycle operations (`start`/`suspend`/`shutdown`/`pause`/`unpause`/`resume`/`kill`), invokes `qrexec-rpc-multiplexer` safely via argv (`create_subprocess_exec` with `runuser -u <user> --`), and its `preload-dispvm-*` feature handlers are dom0-admin-only under default qrexec policy.
- Non-security dom0-local functional edge cases noted in `CHECKLIST.md` (already-tracked `R1`/`R2` stats cache regressions from `AUDIT:upstream-delta-2026-12-22`, skipped `isdigit()` check in `on_feature_pre_set_preload_dispvm_max` when `default_dispvm` is `None`, and non-finite `float` acceptance in `on_feature_pre_set_preload_dispvm_delay`) are not reachable by untrusted qubes under Qubes OS defaults.
