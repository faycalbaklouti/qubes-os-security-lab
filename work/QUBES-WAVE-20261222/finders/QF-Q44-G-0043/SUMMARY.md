# Audit Summary - Chunk Q44-G-0043

- **Chunk**: `Q44-G-0043` | tree `r44` | class `G` | 508 lines | 33 functions
- **Files**:
  - `qubes-core-qrexec/qrexec/policy/admin.py:1-360` (23 functions)
  - `qubes-core-qrexec/qrexec/policy/admin_client.py:1-148` (10 functions)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (`reasoning=xhigh`)

## Function Counts

| Category | Count |
| --- | ---: |
| Total functions | 33 |
| `clean` | 31 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High confidence
- None.

### Medium confidence
- None under Qubes OS defaults (note: `LEAD Q44-G-0043-02` reaches medium confidence specifically for opt-in restricted AdminVM setups delegating service-scoped `!include-service` files via `policy.include.Replace`).

### Low confidence
- **LEAD Q44-G-0043-01** (`qubes-core-qrexec/qrexec/policy/admin.py:242`, `PolicyAdmin._common_replace`): `RENAME_PREFIX = "!"` and missing `try/finally` cleanup create `/etc/qubes/policy.d/!<name>.policy`, which fails `filter_filepaths()`, causing live `PolicyWatcher` (`inotify`) `AccessDenied` races during normal saves and persistent system-wide qrexec DoS if interrupted before rename. Opt-in for guests (`include/admin-policy-rwx` is empty by default); interrupted-save DoS already recorded in tracker `16-LOW-qrexec-policy-and-daemon-robustness.md` (still unfixed in `r44` and `r43`).
- **LEAD Q44-G-0043-02** (`qubes-core-qrexec/qrexec/policy/admin.py:327`, `PolicyAdmin._validate`): Delegates validation to `ValidateParser` without include-path confinement, allowing opt-in delegated callers (including service-scoped `!include-service` `policy.include.Replace` callers who cannot otherwise grant dom0 RPCs) to open arbitrary dom0-user-readable files via `!include`/`!include-dir` and leak content fragments in `PolicyAdminSyntaxException`. Opt-in for guests (`include/admin-policy-rwx` is empty by default); out-of-bounds include read oracle already recorded in tracker `QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md` (still unfixed in `r44` and `r43`).

## Notable Non-Security Findings (Verdict: `clean`)
- `PolicyClient.call` (`admin_client.py:145`): `issubclass(exception, PolicyAdminException)` lacks an `isinstance(exception, type)` check after looking up stderr's first word in `globals()`; only receives stderr from higher-trusted `dom0`/local `qrexec-client`.
- `PolicyAdmin.policy_get_files` (`admin.py:301`): `rule.filepath.stem` strips the `include/` prefix for files under `policy_path/include/`, making them indistinguishable from top-level `.policy` stems.
- `PolicyAdmin._common_replace` (`admin.py:239`) / `PolicyAdmin._check_token` (`admin.py:354`): unhandled `UnicodeDecodeError` on invalid UTF-8 payload and `IsADirectoryError` on subdirectories inside `include/` fail closed with exit 2.
