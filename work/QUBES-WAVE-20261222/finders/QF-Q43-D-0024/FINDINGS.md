No leads

All 33 functions across `qubes-core-qrexec/qrexec/policy/admin.py` (lines 1-328, 23 functions) and `qubes-core-qrexec/qrexec/policy/admin_client.py` (lines 1-74, 10 functions) in tree `r43` were audited line by line and came back clean under the Qubes OS cross-boundary threat model:

- **a. C memory & integer safety:** Not applicable (pure Python).
- **b. Shared memory & double-fetch:** No shared memory or guest-writable memory is accessed; all `PolicyAdmin` file operations execute under `fcntl.flock(..., LOCK_EX)` on `/etc/qubes/policy.d` (`0775 root:qubes`).
- **c. Path, filename & filesystem safety:** Direct filenames are restricted by `RPCNAME_ALLOWED_CHARSET` (`admin.py:91`), `^[a-z0-9_-]+$` (`admin.py:278`), and post-`resolve()` parent equality (`admin.py:285-286`). The known `RENAME_PREFIX = "!"` interrupted-save failure mode (`admin.py:57, 210-219`, tracked as non-security `ADV:16-LOW`) and `ValidateParser` unrestricted `!include`/`!include-dir` target resolution (`admin.py:293-301` -> `parser.py:2095-2174`, tracked as non-security `[bug:low]` `EXP-U17-02`) are unreachable by any untrusted qube under Qubes OS defaults because `policy.d/90-admin-policy-default.policy` ships with empty `include/admin-policy-ro` and `include/admin-policy-rwx`, and any qube granted `policy.Replace` already has full system control by design.
- **d. Protocol framing & escaping:** Strict newline token framing, character allow-lists, and no markup/format interpretation.
- **e. Command & option injection:** `admin.py` uses `@method` attribute-equality dispatch with no subprocess/eval calls; `admin_client.py` invokes `qrexec.client.call("dom0", ...)` via argv list without `shell=True` and only from trusted dom0/AdminVM callers.
- **f. Policy, authorization & state machine:** Fail-closed default policy denies all 9 `policy.*` RPCs to every qube. The `r43` quirk where `PolicyAdminTokenException` inherits from `Exception` instead of `PolicyAdminException` (`admin.py:41`, fixed in `r44`) only turns token-mismatch replies into generic exit-2 errors while still aborting before any modification.
- **g. Network & firewall:** Not applicable.
- **h. Error paths & resource exhaustion:** Lock FDs are closed in `finally:`; payload/recursion DoS requires an authorized `policy(.include).Replace` caller (equivalent to dom0 control).
- **i. Historical QSB & duplicate check:** Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, and the `r43` vs `r44` diff; no unpatched QSB, sibling variant, or missed security fix exists in this chunk.
