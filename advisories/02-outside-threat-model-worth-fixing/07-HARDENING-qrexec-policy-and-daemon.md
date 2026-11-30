# QSB-DRAFT-06: Non-atomic qrexec Policy Admin Replace lockout, UUID loopback guard bypass, and daemon/agent C defects

- **Date:** 2026-11-29
- **Component:** `QubesOS/qubes-core-qrexec` (commit `662cbf0`, 4.4.2)
- **Severity:** **MEDIUM** (system-wide qrexec DoS/lockout + loopback policy bypass + dom0 daemon crashes/OOB read)
- **Audit Report:** [audit/phase1/qrexec.md](../../audit/phase1/qrexec.md)

## Summary

1. **Non-atomic Policy Admin Replace can break all policy loading system-wide (`qrexec/policy/admin.py:242-243` vs `parser.py:93-94`) — MEDIUM:**
   Policy Replace writes a temporary file named `!<name>.policy` directly into the live policy directory before renaming it. The policy loader considers `!<name>.policy` a live policy file, rejects `'!'` against `FILENAME_ALLOWED_CHARSET`, and aborts loading the *entire* policy set. Any concurrent evaluation during the write window fails, and an interruption (ENOSPC, signal, power loss) leaves the stray file permanently blocking all qube-initiated qrexec calls and further Admin API replaces/removals until manually cleaned in dom0.
2. **Loopback qrexec guard bypassed via `uuid:` target spelling (`qrexec/policy/parser.py:787-789`) — LOW:**
   `if request.source == target:` compares the caller's name against the caller-supplied target string without canonicalizing `uuid:<self>`, letting a qube match `@anyvm` rules to initiate an unsupported loopback qrexec connection to itself.
3. **dom0 NULL dereference on unparsable dom0 service command (`daemon/qrexec-daemon-common.c:577-579`) — LOW (CWE-476):**
   When a calling qube supplies a service name exceeding `NAME_MAX` (if policy permits) or `qrexec-client -l` fails to parse/spawn, `cmd` is `NULL` and `cmd->cmdline` crashes with `SIGSEGV`.
4. **Signaled policy child leaks `policy_pending[]` slot forever (`daemon/qrexec-daemon.c:821-823`) — LOW:**
   `if (!WIFEXITED(status)) continue;` skips cleanup when a policy evaluator child terminates by signal (OOM killer, crash, or finding 3), permanently consuming a slot and hanging the caller; 256 lost slots refuse all further requests for that qube.
5. **Additional confirmed C/Python defects:** off-by-one read past `policy_pending[256]` in error logging (`daemon/qrexec-daemon.c:610-612`); `load_service_config()` calling `free(user)` on caller's `char **` stack address (`libqrexec/exec.c:512-516`); `qrexec-agent` closing uninitialized `socket_fd` on `sscanf() == EOF` (`agent/qrexec-agent.c:729-730`); `KeyError` on deleted `@dispvm` targets in `ask` rules (`parser.py:658, 1289`); and `qrexec-policy-exec --path` crash (`qrexec_policy_exec.py:247`).

## Real-Life Impact

- **System-wide IPC lockout from routine policy management:** Because Qubes GUI tools, Salt formulas, and `admin.policy.*` API calls update policy files via `PolicyAdmin.replace()`, a crash or full dom0 disk during a policy edit leaves a `!<name>.policy` file that denies every qrexec RPC across the entire system (breaking copy/paste, split-GPG, updates, and management calls) and blocks automated recovery through the Policy Admin API itself.
- **Policy evaluation & daemon stability:** Qubes with broad `@anyvm` rules can bypass the loopback restriction via their own UUID, and signaled policy helpers leak daemon tracking slots without sending `MSG_SERVICE_REFUSED`.

## Affected Systems

All Qubes OS R4.2 and R4.3 systems running `qubes-core-qrexec` up to commit `662cbf0` (4.4.2).

## Patching & Verification

- Defensive patch & deterministic Python + C ASan/UBSan test suite in progress in Wave-2 (`patches/qubes-core-qrexec.patch`).
