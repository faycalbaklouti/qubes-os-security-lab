# Audit Summary: Q44-G-0052

- **Chunk:** `Q44-G-0052` (`r44`, class `G`, `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:1-151`)
- **Comparison tree (`r43`) delta:** `+2/-2` lines (`MAX_ARGUMENT_LEN` raised from `64` to `65000` at line 67; `+` added to `VALID_CHARS` at line 70)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Ledger Counts (`LEDGER.tsv`)
- **Total functions:** `3` (`die`, `_lock`, `main`)
- **clean:** `2` (`die`, `_lock`)
- **lead:** `1` (`main` — carries 4 distinct leads in `FINDINGS.md`: 3 new, 1 already reported open bug)
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence (`FINDINGS.md`, 4 total)

### High confidence (2)
1. **LEAD Q44-G-0052-01** (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:67`) — **NEW**: Unbounded 65 KB policy-file (`60-registered-arguments.policy`) and unrotated log (`/var/log/qubes/policy-register.log`) growth enables persistent dom0 disk/RAM exhaustion and system-wide qrexec DoS under standard single-service opt-in policy (e.g., Global Config U2F/CTAP rule for `sys-usb`; amplified ~1,015x in `r44` over `r43`).
2. **LEAD Q44-G-0052-04** (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:99`) — **DUPLICATE (OPEN)**: Unvalidated `QREXEC_SERVICE_ARGUMENT` allows writing malformed rules (`+` or empty service name) causing system-wide `PolicySyntaxError` denial under a wildcard policy (`QubesOS/qubes-issues#11378`, open fix PR `QubesOS/qubes-core-qrexec#262`, still unmerged in `r44` and `r43`).

### Medium confidence (2)
1. **LEAD Q44-G-0052-02** (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:137`) — **NEW**: Non-atomic direct append (`open(..., 'a')` + `file.write(rule)`) to `/etc/qubes/policy.d/60-registered-arguments.policy` can leave a truncated line on `ENOSPC` (reachable via `LEAD Q44-G-0052-01`) or mid-write interruption, permanently breaking qrexec policy loading across the entire system.
2. **LEAD Q44-G-0052-03** (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:98`) — **NEW**: Unhandled `KeyError` on missing `QREXEC_REQUESTED_TARGET` (when `IntendedTarget.verify()` rewrites nonexistent target names to `@default`) combined with exit-code forwarding over vchan creates a silent (`0` vs `1`, zero dom0 notifications) qube-name existence oracle and registered-argument existence oracle under standard `@anyvm allow target=dom0` rules.

### Low confidence (0)
- None.

## Non-Security Observations Noted in `CHECKLIST.md`
- Dormant format-string argument mismatch at lines 145-146 (`logging.debug` has 5 `%` placeholders for 4 arguments; dormant at `level=logging.WARNING`).
- `qrexec-daemon` `umask(0077)` creates `60-registered-arguments.policy` as `0600 user:user` and `policy-register.log` as `0600 user:qubes`.
- Stale comment at line 121 (`64 bytes`), unused `import pathlib` at line 58, and uncleaned name-bound rules in `60-registered-arguments.policy` across VM/`dispXXXX` deletion.
