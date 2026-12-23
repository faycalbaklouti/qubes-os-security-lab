# Audit Summary: Q43-D-0029

- **Chunk:** `Q43-D-0029` (tree `r43`, class `R43D`, 648 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Files reviewed:**
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_graph.py:1-213` (3 functions)
  - `qubes-core-qrexec/qrexec/tools/qubes_policy.py:1-156` (3 functions)
  - `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:1-75` (1 function)
  - `qubes-core-qrexec/qrexec/tools/qubes_policy_editor.py:1-204` (5 functions)

## Function Verdict Counts
- **Total functions:** 12
- **clean:** 11
- **lead:** 1
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence
- **high (0):** none
- **medium (1):**
  - `LEAD Q43-D-0029-01` (`qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:49`): Unbounded `sys.stdin.buffer.read()` in the dom0 `qubes-policy-admin` RPC handler runs before `PolicyAdmin.handle_request()` checks `api_no_payload`, validates arguments, or acquires `PolicyAdmin._lock()`, allowing a VM granted opt-in read-only (`include/admin-policy-ro`) or restricted single-file policy access to exhaust dom0 memory (also present in `r44` at line 56).
- **low (0):** none

## Non-Security Local Observations (Clean Under Cross-Boundary Threat Model)
- `qubes_policy_editor.py:143-152`: `lint_policy` runs `${VISUAL:-${EDITOR:-vi}} ` + `path` and `qubes-policy-lint ... ` + `path` with `shell=True` without quoting `path` (local-only `$TMPDIR` hygiene bug; partially refactored in `r44`); `get_reply:133` recurses unboundedly on repeated invalid local stdin.
- `qrexec_policy_graph.py:144,183`: `not key.startswith("uuid")` omits VMs whose names begin with `"uuid"`, and `--service` with a wildcard `*` rule (`service is None`) raises `TypeError` on `service + (argument or "")` (dom0 local CLI bugs).
- `qubes_policy_admin.py:54-67` (`r43` only): `PolicyAdminTokenException` does not inherit from `PolicyAdminException` (`admin.py:41`), causing token mismatches to log a traceback and exit 2; errors print to stdout instead of stderr (both fixed in `r44`).
