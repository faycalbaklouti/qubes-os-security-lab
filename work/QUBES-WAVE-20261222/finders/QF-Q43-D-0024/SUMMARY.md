# Audit Summary: Q43-D-0024

- **Chunk:** `Q43-D-0024` (`tree: r43`, `class: R43D`)
- **Files:**
  - `qubes-core-qrexec/qrexec/policy/admin.py:1-328` (23 functions)
  - `qubes-core-qrexec/qrexec/policy/admin_client.py:1-74` (10 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 33 |
| `clean` | 33 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Key Notes

- All nine `PolicyAdmin` RPC services (`policy.*` and `policy.include.*`) are denied to all qubes under Qubes OS defaults (`policy.d/90-admin-policy-default.policy` routes them to empty `include/admin-policy-ro` and `include/admin-policy-rwx`), and granting `policy.Replace` explicitly grants full system control by design.
- `PolicyClient` (`admin_client.py`) runs in trusted dom0/AdminVM operator tools and invokes `qrexec.client.call("dom0", ...)` via argv list without `shell=True`.
- Non-security reliability/hardening issues noted during the audit (already outside the Qubes default threat model and previously documented in the tracker):
  1. `RENAME_PREFIX = "!"` in `PolicyAdmin._common_replace` (`admin.py:57, 210-219`) leaves an invalid policy filename on interrupted writes (`ADV:16-LOW`).
  2. `ValidateParser` called from `PolicyAdmin._validate` (`admin.py:293-301`) does not confine `!include`/`!include-dir` paths to `policy_path` (`EXP-U17-02`, `[bug:low]`).
  3. In `r43`, `PolicyAdminTokenException` inherits from `Exception` instead of `PolicyAdminException` (`admin.py:41`, fixed in `r44`), causing `qubes-policy-admin` to exit 2 with a generic internal error message on token mismatch while still aborting safely before any file change.
- Ledger check gate: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0024 LEDGER.tsv` exited `0` (`OK Q43-D-0024 rows=33`).
