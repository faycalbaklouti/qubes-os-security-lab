# EXP-U17-02: `ValidateParser` in `qubes-core-qrexec` allows `!include*` traversal outside `/etc/qubes/policy.d` via the Policy Admin RPC API

`PolicyAdmin` (`policy.Replace` and `policy.include.Replace`) restricts target policy filenames to `/etc/qubes/policy.d` and `/etc/qubes/policy.d/include`, and `ToposortMixIn.save_included_path()` documents that the Policy API only allows includes inside those two directories. However, `ValidateParser` (used by `PolicyAdmin._validate()`) resolves `!include`, `!include-service`, and `!include-dir` paths with `(self.policy_path / included_path).resolve()` and performs no directory-containment check, allowing an opt-in Policy-Admin qube to open arbitrary `dom0` files as `root`, leak file tokens through `PolicySyntaxError` messages over stderr, or include policy files from outside `/etc/qubes/policy.d`.

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-core-qrexec` (`main` `af105736920a03d5ad1baa4c0406c67578404d20`) |
| Shipped R4.3.2 package | `qubes-core-qrexec-4.3.15-1.fc41.x86_64` (`qrexec/policy/parser.py:2168-2182`) |
| Boundary crossed | Opt-in Policy-Admin qube (including one restricted to a single `policy.include.Replace +<file>` argument under `!include-service`) -> `dom0` root filesystem & active qrexec policy |
| Configuration | Opt-in (`admin-policy-rwx` or argument-scoped `policy.Replace` / `policy.include.Replace` policy delegation) |
| Severity / proposed tag | **MEDIUM** (`[sec:low]`, opt-in boundary enforcement) |
| Upstream disposition | Security finding (exempt from non-security hold; needs live `dom0` `qubes-policy-admin` E2E verification lane before PR/issue submission) |
| Evidence | `poc/test_finding_02.py`, `poc/before.txt`, `poc/after.txt`, `patch/0001-policy-restrict-ValidateParser-includes-to-policy-di.patch` |

## Mechanics

1. When an admin delegates policy editing to a management or GUI qube — even argument-scoped to one service include file (`policy.include.Replace +app-rules mgmt-vm dom0 allow` paired with `!include-service my.App * include/app-rules`) — `qubes-policy-admin` runs in `dom0` as `root` and validates the submitted content with `ValidateParser`.
2. In `load_policy_file_service()` (`parser.py:1729`), `!include ../...` (or `$include:...`) invokes `ValidateParser.resolve_filepath()`, which opens the resolved `dom0` path as `root` and parses its lines as 3-column rules (`source target action`). Any 3-token line whose third token is not `allow`/`deny`/`ask` raises `PolicySyntaxError("<path>:1: invalid action: <TOKEN_3>")`, returning `<TOKEN_3>` verbatim on stderr to the calling qube. Top-level `policy.Replace` similarly leaks token 1/2 via `!include` or token 1/3 via `!include-service`, and `!include-dir` loads `.policy` files from outside `/etc/qubes/policy.d`.

## Fix & Verification

To preserve backwards compatibility for `dom0`-root local symlinks or `qrexec-policy-graph --policy-dir` in `FilePolicy` (`doc/multifile-policy.markdown`), `patch/0001-policy-restrict-ValidateParser-includes-to-policy-di.patch` enforces containment specifically in `ValidateParser.resolve_filepath()` and `ValidateParser.resolve_dirpath()`, requiring resolved targets to reside inside `policy_path` or `policy_path/include` (using the exact `PolicySyntaxError` wording from `ToposortMixIn.save_included_path`).

- Pre-fix (`poc/before.txt`): `test_finding_02.py` FAILS (`Leaked outside file token: Policy change validation failed: .../dom0_secret.txt:1: invalid action: SECRET_TOKEN_3`).
- Post-fix (`poc/after.txt`): `test_finding_02.py` PASSES (`1 passed in 0.03s`), full upstream `qrexec/tests/policy` + `qrexec/tests/tools` suite PASSES (`214 passed, 42 subtests passed`), and `git apply --check --whitespace=error` exits `0`.
