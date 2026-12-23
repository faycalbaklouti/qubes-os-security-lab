# Audit Summary: Chunk Q43-D-0038

- **Chunk**: `Q43-D-0038` (`tree: r43`, `class: R43D`)
- **File & range**: `qubes-core-admin/qubes/app.py:1-735` (735 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger check**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0038 LEDGER.tsv` -> `OK Q43-D-0038 rows=46` (exit 0)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 46 |
| `clean` | 44 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

### High (0)
- None

### Medium (2)
- **LEAD Q43-D-0038-01** (`qubes-core-admin/qubes/app.py:614`, `VMCollection.get_new_unused_dispid`): Persistent 7-day system-wide Disposable VM creation DoS via `_recent_dispids` exhaustion under default `@anyvm @dispvm allow` policy (also present in `r44`; `r43` additionally skips `_recent_dispids` for `dispid == 0`).
- **LEAD Q43-D-0038-02** (`qubes-core-admin/qubes/app.py:711`, `validate_kernel`): Missing path-separator, `.`/`..`, containment, and `isfile` checks in `validate_kernel`, enabling a dom0 file-existence oracle and `/var/lib/qubes/vm-kernels` escape via `admin.property.Set+default_kernel` (delegated admin/GuiVM policy) and `.`/`..` bypass of `_setter_kernel` via `admin.vm.property.Set+kernel` (also present in `r44`).

### Low (0)
- None
