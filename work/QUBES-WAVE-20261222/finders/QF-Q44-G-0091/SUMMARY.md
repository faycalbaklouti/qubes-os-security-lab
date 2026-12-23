# Audit Summary: Q44-G-0091

- Chunk: `Q44-G-0091` (`qubes-core-admin/qubes/app.py:1785-2175`, tree `r44`, class `G`, 391 lines)
- Comparison tree: `r43` (`qubes-core-admin/qubes/app.py`)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- Ledger check: `OK Q44-G-0091 rows=20` (exit 0)

## Counts

| Metric | Count |
| --- | ---: |
| Total functions | 20 |
| clean | 20 |
| lead | 0 |
| unreachable | 0 |
| not-built | 0 |

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

## Non-Security Functional Notes

- `qubes-core-admin/qubes/app.py:2064` (`Qubes.on_property_set_default_allowed_reboots`, new in `r44`): passes `name="netvm"` instead of `name="allowed_reboots"` when firing `property-reset:allowed_reboots`. Dom0-only (`admin-global-rwx`), with no untrusted input and no `admin.Events` policy bypass (`qubes/ext/admin.py:171-173` filters on event name).
- `qubes-core-admin/qubes/app.py:1209,2137-2143` (`Qubes.default_kernel` / `on_property_pre_set_default_kernel`): omits `_setter_kernel`'s `/` check unlike `QubesVM.kernel`; dom0-only hardening note.
